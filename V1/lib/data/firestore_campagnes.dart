import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/campagne.dart';
import '../models/carte_campagne.dart';
import '../models/personnage.dart';
import '../models/seance.dart';
import 'campagnes.dart';
import 'firestore_personnage_repository.dart';
import 'firestore_seance.dart';
import 'image_carte.dart';

/// Campagnes en ligne (Firestore) :
/// - `campagnes/{id}` : nom, description, MJ, code, `joueurs` et `demandes`
///   (uids), paramètres, séance ;
/// - `campagnes/{id}/prive/mj` : script et notes (MJ seulement) ;
/// - `campagnes/{id}/membres/{uid}` : joueur, personnage, statut ;
/// - `codes/{code}` : campagne d'un code d'invitation.
/// - `campagnes/{id}/cartes/{carte}` : cartes (nom, taille, diffusion) ; leur
///   image JPEG dans `cartes/{carte}/morceaux/{n}` (octets, moins de 1 Mo).
/// Les règles de sécurité sont dans `firestore.rules`.
class FirestoreServiceCampagnes implements ServiceCampagnes {
  FirestoreServiceCampagnes(this.uid, [FirebaseFirestore? base])
      : _base = base ?? FirebaseFirestore.instance;

  @override
  final String uid;
  final FirebaseFirestore _base;

  @override
  late final FirestoreServiceSeance seance = FirestoreServiceSeance(uid, _base);

  CollectionReference<Map<String, dynamic>> get _campagnes =>
      _base.collection('campagnes');
  CollectionReference<Map<String, dynamic>> get _codes =>
      _base.collection('codes');
  DocumentReference<Map<String, dynamic>> _prive(String id) =>
      _campagnes.doc(id).collection('prive').doc('mj');
  CollectionReference<Map<String, dynamic>> _membres(String id) =>
      _campagnes.doc(id).collection('membres');
  CollectionReference<Map<String, dynamic>> _cartes(String id) =>
      _campagnes.doc(id).collection('cartes');

  static Campagne _campagne(DocumentSnapshot<Map<String, dynamic>> d) =>
      Campagne.depuisJson(d.id, d.data() ?? const {});

  String get _maintenant => DateTime.now().toIso8601String();

  @override
  Stream<List<Campagne>> ecouter() {
    // Trois requêtes (MJ, joueur, demande) réunies en une liste.
    final requetes = [
      _campagnes.where('mj', isEqualTo: uid),
      _campagnes.where('joueurs', arrayContains: uid),
      _campagnes.where('demandes', arrayContains: uid),
    ];
    final parts = List<Map<String, Campagne>?>.filled(requetes.length, null);
    final abonnements = <StreamSubscription<void>>[];
    late final StreamController<List<Campagne>> sortie;
    void publier() {
      if (parts.contains(null)) return;
      final tout = <String, Campagne>{for (final p in parts) ...?p};
      sortie.add(tout.values.toList()
        ..sort((a, b) => b.modifieLe.compareTo(a.modifieLe)));
    }

    sortie = StreamController<List<Campagne>>(
      onListen: () {
        for (final (i, q) in requetes.indexed) {
          abonnements.add(q.snapshots().listen((s) {
            parts[i] = {for (final d in s.docs) d.id: _campagne(d)};
            publier();
          }, onError: sortie.addError));
        }
      },
      onCancel: () async {
        for (final a in abonnements) {
          await a.cancel();
        }
      },
    );
    return sortie.stream;
  }

  Future<String> _codeLibre() async {
    for (var i = 0; i < 20; i++) {
      final code = CodeInvitation.generer();
      if (!(await _codes.doc(code).get()).exists) return code;
    }
    throw const ErreurCampagne('Impossible de créer un code, réessaie.');
  }

  @override
  Future<Campagne> creer({
    required String nom,
    required String mjNom,
    String description = '',
    PriveCampagne prive = const PriveCampagne(),
    ParametresCampagne parametres = const ParametresCampagne(),
  }) async {
    final n = ReglesCampagne.verifierNom(nom);
    final doc = _campagnes.doc();
    final code = await _codeLibre();
    final maintenant = DateTime.now();
    final c = Campagne(
      id: doc.id,
      nom: n,
      mj: uid,
      mjNom: mjNom,
      description: description.trim(),
      code: code,
      parametres: parametres,
      creeLe: maintenant,
      modifieLe: maintenant,
    );
    // La campagne d'abord (les règles du script et du code la lisent).
    await doc.set(c.versJson());
    final lot = _base.batch()
      ..set(_prive(doc.id), prive.versJson())
      ..set(_codes.doc(code), {'campagne': doc.id, 'mj': uid});
    await lot.commit();
    return c;
  }

