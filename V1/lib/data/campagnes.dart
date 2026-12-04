import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../models/campagne.dart';
import '../models/carte_campagne.dart';
import '../models/personnage.dart';
import '../models/seance.dart';
import 'seance.dart';

/// Campagnes en ligne d'un compte (uid). L'interface permet de remplacer
/// Firestore par une version en mémoire dans les tests.
abstract class ServiceCampagnes {
  /// Compte connecté.
  String get uid;

  /// Partie en cours (tours, créatures, jets).
  ServiceSeance get seance;

  /// Campagnes où le compte est MJ, joueur ou en attente, en direct.
  Stream<List<Campagne>> ecouter();

  /// Crée une campagne (le compte en est le MJ) avec un code d'invitation.
  Future<Campagne> creer({
    required String nom,
    required String mjNom,
    String description = '',
    PriveCampagne prive = const PriveCampagne(),
    ParametresCampagne parametres = const ParametresCampagne(),
  });

  /// MJ : nom, description, paramètres.
  Future<void> modifier(Campagne campagne);

  /// MJ : supprime la campagne (membres, script, notes, code).
  Future<void> supprimer(Campagne campagne);

  /// MJ : script et notes.
  Future<PriveCampagne> lirePrive(String campagneId);
  Future<void> ecrirePrive(String campagneId, PriveCampagne prive);

  /// MJ : récapitulatif de chaque séance (numéro → texte).
  Future<Map<int, String>> lireRecaps(String campagneId);
  Future<void> ecrireRecap(String campagneId, int numero, String texte);

  /// Dates des séances (numéro → date), posées au démarrage ou par le MJ.
  Future<Map<int, DateTime>> lireDatesRecaps(String campagneId);
  Future<void> ecrireDateRecap(String campagneId, int numero, DateTime date);

  /// MJ : remplace le code d'invitation (l'ancien ne marche plus).
  Future<String> nouveauCode(Campagne campagne);

  /// Joueurs et demandes d'une campagne, en direct.
  Stream<List<MembreCampagne>> ecouterMembres(String campagneId);

  /// Joueur : campagne d'un code d'invitation (erreur si inconnu).
  Future<Campagne> trouverParCode(String code);

  /// Joueur : demande à rejoindre avec un personnage (ou change de
  /// personnage : nouvelle demande).
  Future<void> demander(Campagne campagne, MembreCampagne membre);

  /// MJ : accepte une demande.
  Future<void> accepter(Campagne campagne, String joueur);

  /// MJ : refuse une demande ou retire un joueur.
  Future<void> retirer(Campagne campagne, String joueur);

  /// Joueur : quitte la campagne (ou annule sa demande).
  Future<void> quitter(Campagne campagne);

  /// MJ : démarre une séance (numéro suivant) ou termine celle en cours.
  Future<void> demarrerSeance(Campagne campagne);

  /// MJ : nom d'une séance (vide : aucun).
  Future<void> nommerSeance(Campagne campagne, int numero, String nom);
  Future<void> terminerSeance(Campagne campagne);

  /// Fiche partagée par un autre joueur (lecture seule) ; `null` si elle
  /// n'est pas partagée avec ce compte.
  Future<Personnage?> lireFiche(String personnageId);

  /// Fiche partagée, en direct (`null` si elle n'est pas lisible).
  Stream<Personnage?> ecouterFiche(String personnageId);

  /// MJ : enregistre une fiche modifiée pendant la séance.
  Future<void> ecrireFiche(Personnage personnage);

  /// Joueur : comptes qui peuvent lire sa fiche (MJ, autres joueurs) et
  /// comptes qui peuvent la modifier (MJ).
  Future<void> partagerFiche(
    String personnageId,
    List<String> uids, {
    List<String> editeurs = const [],
  });

  /// Cartes de la campagne (16/11/2026) : toutes pour le MJ, celles qu'il
  /// diffuse pour les joueurs. Seules les informations (nom, taille) sont
  /// suivies ; l'image se lit à part ([lireImageCarte]).
  Stream<List<CarteCampagne>> ecouterCartes(Campagne campagne);

  /// MJ : ajoute une carte (image déjà réduite, voir `ImageCarte`).
  Future<void> ajouterCarte(
    Campagne campagne, {
    required String nom,
    required Uint8List image,
    required int largeur,
    required int hauteur,
  });

