import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:odyssee_vagabonds/data/campagnes.dart';
import 'package:odyssee_vagabonds/data/echange_campagne.dart';
import 'package:odyssee_vagabonds/data/compte.dart';
import 'package:odyssee_vagabonds/data/personnage_repository.dart';
import 'package:odyssee_vagabonds/data/referentiel.dart';
import 'package:odyssee_vagabonds/models/campagne.dart';
import 'package:odyssee_vagabonds/models/carte_campagne.dart';
import 'package:odyssee_vagabonds/models/classe.dart';
import 'package:odyssee_vagabonds/models/personnage.dart';
import 'package:odyssee_vagabonds/models/race.dart';
import 'package:odyssee_vagabonds/screens/campagnes/campagnes_screen.dart';
import 'package:odyssee_vagabonds/screens/campagnes/cartes_campagne.dart';
import 'package:odyssee_vagabonds/screens/creation_screen.dart';
import 'package:odyssee_vagabonds/state/campagnes_controller.dart';
import 'package:odyssee_vagabonds/state/compte_controller.dart';
import 'package:odyssee_vagabonds/state/personnages_controller.dart';

/// Campagnes (03/11/2026) : parties à plusieurs menées par un MJ, code
/// d'invitation validé par le MJ, un personnage par joueur, fiches
/// partagées selon les paramètres, séances.

/// Compte déjà connecté (ou non) pour les tests.
class _Compte implements ServiceCompte {
  _Compte(this._actuel);

  final Utilisateur? _actuel;

  @override
  bool get disponible => true;
  @override
  Utilisateur? get actuel => _actuel;
  @override
  Stream<Utilisateur?> get changements => const Stream.empty();
  @override
  Future<void> connexionEmail(String email, String motDePasse) async {}
  @override
  Future<void> creerCompte(String email, String motDePasse) async {}
  @override
  Future<void> connexionGoogle() async {}
  @override
  Future<void> motDePasseOublie(String email) async {}
  @override
  Future<void> deconnexion() async {}
  @override
  Future<void> supprimerCompte() async {}
}

const _nain = Race(id: 'nain', nom: 'Nain', deVie: 8, deMana: 4);
const _guerrier = Classe(
  id: 'guerrier',
  nom: 'Guerrier',
  modifDeVie: ModifDe.plus,
  modifDeMana: ModifDe.moins,
);

Personnage _brom() => Personnage(
      id: 'brom',
      nom: 'Brom',
      raceId: 'nain',
      classeId: 'guerrier',
      niveau: 2,
    );

MembreCampagne _membre(String uid, String nom, Personnage p) => MembreCampagne(
      uid: uid,
      nom: nom,
      personnageId: p.id,
      personnageNom: p.nom,
      personnageResume: 'Nain · Guerrier · niveau ${p.niveau}',
      date: DateTime(2026, 11, 3),
    );

/// Contrôleurs d'un compte connecté à [base].
Future<
        ({
          CompteController compte,
          CampagnesController campagnes,
          PersonnagesController personnages,
        })>
    _connecter(BaseCampagnesMemoire base, Utilisateur? u,
        {List<Personnage> fiches = const []}) async {
  final personnages = PersonnagesController(EnMemoirePersonnageRepository());
  await personnages.charger();
  final compte = CompteController(
    service: _Compte(u),
    personnages: personnages,
    local: personnages.repository,
    depotEnLigne: (_) => EnMemoireDepotEnLigne(fiches),
  );
  await compte.demarrer();
  final campagnes = CampagnesController(
    compte: compte,
    service: (u) => ServiceCampagnesMemoire(base, u.uid),
  );
  return (compte: compte, campagnes: campagnes, personnages: personnages);
}