  @override
  Future<void> modifier(Campagne campagne) async {
    await _campagnes.doc(campagne.id).update({
      'nom': ReglesCampagne.verifierNom(campagne.nom),
      'description': campagne.description.trim(),
      'joueursMax': campagne.parametres.joueursMax,
      'parametres': campagne.parametres.versJson(),
      'modifieLe': _maintenant,
    });
    // Les permissions décident de ce que les PJ lisent des créatures.
    await seance.republierCreatures(campagne);
  }

  @override
  Future<void> supprimer(Campagne campagne) async {
    final doc = _campagnes.doc(campagne.id);
    // Tout ce que la campagne contient (lots de 400 écritures).
    final refs = <DocumentReference<Map<String, dynamic>>>[
      _prive(campagne.id),
      _recaps(campagne.id),
      _codes.doc(campagne.code),
      doc.collection('jeu').doc('etat'),
    ];
    for (final q in <Query<Map<String, dynamic>>>[
      _membres(campagne.id),
      doc.collection('creatures'),
      doc.collection('butins'),
      doc.collection('envois'),
      doc.collection('creaturesMj'),
      doc.collection('ressources'),
      doc.collection('presences'),
      doc.collection('messages').where('participants', arrayContains: uid),
      doc.collection('jets').where('lecteurs', arrayContains: uid),
      doc.collection('degats').where('destinataire', isEqualTo: uid),
    ]) {
      refs.addAll((await q.get()).docs.map((d) => d.reference));
    }
    // Cartes, leurs images et leurs pions.
    for (final carte in (await _cartes(campagne.id).get()).docs) {
      refs.addAll(
        (await carte.reference.collection('morceaux').get())
            .docs
            .map((d) => d.reference),
      );
      for (final sous in ['pions', 'marqueurs', 'signaux']) {
        refs.addAll(
          (await carte.reference.collection(sous).get())
              .docs
              .map((d) => d.reference),
        );
      }
      refs.add(carte.reference);
    }
    refs.addAll(
      (await _preparees(campagne).get()).docs.map((d) => d.reference),
    );
    for (var i = 0; i < refs.length; i += 400) {
      final lot = _base.batch();
      for (final r in refs.skip(i).take(400)) {
        lot.delete(r);
      }
      await lot.commit();
    }
    await _campagnes.doc(campagne.id).delete();
  }

  @override
  Future<PriveCampagne> lirePrive(String campagneId) async =>
      PriveCampagne.depuisJson((await _prive(campagneId).get()).data());

  @override
  Future<void> ecrirePrive(String campagneId, PriveCampagne prive) =>
      _prive(campagneId).set(prive.versJson());

  DocumentReference<Map<String, dynamic>> _recaps(String id) =>
      _campagnes.doc(id).collection('prive').doc('recaps');

  @override
  Future<Map<int, String>> lireRecaps(String campagneId) async {
    final d = (await _recaps(campagneId).get()).data() ?? const {};
    return {
      for (final e in d.entries)
        if (int.tryParse(e.key) case final n?) n: '${e.value}',
    };
  }

  @override
  Future<void> ecrireRecap(String campagneId, int numero, String texte) =>
      _recaps(campagneId).set({'$numero': texte}, SetOptions(merge: true));

  @override
  Future<Map<int, DateTime>> lireDatesRecaps(String campagneId) async {
    final d = (await _recaps(campagneId).get()).data() ?? const {};
    return {
      for (final e in d.entries)
        if (e.key.startsWith('date-'))
          if (int.tryParse(e.key.substring(5)) case final n?)
            if (DateTime.tryParse('${e.value}') case final date?) n: date,
    };
  }

  @override
  Future<void> ecrireDateRecap(String campagneId, int numero, DateTime date) =>
      _recaps(campagneId).set(
        {'date-$numero': date.toIso8601String()},
        SetOptions(merge: true),
      );

  @override
  Future<String> nouveauCode(Campagne campagne) async {
    final code = await _codeLibre();
    final lot = _base.batch()
      ..set(_codes.doc(code), {'campagne': campagne.id, 'mj': uid})
      ..update(_campagnes.doc(campagne.id), {
        'code': code,
        'modifieLe': _maintenant,
      });
    if (campagne.code.isNotEmpty) lot.delete(_codes.doc(campagne.code));
    await lot.commit();
    return code;
  }

  @override
  Stream<List<MembreCampagne>> ecouterMembres(String campagneId) =>
      _membres(campagneId).snapshots().map((s) => [
            for (final d in s.docs) MembreCampagne.depuisJson(d.data()),
          ]..sort((a, b) => a.date.compareTo(b.date)));