  /// MJ : renomme une carte, la diffuse ou la retire aux PJ, règle sa
  /// grille.
  Future<void> modifierCarte(Campagne campagne, CarteCampagne carte);

  /// MJ : supprime une carte et son image.
  Future<void> supprimerCarte(Campagne campagne, CarteCampagne carte);

  /// Image d'une carte (JPEG), lue en une fois.
  Future<Uint8List> lireImageCarte(Campagne campagne, CarteCampagne carte);

  /// Pions posés sur une carte (20/11/2026), suivis en direct.
  Stream<List<PionCarte>> ecouterPions(Campagne campagne, CarteCampagne carte);

  /// Pose ou déplace un pion (le MJ, ou un PJ selon les permissions).
  Future<void> placerPion(
      Campagne campagne, CarteCampagne carte, PionCarte pion);

  /// Retire un pion de la carte.
  Future<void> retirerPion(
      Campagne campagne, CarteCampagne carte, PionCarte pion);

  /// MJ (21/11/2026) : retire de toutes les cartes les pions d'une
  /// créature qui quitte la partie.
  Future<void> retirerPionsDe(Campagne campagne, String id);

  /// Marqueurs d'une carte (4/12/2026 : fumée, feu, piège…), en direct.
  Stream<List<MarqueurCarte>> ecouterMarqueurs(
      Campagne campagne, CarteCampagne carte);

  /// MJ : pose (id vide : nouveau) ou déplace un marqueur.
  Future<void> placerMarqueur(
      Campagne campagne, CarteCampagne carte, MarqueurCarte marqueur);

  /// MJ : retire un marqueur.
  Future<void> retirerMarqueur(
      Campagne campagne, CarteCampagne carte, String id);

  /// Endroits pointés sur une carte (4/12/2026), en direct.
  Stream<List<SignalCarte>> ecouterSignaux(
      Campagne campagne, CarteCampagne carte);

  /// Pointe un endroit (signal du compte, remplacé à chaque fois).
  Future<void> pointer(
      Campagne campagne, CarteCampagne carte, SignalCarte signal);

  /// MJ : créatures préparées sur les cartes (4/12/2026), en attente d'une
  /// séance ; leur champ `carte` dit à quelle carte elles sont liées.
  Stream<List<CreatureSeance>> ecouterPreparees(Campagne campagne);

  /// MJ : prépare une créature (id vide : nouvelle) ; rend son id.
  Future<String> preparerCreature(Campagne campagne, CreatureSeance creature);

  /// MJ : retire une créature préparée (entrée dans la partie, ou
  /// supprimée).
  Future<void> retirerPreparee(Campagne campagne, String id);
}

/// Contrôles communs aux implémentations.
abstract final class ReglesCampagne {
  static String verifierNom(String nom) {
    final n = nom.trim();
    if (n.isEmpty) {
      throw const ErreurCampagne('Donne un nom à la campagne.');
    }
    return n;
  }

  /// Le joueur peut-il demander à rejoindre [c] ?
  static void verifierDemande(Campagne c, String uid) {
    if (c.estMj(uid)) {
      throw const ErreurCampagne('Tu es le maître du jeu de cette campagne.');
    }
    if (c.joueurs.contains(uid)) {
      throw const ErreurCampagne('Tu fais déjà partie de cette campagne.');
    }
    if (c.complete) {
      throw const ErreurCampagne(
          'La campagne est complète : demande au MJ de faire de la place.');
    }
  }
}

/// Données partagées des campagnes en mémoire (tests) : plusieurs comptes
/// ([ServiceCampagnesMemoire]) y accèdent comme à une base en ligne.
class BaseCampagnesMemoire {
  final Map<String, Campagne> campagnes = {};
  final Map<String, PriveCampagne> prives = {};
  final Map<String, Map<String, MembreCampagne>> membres = {};
  final Map<String, String> codes = {};

  /// Parties en cours (id de campagne → partie).
  final Map<String, PartieMemoire> parties = {};

  /// Récapitulatifs (id de campagne → numéro → texte).
  final Map<String, Map<int, String>> recaps = {};