void main() {
  group('code d\'invitation', () {
    test('un mot et 4 chiffres, saisie tolérante', () {
      final code = CodeInvitation.generer(Random(1));
      expect(CodeInvitation.valide(code), isTrue);
      expect(code, matches(RegExp(r'^[A-Z]+-\d{4}$')));
      expect(CodeInvitation.normaliser(' loup 4827 '), 'LOUP-4827');
      expect(CodeInvitation.normaliser('loup4827'), 'LOUP-4827');
      expect(CodeInvitation.normaliser('Loup-4827'), 'LOUP-4827');
      expect(CodeInvitation.valide('LOUP-48'), isFalse);
    });
  });

  group('service (MJ et joueurs)', () {
    late BaseCampagnesMemoire base;
    late ServiceCampagnesMemoire mj, joueur, autre;

    setUp(() {
      base = BaseCampagnesMemoire(Random(3));
      mj = ServiceCampagnesMemoire(base, 'mj');
      joueur = ServiceCampagnesMemoire(base, 'j1');
      autre = ServiceCampagnesMemoire(base, 'j2');
    });

    test('création : nom obligatoire, code, script privé', () async {
      expect(() => mj.creer(nom: '  ', mjNom: 'Ben'),
          throwsA(isA<ErreurCampagne>()));
      final c = await mj.creer(
        nom: ' Les ombres de Valfroid ',
        mjNom: 'Ben',
        prive: const PriveCampagne(script: 'Acte I', notes: 'PNJ'),
        parametres: const ParametresCampagne(joueursMax: 2),
      );
      expect(c.nom, 'Les ombres de Valfroid');
      expect(CodeInvitation.valide(c.code), isTrue);
      expect((await mj.lirePrive(c.id)).script, 'Acte I');
      // Le script n'est pas lisible par un joueur.
      expect(() => joueur.lirePrive(c.id), throwsA(isA<ErreurCampagne>()));
    });

    test('rejoindre : code, demande, acceptation par le MJ', () async {
      final c = await mj.creer(
        nom: 'Valfroid',
        mjNom: 'Ben',
        parametres: const ParametresCampagne(joueursMax: 1),
      );
      final trouvee = await joueur.trouverParCode(c.code.toLowerCase());
      expect(trouvee.id, c.id);
      await joueur.demander(trouvee, _membre('j1', 'Léa', _brom()));
      expect(base.campagnes[c.id]!.demandes, ['j1']);
      expect(base.membres[c.id]!['j1']!.statut, StatutMembre.demande);
      // Un joueur ne peut pas accepter.
      expect(() => joueur.accepter(c, 'j1'), throwsA(isA<ErreurCampagne>()));
      await mj.accepter(c, 'j1');
      final apres = base.campagnes[c.id]!;
      expect(apres.joueurs, ['j1']);
      expect(apres.demandes, isEmpty);
      expect(base.membres[c.id]!['j1']!.statut, StatutMembre.accepte);
      // Complète (1 joueur max) : plus de demande possible.
      await expectLater(
        autre.demander(apres, _membre('j2', 'Tom', _brom())),
        throwsA(isA<ErreurCampagne>()
            .having((e) => e.message, 'message', contains('complète'))),
      );
      // Le MJ ne peut pas rejoindre sa propre campagne.
      expect(() => mj.demander(apres, _membre('mj', 'Ben', _brom())),
          throwsA(isA<ErreurCampagne>()));
    });

    test('refus, départ, nouveau code', () async {
      final c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      await joueur.demander(c, _membre('j1', 'Léa', _brom()));
      await mj.retirer(c, 'j1');
      expect(base.campagnes[c.id]!.demandes, isEmpty);
      expect(base.membres[c.id], isEmpty);
      await joueur.demander(c, _membre('j1', 'Léa', _brom()));
      await mj.accepter(c, 'j1');
      await joueur.quitter(base.campagnes[c.id]!);
      expect(base.campagnes[c.id]!.joueurs, isEmpty);
      // Nouveau code : l'ancien ne marche plus.
      final nouveau = await mj.nouveauCode(base.campagnes[c.id]!);
      expect(nouveau, isNot(c.code));
      await expectLater(
          joueur.trouverParCode(c.code), throwsA(isA<ErreurCampagne>()));
      expect((await joueur.trouverParCode(nouveau)).id, c.id);
    });

    test('séances numérotées, démarrées et terminées par le MJ', () async {
      final c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      expect(() => joueur.demarrerSeance(c), throwsA(isA<ErreurCampagne>()));
      await mj.demarrerSeance(c);
      expect(base.campagnes[c.id]!.seance?.numero, 1);
      expect(base.campagnes[c.id]!.seanceEnCours, isTrue);
      await mj.terminerSeance(c);
      expect(base.campagnes[c.id]!.seanceEnCours, isFalse);
      await mj.demarrerSeance(c);
      expect(base.campagnes[c.id]!.seance?.numero, 2);
    });

    test('suppression : campagne, code et membres', () async {
      final c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      expect(() => joueur.supprimer(c), throwsA(isA<ErreurCampagne>()));
      await mj.supprimer(c);
      expect(base.campagnes, isEmpty);
      expect(base.codes, isEmpty);
    });
  });

  group('contrôleur', () {
    test('changement de personnage : fiche partagée une fois en ligne',
        () async {
      final base = BaseCampagnesMemoire(Random(6));
      final brom = _brom();
      final aria = Personnage(
          id: 'aria', nom: 'Aria', raceId: 'nain', classeId: 'guerrier');
      base.fiches['brom'] =
          (fiche: brom, proprietaire: 'j1', partage: [], editeurs: []);
      final mj =
          await _connecter(base, const Utilisateur(uid: 'mj', nom: 'Ben'));
      final j = await _connecter(base, const Utilisateur(uid: 'j1', nom: 'Léa'),
          fiches: [brom, aria]);
      final s = mj.campagnes.serviceActuel!;
      final c = await s.creer(nom: 'Loup', mjNom: 'Ben');
      final sj = j.campagnes.serviceActuel!;
      await sj.demander(c, _membre('j1', 'Léa', brom));
      await s.accepter(base.campagnes[c.id]!, 'j1');
      await pumpEventQueue();
      expect(base.fiches['brom']!.partage, ['mj']);

      // Changement pour Aria, pas encore en ligne (envoi différé) : le
      // partage échoue, sans bloquer.
      await sj.quitter(base.campagnes[c.id]!);
      await sj.demander(base.campagnes[c.id]!, _membre('j1', 'Léa', aria));
      await s.accepter(base.campagnes[c.id]!, 'j1');
      await pumpEventQueue();
      expect(base.fiches['aria'], isNull);
      expect(base.fiches['brom']!.partage, isEmpty);

      // La fiche arrive en ligne ; à la synchronisation suivante, elle est
      // partagée avec le MJ (lecture et modification).
      base.fiches['aria'] =
          (fiche: aria, proprietaire: 'j1', partage: [], editeurs: []);
      await j.compte.synchroniser();
      await pumpEventQueue();
      expect(base.fiches['aria']!.partage, ['mj']);
      expect(base.fiches['aria']!.editeurs, ['mj']);
      expect(await s.lireFiche('aria'), isNotNull);

      for (final x in [mj, j]) {
        x.campagnes.dispose();
        x.compte.dispose();
        x.personnages.dispose();
      }
    });

    test('fiches entre PJ pendant la séance seulement (permission)', () async {
      final base = BaseCampagnesMemoire(Random(7));
      final brom = _brom();
      base.fiches['brom'] =
          (fiche: brom, proprietaire: 'j1', partage: [], editeurs: []);
      final mj =
          await _connecter(base, const Utilisateur(uid: 'mj', nom: 'Ben'));
      final j = await _connecter(base, const Utilisateur(uid: 'j1', nom: 'Léa'),
          fiches: [brom]);
      final s = mj.campagnes.serviceActuel!;
      final c = await s.creer(
        nom: 'Valfroid',
        mjNom: 'Ben',
        parametres: const ParametresCampagne(pjVoientFichesEnSeance: true),
      );
      final aria = Personnage(
          id: 'aria', nom: 'Aria', raceId: 'nain', classeId: 'guerrier');
      await j.campagnes.serviceActuel!.demander(c, _membre('j1', 'Léa', brom));
      await ServiceCampagnesMemoire(base, 'j2')
          .demander(base.campagnes[c.id]!, _membre('j2', 'Tom', aria));
      await s.accepter(base.campagnes[c.id]!, 'j1');
      await s.accepter(base.campagnes[c.id]!, 'j2');
      await pumpEventQueue();
      // Hors séance : le MJ seulement.
      expect(base.fiches['brom']!.partage, ['mj']);
      await s.demarrerSeance(base.campagnes[c.id]!);
      await pumpEventQueue();
      expect(base.fiches['brom']!.partage, unorderedEquals(['mj', 'j2']));
      await s.terminerSeance(base.campagnes[c.id]!);
      await pumpEventQueue();
      expect(base.fiches['brom']!.partage, ['mj']);
      for (final x in [mj, j]) {
        x.campagnes.dispose();
        x.compte.dispose();
        x.personnages.dispose();
      }
    });

    test('MJ / joueur, séance signalée, fiche partagée avec le MJ', () async {
      final base = BaseCampagnesMemoire(Random(5));
      final brom = _brom();
      base.fiches['brom'] =
          (fiche: brom, proprietaire: 'j1', partage: [], editeurs: []);
      final mj =
          await _connecter(base, const Utilisateur(uid: 'mj', nom: 'Ben'));
      final j = await _connecter(base, const Utilisateur(uid: 'j1', nom: 'Léa'),
          fiches: [brom]);
      final seances = <Campagne>[];
      final abonnement = j.campagnes.nouvellesSeances.listen(seances.add);

      final s = mj.campagnes.serviceActuel!;
      final c = await s.creer(nom: 'Valfroid', mjNom: 'Ben');
      await pumpEventQueue();
      expect(mj.campagnes.commeMj.single.nom, 'Valfroid');
      expect(mj.campagnes.commeJoueur, isEmpty);

      await j.campagnes.serviceActuel!.demander(c, _membre('j1', 'Léa', brom));
      await pumpEventQueue();
      expect(j.campagnes.commeJoueur.single.id, c.id);
      // Fiche visible du MJ (paramètre par défaut) dès la demande.
      expect(base.fiches['brom']!.partage, ['mj']);
      expect(await s.lireFiche('brom'), isNotNull);

      await s.accepter(c, 'j1');
      await s.demarrerSeance(base.campagnes[c.id]!);
      await pumpEventQueue();
      expect(j.campagnes.seancesEnCours.single.id, c.id);
      expect(seances.single.seance?.numero, 1);

      // Le joueur quitte : sa fiche n'est plus partagée.
      await j.campagnes.serviceActuel!.quitter(base.campagnes[c.id]!);
      await pumpEventQueue();
      expect(j.campagnes.commeJoueur, isEmpty);
      expect(base.fiches['brom']!.partage, isEmpty);
      expect(await s.lireFiche('brom'), isNull);

      await abonnement.cancel();
      for (final x in [mj, j]) {
        x.campagnes.dispose();
        x.compte.dispose();
        x.personnages.dispose();
      }
    });
  });

  group('écrans', () {
    Future<
        ({
          CompteController compte,
          CampagnesController campagnes,
          PersonnagesController personnages,
        })> ouvrir(
      WidgetTester tester,
      BaseCampagnesMemoire base,
      Utilisateur? u, {
      List<Personnage> fiches = const [],
    }) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final x = await _connecter(base, u, fiches: fiches);
      await tester.pumpWidget(MaterialApp(
        home: CampagnesScreen(
          contexte: ContexteCampagnes(
            campagnes: x.campagnes,
            personnages: x.personnages,
            referentiel: const Referentiel(
              races: [_nain],
              classes: [_guerrier],
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return x;
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('sans compte : invitation à se connecter', (tester) async {
      await ouvrir(tester, BaseCampagnesMemoire(), null);
      expect(find.byKey(const Key('campagnes-connexion')), findsOneWidget);
      expect(find.byKey(const Key('campagnes-mj')), findsNothing);
    });

    testWidgets('MJ : création en 4 étapes, code à envoyer, onglets',
        (tester) async {
      final base = BaseCampagnesMemoire(Random(9));
      await ouvrir(tester, base, const Utilisateur(uid: 'mj', nom: 'Ben'));
      expect(find.text('En tant que maître du jeu'), findsOneWidget);
      expect(find.text('En tant que joueur'), findsOneWidget);
      await tap(tester, find.byKey(const Key('campagnes-mj')));
      await tap(tester, find.byKey(const Key('nouvelle-campagne')));
      await tester.enterText(
          find.byKey(const Key('campagne-nom')), 'Les ombres de Valfroid');
      await tap(tester, find.byKey(const Key('etape-suivante-0')));
      await tester.enterText(
          find.byKey(const Key('campagne-script')), 'Acte I : la brume');
      await tap(tester, find.byKey(const Key('etape-suivante-1')));
      await tap(tester, find.byKey(const Key('etape-suivante-2')));
      // Paramètres : 3 joueurs au plus.
      await tap(tester, find.byKey(const Key('joueurs-max-moins')));
      await tap(tester, find.byKey(const Key('joueurs-max-moins')));
      await tap(tester, find.byKey(const Key('creer-campagne')));

      final c = base.campagnes.values.single;
      expect(c.nom, 'Les ombres de Valfroid');
      expect(c.parametres.joueursMax, 3);
      expect(base.prives[c.id]!.script, 'Acte I : la brume');
      // Directement la page de la campagne, avec le code à copier.
      expect(find.text(c.code), findsOneWidget);
      expect(find.byKey(const Key('copier-code')), findsOneWidget);
      expect(find.byKey(const Key('code-campagne')), findsOneWidget);
      expect(find.byKey(const Key('onglet-script')), findsOneWidget);

      // Démarrer une séance.
      await tap(tester, find.byKey(const Key('bouton-seance')));
      await tap(tester, find.byKey(const Key('confirmer-seance')));
      expect(base.campagnes[c.id]!.seanceEnCours, isTrue);
      await tap(tester, find.byKey(const Key('seance-parametres')));
      expect(find.byKey(const Key('etat-seance')), findsOneWidget);
      await tap(tester, find.byKey(const Key('terminer-seance')));
      await tap(tester, find.byKey(const Key('confirmer-cloture')));
      expect(base.campagnes[c.id]!.seanceEnCours, isFalse);
    });

    testWidgets('rejoindre la séance ferme le message d\'avertissement',
        (tester) async {
      final base = BaseCampagnesMemoire(Random(6));
      final mj = ServiceCampagnesMemoire(base, 'mj');
      final c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      await mj.demarrerSeance(c);
      final x = await ouvrir(tester, base, const Utilisateur(uid: 'j1'));
      final contexte = ContexteCampagnes(
        campagnes: x.campagnes,
        personnages: x.personnages,
        referentiel: const Referentiel(races: [_nain], classes: [_guerrier]),
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Séance démarrée')),
                );
              },
              onLongPress: () =>
                  ouvrirSeance(context, contexte, base.campagnes[c.id]!),
              child: const Text('action'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('action'));
      await tester.pumpAndSettle();
      expect(find.text('Séance démarrée'), findsOneWidget);
      await tester.longPress(find.text('action'));
      await tester.pumpAndSettle();
      expect(find.text('Séance démarrée'), findsNothing);
    });

    testWidgets('joueur : code, personnage, demande envoyée', (tester) async {
      final base = BaseCampagnesMemoire(Random(4));
      final c = await ServiceCampagnesMemoire(base, 'mj')
          .creer(nom: 'Valfroid', mjNom: 'Ben', description: 'Brume et loups');
      final x = await ouvrir(
        tester,
        base,
        const Utilisateur(uid: 'j1', nom: 'Léa'),
        fiches: [_brom()],
      );
      await tap(tester, find.byKey(const Key('campagnes-joueur')));
      await tap(tester, find.byKey(const Key('rejoindre-campagne')));
      // Code inconnu : message clair.
      await tester.enterText(
          find.byKey(const Key('code-rejoindre')), 'ours 1111');
      await tap(tester, find.byKey(const Key('chercher-campagne')));
      expect(find.byKey(const Key('erreur-rejoindre')), findsOneWidget);
      // Bon code (saisi en minuscules) : la campagne s'affiche.
      await tester.enterText(find.byKey(const Key('code-rejoindre')),
          c.code.toLowerCase().replaceAll('-', ' '));
      await tap(tester, find.byKey(const Key('chercher-campagne')));
      expect(find.text('Brume et loups'), findsOneWidget);
      await tap(tester, find.byKey(const Key('choisir-brom')));
      await tap(tester, find.byKey(const Key('envoyer-demande')));
      expect(base.campagnes[c.id]!.demandes, ['j1']);
      expect(base.membres[c.id]!['j1']!.personnageNom, 'Brom');
      expect(find.text('Valfroid'), findsOneWidget);
      expect(find.textContaining('En attente du MJ'), findsOneWidget);
      // Le message de confirmation se ferme tout seul.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      x.campagnes.dispose();
    });

    testWidgets('joueur sans personnage : le crée en rejoignant',
        (tester) async {
      final base = BaseCampagnesMemoire(Random(4));
      final c = await ServiceCampagnesMemoire(base, 'mj')
          .creer(nom: 'Valfroid', mjNom: 'Ben', description: 'Brume');
      final x = await ouvrir(
        tester,
        base,
        const Utilisateur(uid: 'j1', nom: 'Léa'),
      );
      await tap(tester, find.byKey(const Key('campagnes-joueur')));
      await tap(tester, find.byKey(const Key('rejoindre-campagne')));
      await tester.enterText(find.byKey(const Key('code-rejoindre')), c.code);
      await tap(tester, find.byKey(const Key('chercher-campagne')));
      expect(find.textContaining('crée-le maintenant'), findsOneWidget);
      await tap(tester, find.byKey(const Key('creer-personnage-rejoindre')));
      // L'assistant de création s'ouvre, en mode « rendre le nouveau ».
      final creation =
          tester.widget<CreationScreen>(find.byType(CreationScreen));
      expect(creation.rendreLeNouveau, isTrue);
      // Fin de l'assistant (simulée) : le personnage est enregistré, puis
      // choisi pour la demande.
      await x.personnages.sauvegarder(_brom());
      Navigator.of(tester.element(find.byType(CreationScreen))).pop('brom');
      await tester.pumpAndSettle();
      expect(find.byType(CreationScreen), findsNothing);
      expect(
        tester
            .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
            .groupValue,
        'brom',
      );
      await tap(tester, find.byKey(const Key('envoyer-demande')));
      expect(base.membres[c.id]!['j1']!.personnageNom, 'Brom');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      x.campagnes.dispose();
    });

    testWidgets('MJ : importe une campagne exportée (4/12/2026)',
        (tester) async {
      final base = BaseCampagnesMemoire(Random(6));
      final mj = ServiceCampagnesMemoire(base, 'mj');
      final c = await mj.creer(
        nom: 'Valfroid',
        mjNom: 'Ben',
        prive: const PriveCampagne(script: 'Acte I'),
      );
      final texte = await EchangeCampagne.exporter(mj, c);
      final x =
          await ouvrir(tester, base, const Utilisateur(uid: 'lea', nom: 'Léa'));
      await tap(tester, find.byKey(const Key('campagnes-mj')));
      // Pas une campagne : message clair.
      lireFichierCampagne = () async => '{"nom": "Brom"}';
      await tap(tester, find.byKey(const Key('importer-campagne')));
      expect(find.textContaining('pas une campagne'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      lireFichierCampagne = () async => texte;
      addTearDown(() => lireFichierCampagne = () async => null);
      await tap(tester, find.byKey(const Key('importer-campagne')));
      final importee = base.campagnes.values.singleWhere((k) => k.mj == 'lea');
      expect((importee.nom, importee.mjNom), ('Valfroid', 'Léa'));
      expect(find.textContaining('importée'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      x.campagnes.dispose();
    });

    testWidgets('PJ : notes personnelles hors séance (5/12/2026)',
        (tester) async {
      final base = BaseCampagnesMemoire(Random(5));
      final mj = ServiceCampagnesMemoire(base, 'mj');
      final c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      await ServiceCampagnesMemoire(base, 'j1')
          .demander(base.campagnes[c.id]!, _membre('j1', 'Léa', _brom()));
      await mj.accepter(base.campagnes[c.id]!, 'j1');
      for (var i = 0; i < 2; i++) {
        await mj.demarrerSeance(base.campagnes[c.id]!);
        await mj.terminerSeance(base.campagnes[c.id]!);
      }
      final j1 = ServiceCampagnesMemoire(base, 'j1').seance;
      await j1.ecrireNote(base.campagnes[c.id]!, 1, 'Le maire ment');
      await j1.ecrireNote(base.campagnes[c.id]!, 2, 'Clé du puits');
      final x = await ouvrir(
        tester,
        base,
        const Utilisateur(uid: 'j1', nom: 'Léa'),
        fiches: [_brom()],
      );
      await tap(tester, find.byKey(const Key('campagnes-joueur')));
      await tap(tester, find.byKey(Key('campagne-${c.id}')));
      await tester.scrollUntilVisible(
          find.byKey(const Key('notes-personnelles')), 200);
      await tap(tester, find.byKey(const Key('notes-personnelles')));
      // Dernière séance au départ.
      expect(find.text('Clé du puits'), findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('texte-notes-perso')), 'Clé du puits, à droite');
      await tap(tester, find.byKey(const Key('enregistrer-notes-perso')));
      expect(await j1.lireNote(base.campagnes[c.id]!, 2),
          'Clé du puits, à droite');
      // Une autre séance.
      await tap(tester, find.byKey(const Key('notes-perso-seance')));
      await tap(tester, find.text('Séance 1').last);
      expect(find.text('Le maire ment'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      x.campagnes.dispose();
    });

    testWidgets(
        'changer de personnage : mêmes règles que pour rejoindre, '
        'création possible (4/12/2026)', (tester) async {
      final base = BaseCampagnesMemoire(Random(5));
      final mj = ServiceCampagnesMemoire(base, 'mj');
      final c = await mj.creer(
        nom: 'Valfroid',
        mjNom: 'Ben',
        parametres: const ParametresCampagne(personnageExistant: false),
      );
      final vieux = Personnage(
        id: 'vieux',
        nom: 'Vieux',
        raceId: 'nain',
        classeId: 'guerrier',
        creeLe: DateTime(2020),
      );
      await ServiceCampagnesMemoire(base, 'j1')
          .demander(base.campagnes[c.id]!, _membre('j1', 'Léa', _brom()));
      await mj.accepter(base.campagnes[c.id]!, 'j1');
      final x = await ouvrir(
        tester,
        base,
        const Utilisateur(uid: 'j1', nom: 'Léa'),
        fiches: [_brom(), vieux],
      );
      await tap(tester, find.byKey(const Key('campagnes-joueur')));
      await tap(tester, find.byKey(Key('campagne-${c.id}')));
      await tester.scrollUntilVisible(
          find.byKey(const Key('changer-personnage')), 200);
      await tap(tester, find.byKey(const Key('changer-personnage')));
      expect(
          find.byKey(const Key('nouveau-personnage-demande')), findsOneWidget);
      expect(
          find.text('Nain · Guerrier · niveau 1 · créé avant la campagne : '
              'refusé'),
          findsOneWidget);
      // Personnage refusé : rien ne se passe.
      await tap(tester, find.byKey(const Key('changer-vieux')));
      expect(find.byKey(const Key('changer-vieux')), findsOneWidget);
      expect(base.membres[c.id]!['j1']!.personnageId, 'brom');
      // Nouveau personnage : l'assistant de création s'ouvre.
      await tap(tester, find.byKey(const Key('creer-personnage-changer')));
      expect(
        tester
            .widget<CreationScreen>(find.byType(CreationScreen))
            .rendreLeNouveau,
        isTrue,
      );
      Navigator.of(tester.element(find.byType(CreationScreen))).pop();
      await tester.pumpAndSettle();
      x.campagnes.dispose();
    });
  });

  group('cartes de la campagne', () {
    final image = Uint8List.fromList(
      img.encodeJpg(
          img.Image(width: 40, height: 30)..clear(img.ColorRgb8(30, 90, 60))),
    );

    test('MJ : ajoute, renomme, diffuse, supprime ; PJ : diffusées seules',
        () async {
      final base = BaseCampagnesMemoire(Random(5));
      final mj = ServiceCampagnesMemoire(base, 'mj');
      final j1 = ServiceCampagnesMemoire(base, 'j1');
      final intrus = ServiceCampagnesMemoire(base, 'x');
      var c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      await j1.demander(
          c,
          MembreCampagne(
            uid: 'j1',
            nom: 'Léa',
            personnageId: 'brom',
            personnageNom: 'Brom',
            personnageResume: '',
            date: DateTime(2026),
          ));
      await mj.accepter(base.campagnes[c.id]!, 'j1');
      c = base.campagnes[c.id]!;
      await mj.ajouterCarte(c,
          nom: 'Port.png', image: image, largeur: 40, hauteur: 30);
      final carte = (await mj.ecouterCartes(c).first).single;
      expect((carte.nom, carte.diffusee, carte.octets),
          ('Port', false, image.length));
      // Pas diffusée : invisible et illisible pour le joueur.
      expect(await j1.ecouterCartes(c).first, isEmpty);
      await expectLater(
          j1.lireImageCarte(c, carte), throwsA(isA<ErreurCampagne>()));
      // Le joueur ne peut ni ajouter ni modifier.
      await expectLater(
        j1.ajouterCarte(c, nom: 'X', image: image, largeur: 1, hauteur: 1),
        throwsA(isA<ErreurCampagne>()),
      );
      await mj.modifierCarte(
          c, carte.copie(nom: 'Port du nord', diffusee: true));
      final vue = (await j1.ecouterCartes(c).first).single;
      expect(vue.nom, 'Port du nord');
      expect(await j1.lireImageCarte(c, vue), image);
      // Hors de la campagne : rien.
      expect(await intrus.ecouterCartes(c).first, isEmpty);
      await expectLater(
          intrus.lireImageCarte(c, vue), throwsA(isA<ErreurCampagne>()));
      await mj.supprimerCarte(c, vue);
      expect(await mj.ecouterCartes(c).first, isEmpty);
    });

    test('30 cartes au plus par campagne', () async {
      final base = BaseCampagnesMemoire(Random(5));
      final mj = ServiceCampagnesMemoire(base, 'mj');
      final c = await mj.creer(nom: 'Valfroid', mjNom: 'Ben');
      for (var i = 0; i < CarteCampagne.maxParCampagne; i++) {
        await mj.ajouterCarte(c,
            nom: 'C$i', image: image, largeur: 1, hauteur: 1);
      }
      await expectLater(
        mj.ajouterCarte(c, nom: 'Trop', image: image, largeur: 1, hauteur: 1),
        throwsA(isA<ErreurCampagne>()),
      );
      // Supprimer la campagne supprime ses cartes.
      await mj.supprimer(c);
      expect(base.cartes[c.id], isNull);
    });

    testWidgets('écran du MJ : ajouter, consulter, renommer, supprimer',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final base = BaseCampagnesMemoire(Random(5));
      final x =
          await _connecter(base, const Utilisateur(uid: 'mj', nom: 'Ben'));
      final c =
          await x.campagnes.serviceActuel!.creer(nom: 'Valfroid', mjNom: 'Ben');
      final contexte = ContexteCampagnes(
        campagnes: x.campagnes,
        personnages: x.personnages,
        referentiel: const Referentiel(races: [_nain], classes: [_guerrier]),
      );
      final png = img.encodePng(img.Image(width: 50, height: 20)
        ..clear(img.ColorRgb8(200, 200, 200)));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: GestionCartes(
            contexte: contexte,
            campagne: c,
            choisirFichier: () async => (nom: 'Donjon.png', octets: png),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Cartes (0/30)'), findsOneWidget);
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      // Ajout : nom proposé d'après le fichier.
      await tap(find.byKey(const Key('ajouter-carte')));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('nom-carte')))
            .controller!
            .text,
        'Donjon',
      );
      await tester.tap(find.byKey(const Key('valider-nom-carte')));
      await tester.pump();
      // Indication pendant l'ajout : étape et barre d'attente.
      expect(find.byKey(const Key('envoi-carte')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('etape-envoi-carte'))).data,
        startsWith('« Donjon » : réduction de l\'image'),
      );
      // Préparation de l'image (vrai calcul) : on attend la fin.
      for (var i = 0; i < 100 && (base.cartes[c.id]?.isEmpty ?? true); i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('envoi-carte')), findsNothing);
      final carte = base.cartes[c.id]!.values.single.carte;
      expect((carte.nom, carte.largeur, carte.hauteur), ('Donjon', 50, 20));
      expect(find.text('Cartes (1/30)'), findsOneWidget);
      // Hors séance : pas d'interrupteur de diffusion.
      expect(find.byKey(Key('diffuser-${carte.id}')), findsNothing);
      // Renommer.
      await tap(find.byKey(Key('menu-carte-${carte.id}')));
      await tap(find.byKey(const Key('renommer-carte')));
      await tester.enterText(find.byKey(const Key('nom-carte')), 'Crypte');
      await tap(find.byKey(const Key('valider-nom-carte')));
      expect(base.cartes[c.id]!.values.single.carte.nom, 'Crypte');
      // Consulter : l'image s'ouvre en grand.
      await tester.runAsync(() async {
        await tester.tap(find.text('Crypte'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(Key('vue-carte-${carte.id}')), findsOneWidget);
      // Grille réglée hors séance (22/11/2026) ; réglages affichés à
      // droite de la carte par défaut (paramètre, 5/12/2026), à cacher.
      expect(find.byKey(const Key('reglages-carte')), findsNothing);
      await tap(find.byKey(const Key('fermer-reglages')));
      expect(find.byKey(const Key('panneau-reglages')), findsNothing);
      await tap(find.byKey(const Key('reglages-carte')));
      expect(find.byKey(const Key('panneau-reglages')), findsOneWidget);
      await tap(find.byKey(const Key('grille-affichee')));
      expect(base.cartes[c.id]!.values.single.carte.grille, isTrue);
      expect(find.byKey(const Key('grille-carte')), findsOneWidget);
      // Écran étroit : les réglages s'ouvrent par-dessus, au bouton.
      tester.view.physicalSize = const Size(500, 1000);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('panneau-reglages')), findsNothing);
      await tap(find.byKey(const Key('reglages-carte')));
      expect(find.byKey(const Key('panneau-reglages')), findsOneWidget);
      await tap(find.byKey(const Key('fermer-reglages')));
      expect(find.byKey(const Key('panneau-reglages')), findsNothing);
      tester.view.physicalSize = const Size(1000, 1400);
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Back'));
      // Supprimer, après confirmation.
      await tap(find.byKey(Key('menu-carte-${carte.id}')));
      await tap(find.byKey(const Key('supprimer-carte')));
      await tap(find.byKey(const Key('confirmer-suppression-carte')));
      expect(base.cartes[c.id], isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      x.campagnes.dispose();
    });
  });
}