  @override
  Future<Campagne> trouverParCode(String code) async {
    final c = CodeInvitation.normaliser(code);
    if (!CodeInvitation.valide(c)) {
      throw const ErreurCampagne(
          'Code incomplet : un mot et 4 chiffres, par exemple LOUP-4827.');
    }
    final lien = await _codes.doc(c).get();
    final id = lien.data()?['campagne'] as String?;
    final doc = id == null ? null : await _campagnes.doc(id).get();
    if (doc == null || !doc.exists) {
      throw const ErreurCampagne(
          'Code inconnu : vérifie-le auprès de ton MJ (il a pu le changer).');
    }
    return _campagne(doc);
  }

  @override
  Future<void> demander(Campagne campagne, MembreCampagne membre) async {
    final c = _campagne(await _campagnes.doc(campagne.id).get());
    ReglesCampagne.verifierDemande(c, uid);
    final lot = _base.batch()
      ..set(_membres(c.id).doc(uid),
          membre.copie(statut: StatutMembre.demande).versJson())
      ..update(_campagnes.doc(c.id), {
        'demandes': FieldValue.arrayUnion([uid]),
      });
    await lot.commit();
  }

  @override
  Future<void> accepter(Campagne campagne, String joueur) async {
    final c = _campagne(await _campagnes.doc(campagne.id).get());
    if (c.complete) {
      throw const ErreurCampagne(
          'La campagne est complète : augmente le nombre de joueurs dans '
          'les paramètres.');
    }
    final lot = _base.batch()
      ..update(_membres(c.id).doc(joueur), {'statut': 'accepte'})
      ..update(_campagnes.doc(c.id), {
        'demandes': FieldValue.arrayRemove([joueur]),
        'joueurs': FieldValue.arrayUnion([joueur]),
        'modifieLe': _maintenant,
      });
    await lot.commit();
  }

  @override
  Future<void> retirer(Campagne campagne, String joueur) async {
    final lot = _base.batch()
      ..delete(_membres(campagne.id).doc(joueur))
      ..update(_campagnes.doc(campagne.id), {
        'demandes': FieldValue.arrayRemove([joueur]),
        'joueurs': FieldValue.arrayRemove([joueur]),
        'modifieLe': _maintenant,
      });
    await lot.commit();
  }

  @override
  Future<void> quitter(Campagne campagne) async {
    final lot = _base.batch()
      ..delete(_membres(campagne.id).doc(uid))
      ..update(_campagnes.doc(campagne.id), {
        'demandes': FieldValue.arrayRemove([uid]),
        'joueurs': FieldValue.arrayRemove([uid]),
      });
    await lot.commit();
  }

  @override
  Future<void> demarrerSeance(Campagne campagne) async {
    final c = _campagne(await _campagnes.doc(campagne.id).get());
    final seance = Seance(
      numero: (c.seance?.numero ?? 0) + 1,
      debut: DateTime.now(),
    );
    // Une séance commence en exploration, au lieu où la précédente a fini.
    final etat = _campagnes.doc(c.id).collection('jeu').doc('etat');
    final ancien = EtatJeu.depuisJson((await etat.get()).data());
    final lot = _base.batch()
      ..update(_campagnes.doc(c.id), {
        'seance': seance.versJson(),
        'modifieLe': _maintenant,
      })
      ..set(
        _recaps(c.id),
        {'date-${seance.numero}': seance.debut.toIso8601String()},
        SetOptions(merge: true),
      )
      ..set(etat, ancien.nouvelleSeance().versJson());
    await lot.commit();
  }

  @override
  Future<void> nommerSeance(Campagne campagne, int numero, String nom) =>
      _campagnes.doc(campagne.id).update({
        'nomsSeances.$numero': nom.trim(),
        'modifieLe': _maintenant,
      });

  @override
  Future<void> terminerSeance(Campagne campagne) =>
      _campagnes.doc(campagne.id).update({
        'seance.enCours': false,
        'modifieLe': _maintenant,
      });

  @override
  Future<Personnage?> lireFiche(String personnageId) async {
    try {
      final d = await _base
          .collection(FirestorePersonnageRepository.collection)
          .doc(personnageId)
          .get();
      final data = d.data();
      return data == null
          ? null
          : FirestorePersonnageRepository.depuisDocument(data);
    } on FirebaseException {
      // Pas partagée avec ce compte.
      return null;
    }
  }

  @override
  Stream<Personnage?> ecouterFiche(String personnageId) => _base
          .collection(FirestorePersonnageRepository.collection)
          .doc(personnageId)
          .snapshots()
          .map((d) {
        final data = d.data();
        return data == null
            ? null
            : FirestorePersonnageRepository.depuisDocument(data);
      });