  /// Cartes (id de campagne → id de carte → carte et image).
  final Map<String, Map<String, ({CarteCampagne carte, Uint8List image})>>
      cartes = {};

  /// Pions (id de campagne → id de carte → id de pion → pion).
  final Map<String, Map<String, Map<String, PionCarte>>> pions = {};

  /// Marqueurs et signaux (id de campagne → id de carte → id → élément).
  final Map<String, Map<String, Map<String, MarqueurCarte>>> marqueurs = {};
  final Map<String, Map<String, Map<String, SignalCarte>>> signaux = {};

  /// Créatures préparées (id de campagne → id → créature).
  final Map<String, Map<String, CreatureSeance>> preparees = {};

  /// Dates des séances (id de campagne → numéro → date).
  final Map<String, Map<int, DateTime>> datesRecaps = {};

  /// Fiches en ligne (id → fiche, propriétaire, partage).
  final Map<
      String,
      ({
        Personnage fiche,
        String proprietaire,
        List<String> partage,
        List<String> editeurs
      })> fiches = {};
  final _changements = StreamController<void>.broadcast();
  var _compteur = 0;
  final Random aleatoire;

  BaseCampagnesMemoire([Random? aleatoire])
      : aleatoire = aleatoire ?? Random(7);

  void signaler() => _changements.add(null);
  Stream<void> get changements => _changements.stream;
  String nouvelId() => 'c${++_compteur}';

  String codeLibre() {
    while (true) {
      final c = CodeInvitation.generer(aleatoire);
      if (!codes.containsKey(c)) return c;
    }
  }
}

/// Campagnes en mémoire pour un compte (tests, aperçu sans réseau).
class ServiceCampagnesMemoire implements ServiceCampagnes {
  ServiceCampagnesMemoire(this.base, this.uid, {DateTime Function()? horloge})
      : _horloge = horloge ?? DateTime.now;

  final BaseCampagnesMemoire base;
  @override
  final String uid;
  final DateTime Function() _horloge;

  @override
  late final ServiceSeance seance = ServiceSeanceMemoire(base, uid);

  Campagne _lire(String id) {
    final c = base.campagnes[id];
    if (c == null) {
      throw const ErreurCampagne('Cette campagne n\'existe plus.');
    }
    return c;
  }

  void _exigerMj(Campagne c) {
    if (!_lire(c.id).estMj(uid)) {
      throw const ErreurCampagne('Seul le MJ peut faire cela.');
    }
  }

  void _ecrire(Campagne c) {
    base.campagnes[c.id] = c.copie(modifieLe: _horloge());
    base.signaler();
  }

  List<Campagne> _miennes() => [
        for (final c in base.campagnes.values)
          if (c.estMj(uid) ||
              c.joueurs.contains(uid) ||
              c.demandes.contains(uid))
            c,
      ]..sort((a, b) => b.modifieLe.compareTo(a.modifieLe));

  @override
  Stream<List<Campagne>> ecouter() async* {
    yield _miennes();
    await for (final _ in base.changements) {
      yield _miennes();
    }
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
    final id = base.nouvelId();
    final code = base.codeLibre();
    final maintenant = _horloge();
    final c = Campagne(
      id: id,
      nom: n,
      mj: uid,
      mjNom: mjNom,
      description: description.trim(),
      code: code,
      parametres: parametres,
      creeLe: maintenant,
      modifieLe: maintenant,
    );
    base.codes[code] = id;
    base.prives[id] = prive;
    base.membres[id] = {};
    _ecrire(c);
    return base.campagnes[id]!;
  }

  @override
  Future<void> modifier(Campagne campagne) async {
    _exigerMj(campagne);
    final actuelle = _lire(campagne.id);
    _ecrire(actuelle.copie(
      nom: ReglesCampagne.verifierNom(campagne.nom),
      description: campagne.description,
      parametres: campagne.parametres,
    ));
  }

  @override
  Future<void> supprimer(Campagne campagne) async {
    _exigerMj(campagne);
    base.codes.removeWhere((_, id) => id == campagne.id);
    base.campagnes.remove(campagne.id);
    base.prives.remove(campagne.id);
    base.membres.remove(campagne.id);
    base.parties.remove(campagne.id);
    base.cartes.remove(campagne.id);
    base.preparees.remove(campagne.id);
    base.signaler();
  }

  @override
  Future<PriveCampagne> lirePrive(String campagneId) async {
    _exigerMj(_lire(campagneId));
    return base.prives[campagneId] ?? const PriveCampagne();
  }

  @override
  Future<void> ecrirePrive(String campagneId, PriveCampagne prive) async {
    _exigerMj(_lire(campagneId));
    base.prives[campagneId] = prive;
    base.signaler();
  }

  @override
  Future<Map<int, String>> lireRecaps(String campagneId) async {
    final c = _lire(campagneId);
    if (!c.joueurs.contains(uid)) _exigerMj(c);
    return Map.of(base.recaps[campagneId] ?? const {});
  }

  @override
  Future<void> ecrireRecap(String campagneId, int numero, String texte) async {
    final c = _lire(campagneId);
    // Joueur autorisé par le MJ (3/12/2026).
    if (!c.joueurs.contains(uid) || !c.parametres.editeurNotes(uid)) {
      _exigerMj(c);
    }
    (base.recaps[campagneId] ??= {})[numero] = texte;
  }

  @override
  Future<Map<int, DateTime>> lireDatesRecaps(String campagneId) async {
    final c = _lire(campagneId);
    if (!c.joueurs.contains(uid)) _exigerMj(c);
    return Map.of(base.datesRecaps[campagneId] ?? const {});
  }

  @override
  Future<void> ecrireDateRecap(
    String campagneId,
    int numero,
    DateTime date,
  ) async {
    _exigerMj(_lire(campagneId));
    (base.datesRecaps[campagneId] ??= {})[numero] = date;
  }

  @override
  Future<String> nouveauCode(Campagne campagne) async {
    _exigerMj(campagne);
    final c = _lire(campagne.id);
    base.codes.remove(c.code);
    final code = base.codeLibre();
    base.codes[code] = c.id;
    _ecrire(c.copie(code: code));
    return code;
  }

  @override
  Stream<List<MembreCampagne>> ecouterMembres(String campagneId) async* {
    List<MembreCampagne> liste() => [
          ...?base.membres[campagneId]?.values,
        ]..sort((a, b) => a.date.compareTo(b.date));
    yield liste();
    await for (final _ in base.changements) {
      yield liste();
    }
  }

  @override
  Future<Campagne> trouverParCode(String code) async {
    final id = base.codes[CodeInvitation.normaliser(code)];
    final c = id == null ? null : base.campagnes[id];
    if (c == null) {
      throw const ErreurCampagne(
          'Code inconnu : vérifie-le auprès de ton MJ (il a pu le changer).');
    }
    return c;
  }

  @override
  Future<void> demander(Campagne campagne, MembreCampagne membre) async {
    final c = _lire(campagne.id);
    ReglesCampagne.verifierDemande(c, uid);
    base.membres[c.id]![uid] = membre.copie(statut: StatutMembre.demande);
    _ecrire(c.copie(demandes: {...c.demandes, uid}.toList()));
  }

  @override
  Future<void> accepter(Campagne campagne, String joueur) async {
    _exigerMj(campagne);
    final c = _lire(campagne.id);
    final m = base.membres[c.id]?[joueur];
    if (m == null) {
      throw const ErreurCampagne('Cette demande n\'existe plus.');
    }
    if (c.complete) {
      throw const ErreurCampagne(
          'La campagne est complète : augmente le nombre de joueurs dans '
          'les paramètres.');
    }
    base.membres[c.id]![joueur] = m.copie(statut: StatutMembre.accepte);
    _ecrire(c.copie(
      demandes: [...c.demandes]..remove(joueur),
      joueurs: {...c.joueurs, joueur}.toList(),
    ));
  }

  @override
  Future<void> retirer(Campagne campagne, String joueur) async {
    _exigerMj(campagne);
    final c = _lire(campagne.id);
    base.membres[c.id]?.remove(joueur);
    _ecrire(c.copie(
      demandes: [...c.demandes]..remove(joueur),
      joueurs: [...c.joueurs]..remove(joueur),
    ));
  }

  @override
  Future<void> quitter(Campagne campagne) async {
    final c = _lire(campagne.id);
    base.membres[c.id]?.remove(uid);
    _ecrire(c.copie(
      demandes: [...c.demandes]..remove(uid),
      joueurs: [...c.joueurs]..remove(uid),
    ));
  }