  @override
  Future<void> ecrireFiche(Personnage personnage) {
    personnage.modifieLe = DateTime.now();
    return _base
        .collection(FirestorePersonnageRepository.collection)
        .doc(personnage.id)
        .update({
      'nom': personnage.nom,
      'modifieLe': personnage.modifieLe.toIso8601String(),
      'fiche': jsonEncode(personnage.versJson()),
    });
  }

  @override
  Future<void> partagerFiche(
    String personnageId,
    List<String> uids, {
    List<String> editeurs = const [],
  }) =>
      _base
          .collection(FirestorePersonnageRepository.collection)
          .doc(personnageId)
          .update({'partageAvec': uids, 'modifiablePar': editeurs});

  @override
  Stream<List<CarteCampagne>> ecouterCartes(Campagne campagne) {
    List<CarteCampagne> lire(QuerySnapshot<Map<String, dynamic>> s) => [
          for (final d in s.docs) CarteCampagne.depuisJson(d.id, d.data()),
        ];
    if (campagne.estMj(uid)) {
      return _cartes(campagne.id).snapshots().map(
          (s) => lire(s)..sort((a, b) => a.ajouteeLe.compareTo(b.ajouteeLe)));
    }
    // Les joueurs ne lisent que les cartes diffusées à tous ou montrées à
    // eux (règles, 4/12/2026) : deux requêtes, réunies.
    return fusionnerCartes(
      _cartes(campagne.id)
          .where('diffusee', isEqualTo: true)
          .snapshots()
          .map(lire),
      _cartes(campagne.id)
          .where('visiblePour', arrayContains: uid)
          .snapshots()
          .map(lire),
    );
  }

  @override
  Future<void> ajouterCarte(
    Campagne campagne, {
    required String nom,
    required Uint8List image,
    required int largeur,
    required int hauteur,
  }) async {
    final deja = await _cartes(campagne.id).count().get();
    if ((deja.count ?? 0) >= CarteCampagne.maxParCampagne) {
      throw const ErreurCampagne(
        'Nombre maximum de cartes atteint : supprimes-en une.',
      );
    }
    final doc = _cartes(campagne.id).doc();
    final morceaux = ImageCarte.decouper(image);
    // Un seul envoi groupé : l'image puis ses informations.
    final lot = _base.batch();
    for (final (i, m) in morceaux.indexed) {
      lot.set(doc.collection('morceaux').doc('$i'), {'donnees': Blob(m)});
    }
    lot.set(
      doc,
      CarteCampagne(
        id: doc.id,
        nom: CarteCampagne.nomPropre(nom),
        largeur: largeur,
        hauteur: hauteur,
        octets: image.length,
        morceaux: morceaux.length,
        ajouteeLe: DateTime.now(),
      ).versJson(),
    );
    await lot.commit();
  }

  @override
  Future<void> modifierCarte(Campagne campagne, CarteCampagne carte) =>
      _cartes(campagne.id).doc(carte.id).update({
        'nom': CarteCampagne.nomPropre(carte.nom),
        'diffusee': carte.diffusee,
        // Montrée à certains PJ seulement (4/12/2026).
        'visiblePour': carte.visiblePour,
        'grille': carte.grille,
        'colonnes': carte.colonnes,
        'epaisseur': carte.epaisseur,
        'decalageX': carte.decalageX,
        'decalageY': carte.decalageY,
        // Brouillard de guerre (4/12/2026).
        'brouillard': (carte.brouillard.toList()..sort()),
      });

  @override
  Future<void> supprimerCarte(Campagne campagne, CarteCampagne carte) async {
    final doc = _cartes(campagne.id).doc(carte.id);
    final lot = _base.batch();
    for (var i = 0; i < carte.morceaux; i++) {
      lot.delete(doc.collection('morceaux').doc('$i'));
    }
    for (final sous in ['pions', 'marqueurs', 'signaux']) {
      for (final p in (await doc.collection(sous).get()).docs) {
        lot.delete(p.reference);
      }
    }
    for (final p in (await _preparees(campagne)
            .where('carte', isEqualTo: carte.id)
            .get())
        .docs) {
      lot.delete(p.reference);
    }
    lot.delete(doc);
    await lot.commit();
    _images.remove(_cleImage(campagne, carte));
  }

  CollectionReference<Map<String, dynamic>> _pions(
          Campagne campagne, CarteCampagne carte) =>
      _cartes(campagne.id).doc(carte.id).collection('pions');