  @override
  Future<void> demarrerSeance(Campagne campagne) async {
    _exigerMj(campagne);
    final c = _lire(campagne.id);
    // Une séance commence en exploration, au lieu où la précédente a fini.
    final partie = base.parties[c.id];
    if (partie != null) partie.etat = partie.etat.nouvelleSeance();
    final seance =
        Seance(numero: (c.seance?.numero ?? 0) + 1, debut: _horloge());
    (base.datesRecaps[c.id] ??= {})[seance.numero] = seance.debut;
    _ecrire(c.copie(seance: seance));
  }

  @override
  Future<void> nommerSeance(Campagne campagne, int numero, String nom) async {
    _exigerMj(campagne);
    final c = _lire(campagne.id);
    _ecrire(c.copie(nomsSeances: {...c.nomsSeances, numero: nom.trim()}));
  }

  @override
  Future<void> terminerSeance(Campagne campagne) async {
    _exigerMj(campagne);
    final c = _lire(campagne.id);
    final s = c.seance;
    if (s == null) return;
    _ecrire(c.copie(
      seance: Seance(numero: s.numero, debut: s.debut, enCours: false),
    ));
  }

  @override
  Future<Personnage?> lireFiche(String personnageId) async {
    final f = base.fiches[personnageId];
    if (f == null) return null;
    if (f.proprietaire != uid && !f.partage.contains(uid)) return null;
    return f.fiche;
  }

  @override
  Stream<Personnage?> ecouterFiche(String personnageId) async* {
    yield await lireFiche(personnageId);
    await for (final _ in base.changements) {
      yield await lireFiche(personnageId);
    }
  }

  @override
  Future<void> ecrireFiche(Personnage personnage) async {
    final f = base.fiches[personnage.id];
    if (f == null || !f.editeurs.contains(uid)) {
      throw const ErreurCampagne('Cette fiche n\'est pas modifiable.');
    }
    base.fiches[personnage.id] = (
      fiche: personnage,
      proprietaire: f.proprietaire,
      partage: f.partage,
      editeurs: f.editeurs,
    );
    base.signaler();
  }

  @override
  Future<void> partagerFiche(
    String personnageId,
    List<String> uids, {
    List<String> editeurs = const [],
  }) async {
    final f = base.fiches[personnageId];
    // Comme Firestore : une fiche pas encore en ligne ne peut pas être
    // partagée (envoi différé).
    if (f == null) throw StateError('fiche absente en ligne');
    if (f.proprietaire != uid) return;
    base.fiches[personnageId] = (
      fiche: f.fiche,
      proprietaire: f.proprietaire,
      partage: uids,
      editeurs: editeurs,
    );
  }

  @override
  Stream<List<CarteCampagne>> ecouterCartes(Campagne campagne) async* {
    List<CarteCampagne> liste() {
      final c = base.campagnes[campagne.id];
      if (c == null) return const [];
      final mj = c.estMj(uid);
      if (!mj && !c.joueurs.contains(uid)) return const [];
      return [
        for (final x in (base.cartes[campagne.id] ?? const {}).values)
          if (mj || x.carte.visiblePar(uid)) x.carte,
      ]..sort((a, b) => a.ajouteeLe.compareTo(b.ajouteeLe));
    }

    yield liste();
    await for (final _ in base.changements) {
      yield liste();
    }
  }

  @override
  Future<void> ajouterCarte(
    Campagne campagne, {
    required String nom,
    required Uint8List image,
    required int largeur,
    required int hauteur,
  }) async {
    _exigerMj(campagne);
    final cartes = base.cartes[campagne.id] ??= {};
    if (cartes.length >= CarteCampagne.maxParCampagne) {
      throw const ErreurCampagne(
        'Nombre maximum de cartes atteint : supprimes-en une.',
      );
    }
    final id = base.nouvelId();
    cartes[id] = (
      carte: CarteCampagne(
        id: id,
        nom: CarteCampagne.nomPropre(nom),
        largeur: largeur,
        hauteur: hauteur,
        octets: image.length,
        ajouteeLe: _horloge(),
      ),
      image: image,
    );
    base.signaler();
  }