  @override
  Stream<List<PionCarte>> ecouterPions(
          Campagne campagne, CarteCampagne carte) =>
      _pions(campagne, carte).snapshots().map((s) => [
            for (final d in s.docs) PionCarte.depuisJson(d.id, d.data()),
          ]);

  @override
  Future<void> placerPion(
          Campagne campagne, CarteCampagne carte, PionCarte pion) =>
      _pions(campagne, carte).doc(pion.id).set(pion.versJson());

  @override
  Future<void> retirerPion(
          Campagne campagne, CarteCampagne carte, PionCarte pion) =>
      _pions(campagne, carte).doc(pion.id).delete();

  @override
  Future<void> retirerPionsDe(Campagne campagne, String id) async {
    final lot = _base.batch();
    for (final carte in (await _cartes(campagne.id).get()).docs) {
      lot.delete(carte.reference.collection('pions').doc(id));
    }
    await lot.commit();
  }

  CollectionReference<Map<String, dynamic>> _marqueurs(
          Campagne campagne, CarteCampagne carte) =>
      _cartes(campagne.id).doc(carte.id).collection('marqueurs');

  CollectionReference<Map<String, dynamic>> _signaux(
          Campagne campagne, CarteCampagne carte) =>
      _cartes(campagne.id).doc(carte.id).collection('signaux');

  CollectionReference<Map<String, dynamic>> _preparees(Campagne campagne) =>
      _campagnes.doc(campagne.id).collection('preparees');

  @override
  Stream<List<MarqueurCarte>> ecouterMarqueurs(
          Campagne campagne, CarteCampagne carte) =>
      _marqueurs(campagne, carte).snapshots().map((s) => [
            for (final d in s.docs) MarqueurCarte.depuisJson(d.id, d.data()),
          ]);

  @override
  Future<void> placerMarqueur(
      Campagne campagne, CarteCampagne carte, MarqueurCarte marqueur) {
    final c = _marqueurs(campagne, carte);
    return (marqueur.id.isEmpty ? c.doc() : c.doc(marqueur.id))
        .set(marqueur.versJson());
  }

  @override
  Future<void> retirerMarqueur(
          Campagne campagne, CarteCampagne carte, String id) =>
      _marqueurs(campagne, carte).doc(id).delete();

  @override
  Stream<List<SignalCarte>> ecouterSignaux(
          Campagne campagne, CarteCampagne carte) =>
      _signaux(campagne, carte).snapshots().map((s) => [
            for (final d in s.docs) SignalCarte.depuisJson(d.id, d.data()),
          ]);

  @override
  Future<void> pointer(
          Campagne campagne, CarteCampagne carte, SignalCarte signal) =>
      _signaux(campagne, carte).doc(uid).set(signal.versJson());

  @override
  Stream<List<CreatureSeance>> ecouterPreparees(Campagne campagne) =>
      _preparees(campagne).snapshots().map((s) => [
            for (final d in s.docs)
              CreatureSeance.depuisDocuments(d.id, d.data(), d.data()),
          ]);

  @override
  Future<String> preparerCreature(
      Campagne campagne, CreatureSeance creature) async {
    final doc = creature.id.isEmpty
        ? _preparees(campagne).doc()
        : _preparees(campagne).doc(creature.id);
    await doc.set({
      ...creature.versPublic(campagne.parametres),
      ...creature.versMj(),
    });
    return doc.id;
  }

  @override
  Future<void> retirerPreparee(Campagne campagne, String id) =>
      _preparees(campagne).doc(id).delete();

  /// Images déjà lues pendant que l'application est ouverte (les 12
  /// dernières) : rouvrir une carte ne coûte aucune lecture.
  static final Map<String, Uint8List> _images = {};
  static String _cleImage(Campagne c, CarteCampagne carte) =>
      '${c.id}/${carte.id}/${carte.octets}';

  @override
  Future<Uint8List> lireImageCarte(
    Campagne campagne,
    CarteCampagne carte,
  ) async {
    final cle = _cleImage(campagne, carte);
    final deja = _images.remove(cle);
    if (deja != null) return _images[cle] = deja;
    final doc = _cartes(campagne.id).doc(carte.id);
    final octets = BytesBuilder(copy: false);
    for (var i = 0; i < carte.morceaux; i++) {
      final m = await doc.collection('morceaux').doc('$i').get();
      final b = m.data()?['donnees'];
      if (b is! Blob) {
        throw const ErreurCampagne('Image de la carte introuvable.');
      }
      octets.add(b.bytes);
    }
    final image = octets.takeBytes();
    _images[cle] = image;
    while (_images.length > 12) {
      _images.remove(_images.keys.first);
    }
    return image;
  }
}