  @override
  Future<void> modifierCarte(Campagne campagne, CarteCampagne carte) async {
    _exigerMj(campagne);
    final x = base.cartes[campagne.id]?[carte.id];
    if (x == null) throw const ErreurCampagne('Cette carte n\'existe plus.');
    base.cartes[campagne.id]![carte.id] = (
      carte: x.carte.copie(
        nom: CarteCampagne.nomPropre(carte.nom),
        diffusee: carte.diffusee,
        visiblePour: carte.visiblePour,
        grille: carte.grille,
        colonnes: carte.colonnes,
        epaisseur: carte.epaisseur,
        decalageX: carte.decalageX,
        decalageY: carte.decalageY,
        brouillard: carte.brouillard,
      ),
      image: x.image,
    );
    base.signaler();
  }

  @override
  Future<void> supprimerCarte(Campagne campagne, CarteCampagne carte) async {
    _exigerMj(campagne);
    base.cartes[campagne.id]?.remove(carte.id);
    base.pions[campagne.id]?.remove(carte.id);
    base.marqueurs[campagne.id]?.remove(carte.id);
    base.signaux[campagne.id]?.remove(carte.id);
    base.preparees[campagne.id]?.removeWhere((_, c) => c.carte == carte.id);
    base.signaler();
  }

  @override
  Future<Uint8List> lireImageCarte(
    Campagne campagne,
    CarteCampagne carte,
  ) async {
    final c = _lire(campagne.id);
    final x = base.cartes[campagne.id]?[carte.id];
    final permis = c.estMj(uid) ||
        c.joueurs.contains(uid) && (x?.carte.visiblePar(uid) ?? false);
    if (x == null || !permis) {
      throw const ErreurCampagne('Cette carte n\'est pas disponible.');
    }
    return x.image;
  }

  /// MJ, ou membre si la carte lui est montrée (à tous ou à lui).
  bool _litCarte(Campagne campagne, CarteCampagne carte) {
    final c = base.campagnes[campagne.id];
    if (c == null) return false;
    final x = base.cartes[campagne.id]?[carte.id];
    return c.estMj(uid) ||
        c.joueurs.contains(uid) && (x?.carte.visiblePar(uid) ?? false);
  }

  @override
  Stream<List<PionCarte>> ecouterPions(
      Campagne campagne, CarteCampagne carte) async* {
    List<PionCarte> liste() => _litCarte(campagne, carte)
        ? (base.pions[campagne.id]?[carte.id]?.values.toList() ?? [])
        : const [];
    yield liste();
    await for (final _ in base.changements) {
      yield liste();
    }
  }

  /// Comme les règles en ligne : le MJ, ou le PJ selon les permissions.
  void _exigerPion(Campagne campagne, CarteCampagne carte, PionCarte pion) {
    final c = _lire(campagne.id);
    if (c.estMj(uid)) return;
    final avant = base.pions[campagne.id]?[carte.id]?[pion.id];
    bool permis(PionCarte p) => c.parametres
        .pjGerePion(uid, (proprietaire: p.proprietaire, allie: p.allie));
    if (!_litCarte(campagne, carte) ||
        !permis(pion) ||
        (avant != null && !permis(avant))) {
      throw const ErreurCampagne('Tu ne peux pas gérer ce pion.');
    }
  }

  @override
  Future<void> placerPion(
      Campagne campagne, CarteCampagne carte, PionCarte pion) async {
    _exigerPion(campagne, carte, pion);
    ((base.pions[campagne.id] ??= {})[carte.id] ??= {})[pion.id] = pion;
    base.signaler();
  }

  @override
  Future<void> retirerPion(
      Campagne campagne, CarteCampagne carte, PionCarte pion) async {
    _exigerPion(campagne, carte, pion);
    base.pions[campagne.id]?[carte.id]?.remove(pion.id);
    base.signaler();
  }

  @override
  Future<void> retirerPionsDe(Campagne campagne, String id) async {
    _exigerMj(campagne);
    for (final pions in base.pions[campagne.id]?.values ??
        const <Map<String, PionCarte>>[]) {
      pions.remove(id);
    }
    base.signaler();
  }

  Stream<T> _suivreCarte<T>(T Function() lire) async* {
    yield lire();
    await for (final _ in base.changements) {
      yield lire();
    }
  }

  @override
  Stream<List<MarqueurCarte>> ecouterMarqueurs(
          Campagne campagne, CarteCampagne carte) =>
      _suivreCarte(() => _litCarte(campagne, carte)
          ? (base.marqueurs[campagne.id]?[carte.id]?.values.toList() ?? [])
          : <MarqueurCarte>[]);

  @override
  Future<void> placerMarqueur(
      Campagne campagne, CarteCampagne carte, MarqueurCarte marqueur) async {
    _exigerMj(campagne);
    final m = marqueur.id.isNotEmpty
        ? marqueur
        : MarqueurCarte.depuisJson(base.nouvelId(), marqueur.versJson());
    ((base.marqueurs[campagne.id] ??= {})[carte.id] ??= {})[m.id] = m;
    base.signaler();
  }

  @override
  Future<void> retirerMarqueur(
      Campagne campagne, CarteCampagne carte, String id) async {
    _exigerMj(campagne);
    base.marqueurs[campagne.id]?[carte.id]?.remove(id);
    base.signaler();
  }

  @override
  Stream<List<SignalCarte>> ecouterSignaux(
          Campagne campagne, CarteCampagne carte) =>
      _suivreCarte(() => _litCarte(campagne, carte)
          ? (base.signaux[campagne.id]?[carte.id]?.values.toList() ?? [])
          : <SignalCarte>[]);

  @override
  Future<void> pointer(
      Campagne campagne, CarteCampagne carte, SignalCarte signal) async {
    if (!_litCarte(campagne, carte)) {
      throw const ErreurCampagne('Cette carte n\'est pas disponible.');
    }
    final s = SignalCarte.depuisJson(uid, signal.versJson());
    ((base.signaux[campagne.id] ??= {})[carte.id] ??= {})[uid] = s;
    base.signaler();
  }

  @override
  Stream<List<CreatureSeance>> ecouterPreparees(Campagne campagne) =>
      _suivreCarte(() => base.campagnes[campagne.id]?.estMj(uid) ?? false
          ? (base.preparees[campagne.id]?.values.toList() ?? [])
          : <CreatureSeance>[]);

  @override
  Future<String> preparerCreature(
      Campagne campagne, CreatureSeance creature) async {
    _exigerMj(campagne);
    final id = creature.id.isNotEmpty ? creature.id : 'prep-${base.nouvelId()}';
    (base.preparees[campagne.id] ??= {})[id] = CreatureSeance.depuisDocuments(
      id,
      creature.versPublic(campagne.parametres),
      creature.versMj(),
    );
    base.signaler();
    return id;
  }

  @override
  Future<void> retirerPreparee(Campagne campagne, String id) async {
    _exigerMj(campagne);
    base.preparees[campagne.id]?.remove(id);
    base.signaler();
  }
}

/// Réunit deux listes de cartes suivies en direct (4/12/2026 : cartes
/// diffusées à tous + cartes montrées à ce PJ), sans doublon, par date.
/// Rien n'est émis avant que les deux aient répondu.
Stream<List<CarteCampagne>> fusionnerCartes(
  Stream<List<CarteCampagne>> a,
  Stream<List<CarteCampagne>> b,
) {
  List<CarteCampagne>? la;
  List<CarteCampagne>? lb;
  StreamSubscription<List<CarteCampagne>>? sa;
  StreamSubscription<List<CarteCampagne>>? sb;
  late final StreamController<List<CarteCampagne>> sortie;
  void emettre() {
    if (la == null || lb == null) return;
    final parId = {
      for (final c in [...la!, ...lb!]) c.id: c
    };
    sortie.add(parId.values.toList()
      ..sort((x, y) => x.ajouteeLe.compareTo(y.ajouteeLe)));
  }

  sortie = StreamController<List<CarteCampagne>>(
    onListen: () {
      sa = a.listen((v) {
        la = v;
        emettre();
      }, onError: sortie.addError);
      sb = b.listen((v) {
        lb = v;
        emettre();
      }, onError: sortie.addError);
    },
    onCancel: () async {
      await sa?.cancel();
      await sb?.cancel();
    },
  );
  return sortie.stream;
}
