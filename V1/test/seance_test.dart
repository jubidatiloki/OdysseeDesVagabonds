import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:odyssee_vagabonds/data/campagnes.dart';
import 'package:odyssee_vagabonds/widgets/animation_lancer.dart';
import 'package:odyssee_vagabonds/data/compte.dart';
import 'package:odyssee_vagabonds/data/echange_campagne.dart';
import 'package:odyssee_vagabonds/data/personnage_repository.dart';
import 'package:odyssee_vagabonds/data/referentiel.dart';
import 'package:odyssee_vagabonds/data/seance.dart';
import 'package:odyssee_vagabonds/models/bonus_seance.dart';
import 'package:odyssee_vagabonds/models/butin.dart';
import 'package:odyssee_vagabonds/screens/campagnes/creation_campagne_screen.dart';
import 'package:odyssee_vagabonds/models/campagne.dart';
import 'package:odyssee_vagabonds/models/carte_campagne.dart';
import 'package:odyssee_vagabonds/models/classe.dart';
import 'package:odyssee_vagabonds/models/creature.dart';
import 'package:odyssee_vagabonds/models/carac.dart';
import 'package:odyssee_vagabonds/models/effet.dart';
import 'package:odyssee_vagabonds/models/equipement.dart';
import 'package:odyssee_vagabonds/models/objet.dart';
import 'package:odyssee_vagabonds/models/personnage.dart';
import 'package:odyssee_vagabonds/models/race.dart';
import 'package:odyssee_vagabonds/models/seance.dart';
import 'package:odyssee_vagabonds/models/voie.dart';
import 'package:odyssee_vagabonds/regles/des.dart';
import 'package:odyssee_vagabonds/regles/fiche_calculee.dart';
import 'package:odyssee_vagabonds/regles/objet_aleatoire.dart';
import 'package:odyssee_vagabonds/screens/campagnes/campagnes_screen.dart';
import 'package:odyssee_vagabonds/screens/campagnes/cartes_campagne.dart';
import 'package:odyssee_vagabonds/screens/campagnes/rejoindre_campagne_screen.dart';
import 'package:odyssee_vagabonds/screens/campagnes/seance_screen.dart';
import 'package:odyssee_vagabonds/screens/fiche_screen.dart';
import 'package:odyssee_vagabonds/state/campagnes_controller.dart';
import 'package:odyssee_vagabonds/state/compte_controller.dart';
import 'package:odyssee_vagabonds/state/personnages_controller.dart';
import 'package:odyssee_vagabonds/state/seance_controller.dart';
import 'package:odyssee_vagabonds/theme.dart';
import 'package:odyssee_vagabonds/widgets/cadre_classe.dart';
import 'package:odyssee_vagabonds/widgets/jauge_animee.dart';

/// Interface de jeu d'une séance (03/11/2026) : tours par initiative en
/// combat, créatures cachées, jets et leur visibilité, ressources selon les
/// paramètres, notes personnelles.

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
  voies: [
    Voie(
      id: 'brute',
      nom: 'Voie de la brute',
      competences: [
        Competence(
          rang: 1,
          nom: 'Moulinet',
          effet: 'Frappe tout autour.',
          endurance: [CoutEndurance(cout: 2)],
        ),
      ],
    ),
    // Catégorie « Réaction » (26/11/2026).
    Voie(
      id: 'garde',
      nom: 'Voie de la garde',
      competences: [
        Competence(
          rang: 1,
          nom: 'Parade éclair',
          type: 'actif, réaction',
          declencheur: DeclencheurReaction(contact: true, ecartMin: 5),
          condition: 'Une attaque au contact rate de 5.',
          jets: [
            JetCompetence(libelle: 'Parade éclair', des: '1d20', carac: 'DEX'),
          ],
        ),
      ],
    ),
    // Compétence qui donne un bonus aux alliés quand on la lance.
    Voie(
      id: 'chant',
      nom: 'Voie du chant',
      competences: [
        Competence(
          rang: 1,
          nom: 'Chant de guerre',
          type: 'actif',
          cible: CibleCompetence.alliesSansLanceur,
          duree: DureeCompetence(type: TypeDuree.finCombat),
          bonusDonnes: [
            BonusDonne(valeur: 2, portee: 'attaque', siReussite: false),
          ],
          jets: [
            JetCompetence(
                libelle: 'Chant de guerre', des: '1d20', carac: 'SOC'),
          ],
        ),
        // Alliés, le lanceur compris.
        Competence(
          rang: 2,
          nom: 'Hymne',
          type: 'actif',
          cible: CibleCompetence.allies,
          duree: DureeCompetence(type: TypeDuree.finCombat),
          bonusDonnes: [
            BonusDonne(valeur: 1, portee: 'tous', siReussite: false),
          ],
          jets: [JetCompetence(libelle: 'Hymne', des: '1d20', carac: 'SOC')],
        ),
        // Immobilise une cible (1 au plus), jusqu'au prochain tour.
        Competence(
          rang: 4,
          nom: 'Paroles figées',
          type: 'actif',
          cible: CibleCompetence.selection,
          ciblesMax: '1',
          duree: DureeCompetence(type: TypeDuree.tours, valeur: '1'),
          bonusDonnes: [
            BonusDonne(
              valeur: 0,
              portee: 'etat',
              etat: 'Immobilisation',
              siReussite: false,
            ),
          ],
          jets: [JetCompetence(libelle: 'Paroles figées', des: '1d20')],
        ),
        // Une cible, une option (comme la bénédiction d'une arme).
        Competence(
          rang: 3,
          nom: 'Bénir',
          type: 'actif',
          cible: CibleCompetence.unique,
          duree: DureeCompetence(type: TypeDuree.jours, valeur: '1'),
          bonusDonnes: [
            BonusDonne(valeur: 1, portee: 'attaque', option: 'Arme'),
            BonusDonne(valeur: 1, portee: 'degats', option: 'Arme'),
          ],
          jets: [JetCompetence(libelle: 'Bénir', des: '1d20', carac: 'INT')],
        ),
      ],
    ),
    // Un sort : groupe Sorts du panneau de dés.
    Voie(
      id: 'magie',
      nom: 'Voie de la magie',
      competences: [
        Competence(
          rang: 1,
          nom: 'Étincelle',
          type: 'sort',
          effet: 'Une petite flamme.',
        ),
        // Soin de deux cibles au plus (19/11/2026).
        Competence(
          rang: 2,
          nom: 'Soin des braves',
          type: 'sort',
          cible: CibleCompetence.selection,
          ciblesMax: '2',
          soin: '2d6 PV',
        ),
      ],
    ),
    // Compagnon qui se bat : affiché sous son propriétaire en séance.
    Voie(
      id: 'meute',
      nom: 'Voie de la meute',
      competences: [
        Competence(
          rang: 1,
          nom: 'Compagnon loup',
          type: 'soutien',
          effet: 'Un loup l\'accompagne.',
          invocations: ['loup'],
        ),
      ],
    ),
  ],
);
const _loup = Creature(
  id: 'loup',
  nom: 'Loup',
  famille: 'Bêtes',
  archetype: 'Meute',
  taille: TailleCreature.standard,
  description: 'Un grand loup gris.',
  initiative: 14,
  pv: 12,
  ca: 13,
  attaques: [
    AttaqueCreature(nom: 'Morsure', toucher: '1d20 +2', degats: '1d6 +1'),
  ],
);

/// Gnome : avantage permanent aux jets de CHAN, +2 en FOR « en montagne »
/// (à cocher).
const _gnome = Race(
  id: 'gnome',
  nom: 'Gnome',
  deVie: 6,
  deMana: 6,
  passif: Passif(
    nom: 'Chanceux',
    description: 'Avantage aux jets de CHAN.',
    effets: [
      Effet(type: 'avantage', carac: Carac.chan),
      Effet(
        type: 'bonus',
        carac: Carac.force,
        valeur: '2',
        condition: 'en montagne',
      ),
    ],
  ),
);

Personnage _pip() =>
    Personnage(id: 'brom', nom: 'Pip', raceId: 'gnome', classeId: 'guerrier');

const _referentiel = Referentiel(
  races: [_nain, _gnome],
  classes: [_guerrier],
  creatures: [_loup],
  equipements: [
    Equipement(
      id: 'epee',
      nom: 'Épée',
      categorie: CategorieEquipement.arme,
      sousCategorie: 'CaC, une main',
      proprietes: {'Dégâts': '1d8 phy'},
    ),
  ],
);

Personnage _brom() =>
    Personnage(id: 'brom', nom: 'Brom', raceId: 'nain', classeId: 'guerrier');

MembreCampagne _membre(String uid, String perso, {int initiative = 10}) =>
    MembreCampagne(
      uid: uid,
      nom: uid,
      personnageId: perso,
      personnageNom: perso,
      personnageResume: 'Nain · Guerrier · niveau 1',
      statut: StatutMembre.accepte,
      date: DateTime(2026, 11, 3),
      initiative: initiative,
    );

CreatureSeance _creature(String id, int init) =>
    CreatureSeance(id: id, nom: id, initiative: init);

/// Campagne avec un MJ et deux joueurs acceptés, séance démarrée.
Future<({BaseCampagnesMemoire base, Campagne campagne})> _partie({
  ParametresCampagne parametres = const ParametresCampagne(),
}) async {
  final base = BaseCampagnesMemoire(Random(2));
  final mj = ServiceCampagnesMemoire(base, 'mj');
  final c = await mj.creer(
    nom: 'Valfroid',
    mjNom: 'Ben',
    prive: const PriveCampagne(script: 'Acte I'),
    parametres: parametres,
  );
  for (final (uid, perso) in [('j1', 'brom'), ('j2', 'aria')]) {
    await ServiceCampagnesMemoire(base, uid)
        .demander(base.campagnes[c.id]!, _membre(uid, perso));
    await mj.accepter(base.campagnes[c.id]!, uid);
  }
  await mj.demarrerSeance(base.campagnes[c.id]!);
  return (base: base, campagne: base.campagnes[c.id]!);
}

void main() {
  setUp(SeanceController.oublierMessagesLus);

  group('logs', () {
    JetSeance jet(String detail) => JetSeance(
          auteur: 'a',
          auteurNom: 'A',
          libelle: 'Jet',
          detail: detail,
          total: 0,
          date: DateTime(2026),
          seance: 1,
          lecteurs: const [],
          genre: GenreJet.sort,
        );

    test('dés et bonus ou malus séparés', () {
      expect(jet('3 + 5 +2').decomposition, (des: '3 + 5', modificateur: '+2'));
      expect(jet('7 −1').decomposition, (des: '7', modificateur: '−1'));
      expect(jet('3 + 5').decomposition, (des: '3 + 5', modificateur: ''));
    });

    test('la nature du jet est enregistrée ; ancien jet : jet de dés', () {
      expect(
        JetSeance.depuisJson('1', jet('1').versJson()).genre,
        GenreJet.sort,
      );
      expect(JetSeance.depuisJson('1', const {}).genre, GenreJet.libre);
    });

    test('la famille d\'une créature au nom caché reste cachée', () {
      const p = ParametresCampagne();
      const loup = CreatureSeance(id: 'l', nom: 'Loup', famille: 'Bêtes');
      const cachee = CreatureSeance(
        id: 'l',
        nom: 'Loup',
        famille: 'Bêtes',
        nomCache: true,
      );
      expect(loup.versPublic(p)['famille'], 'Bêtes');
      expect(loup.pourJoueur(p).famille, 'Bêtes');
      expect(cachee.versPublic(p).containsKey('famille'), isFalse);
      expect(cachee.pourJoueur(p).famille, '');
      // Le MJ la garde.
      expect(
        CreatureSeance.depuisDocuments(
          'l',
          cachee.versPublic(p),
          cachee.versMj(),
        ).famille,
        'Bêtes',
      );
    });
  });

  group('combat et infos', () {
    test('le lieu et les montées survivent aux tours et aux modes', () {
      const e = EtatJeu(lieu: 'Taverne', montees: {'j1': 2});
      final combat = e.commencerCombat(['j1', 'l']);
      expect(combat.enCombat, isTrue);
      expect(combat.suivant().lieu, 'Taverne');
      expect(combat.suivant().precedent().montees, {'j1': 2});
      expect(combat.avecOrdre(['l']).lieu, 'Taverne');
      final fin = combat.enExploration();
      expect(fin.enCombat, isFalse);
      expect(fin.lieu, 'Taverne');
      final lu = EtatJeu.depuisJson(e.versJson());
      expect(lu.lieu, 'Taverne');
      expect(lu.peutMonter('j1', 1), isTrue);
      expect(lu.peutMonter('j1', 2), isFalse);
      expect(lu.peutMonter('j2', 1), isFalse);
    });

    test('jets : 1 naturel = échec, 20 naturel = réussite, bonus ou pas', () {
      ResultatLancer jet(int naturel, int bonus) => ResultatLancer(
            libelle: 'Test',
            formule: '1d20',
            des: [naturel],
            garde: naturel,
            bonus: bonus,
            d20: true,
            date: DateTime(2026, 11, 19),
          );
      expect(reussiteJet(jet(1, 30), 10), isFalse);
      expect(reussiteJet(jet(1, 30), null), isFalse);
      expect(reussiteJet(jet(20, -30), 25), isTrue);
      expect(reussiteJet(jet(12, 0), 12), isTrue);
      expect(reussiteJet(jet(11, 0), 12), isFalse);
      expect(reussiteJet(null, null), isTrue);
    });

    test('attaque contre la CA : total ≥ CA, 20 et 1 naturels', () {
      expect(attaqueTouche(naturel: 10, total: 14, ca: 14), isTrue);
      expect(attaqueTouche(naturel: 10, total: 13, ca: 14), isFalse);
      expect(attaqueTouche(naturel: 20, total: 20, ca: 30), isTrue);
      expect(attaqueTouche(naturel: 1, total: 25, ca: 14), isFalse);
    });

    test('objet aléatoire : arme ou protection avec un bonus de +1 à +3', () {
      const catalogue = [
        Equipement(
          id: 'epee',
          nom: 'Épée',
          categorie: CategorieEquipement.arme,
          sousCategorie: 'CaC, une main',
          proprietes: {'Dégâts': '1d8 phy'},
        ),
        Equipement(
          id: 'cuir',
          nom: 'Cuir',
          categorie: CategorieEquipement.armure,
          proprietes: {'CA': '+2'},
        ),
        Equipement(
          id: 'potion',
          nom: 'Potion',
          categorie: CategorieEquipement.consommable,
        ),
      ];
      final r = Random(3);
      final vus = <String>{};
      for (var i = 0; i < 200; i++) {
        final o = tirerObjetAleatoire(catalogue, r)!;
        expect(o.nom, isNot('Potion'));
        expect(o.personnalise, isTrue);
        if (o.categorie.protection) {
          expect(o.bonusCA, inInclusiveRange(3, 5));
          vus.add('ca');
        } else if (o.element.isNotEmpty) {
          expect(['feu', 'glace', 'foudre'], contains(o.element));
          vus.add('element');
        } else if (o.affliction.isNotEmpty) {
          vus.add('affliction');
        } else {
          final e = o.effets.single;
          expect(int.parse(e.valeur), inInclusiveRange(1, 3));
          vus.add(e.type);
        }
      }
      expect(vus, {'ca', 'element', 'affliction', 'toucher', 'degats'});
      expect(tirerObjetAleatoire(const [], r), isNull);
    });

    test('objet aléatoire : la puissance donne le palier', () {
      const catalogue = [
        Equipement(
          id: 'epee',
          nom: 'Épée',
          categorie: CategorieEquipement.arme,
          proprietes: {'dégâts': '1d8'},
        ),
        Equipement(
          id: 'cotte',
          nom: 'Cotte',
          categorie: CategorieEquipement.armure,
          proprietes: {'CA': '+2'},
        ),
      ];
      final r = Random(5);
      final vus = {for (final p in PuissanceObjet.values) p: <String>{}};
      for (final p in PuissanceObjet.values.skip(1)) {
        for (var i = 0; i < 200; i++) {
          final o = tirerObjetAleatoire(catalogue, r, puissance: p)!;
          if (o.categorie.protection) {
            expect(o.bonusCA, 2 + p.palier);
          } else if (o.element.isNotEmpty) {
            vus[p]!.add('element');
          } else if (o.affliction.isNotEmpty) {
            vus[p]!.add('affliction');
          } else {
            expect(o.effets.single.valeur, '${p.palier}');
            vus[p]!.add('bonus');
          }
        }
      }
      expect(vus[PuissanceObjet.faible], {'bonus'});
      expect(vus[PuissanceObjet.moyen], {'bonus', 'element'});
      expect(vus[PuissanceObjet.fort], {'bonus', 'affliction'});
    });

    test('séance suivante : le lieu reste, le combat et les montées non',
        () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      await mj.seance.changerInfos(
        p.campagne,
        lieu: 'Taverne du Sanglier',
        montees: {'j1': 2},
      );
      await mj.seance.demarrerCombat(p.campagne, ['j1']);
      await mj.terminerSeance(p.base.campagnes[p.campagne.id]!);
      await mj.demarrerSeance(p.base.campagnes[p.campagne.id]!);
      final e = await mj.seance.ecouterEtat(p.campagne).first;
      expect(e.lieu, 'Taverne du Sanglier');
      expect(e.enCombat, isFalse);
      expect(e.montees, isEmpty);
    });

    test('date d\'une séance : posée au démarrage, modifiable par le MJ',
        () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      final j1 = ServiceCampagnesMemoire(p.base, 'j1');
      await mj.demarrerSeance(p.campagne);
      final numero = p.base.campagnes[p.campagne.id]!.seance!.numero;
      expect((await j1.lireDatesRecaps(p.campagne.id)).keys, contains(numero));
      await mj.ecrireDateRecap(p.campagne.id, numero, DateTime(2026, 3, 14));
      expect(
        (await j1.lireDatesRecaps(p.campagne.id))[numero],
        DateTime(2026, 3, 14),
      );
      await expectLater(
        j1.ecrireDateRecap(p.campagne.id, numero, DateTime(2026)),
        throwsA(isA<ErreurCampagne>()),
      );
    });

    test('la raison d\'une attaque non comparée est gardée', () {
      final j = JetSeance(
        auteur: 'j1',
        auteurNom: 'Brom',
        libelle: 'Toucher CaC',
        detail: '12 +3',
        total: 15,
        date: DateTime(2026),
        seance: 1,
        lecteurs: const ['j1'],
        sansComparaison: 'CA de la cible inconnue',
      );
      expect(j.resultatCible, 'CA de la cible inconnue');
      expect(
        JetSeance.depuisJson('x', j.versJson()).resultatCible,
        'CA de la cible inconnue',
      );
    });

    test('les joueurs lisent les récaps, seul le MJ les écrit', () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      final j1 = ServiceCampagnesMemoire(p.base, 'j1');
      await mj.ecrireRecap(p.campagne.id, 1, 'Le pont est tombé.');
      expect(await j1.lireRecaps(p.campagne.id), {1: 'Le pont est tombé.'});
      await expectLater(
        j1.ecrireRecap(p.campagne.id, 1, 'Non'),
        throwsA(isA<ErreurCampagne>()),
      );
    });
  });

  group('butin, envois et noms de séance', () {
    test('on ne prend pas plus que ce qu\'il reste', () {
      final epee = Objet(nom: 'Épée');
      final b = ButinSeance(nom: 'Coffre', or: 5, cuivre: 2, objets: [epee]);
      final pris = b.prendre(demande: Bourse(or: 9), objetId: epee.id);
      expect(pris.argent.or, 5);
      expect(pris.objet?.nom, 'Épée');
      expect(pris.reste.or, 0);
      expect(pris.reste.cuivre, 2);
      expect(pris.reste.objets, isEmpty);
      final relu = ButinSeance.depuisJson('x', b.versJson());
      expect(relu.resume, '1 objet · 5 or, 2 cuivre');
      expect(relu.objets.single.id, epee.id);
    });

    test('le MJ écrit le butin ; le deuxième joueur n\'a plus rien', () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
      final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
      final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
      await expectLater(
        j1.ecrireButin(p.campagne, const ButinSeance(nom: 'Non')),
        throwsA(isA<ErreurCampagne>()),
      );
      await mj.ecrireButin(p.campagne, const ButinSeance(nom: 'Bourse', or: 3));
      final id = (await j1.ecouterButins(p.campagne).first).single.id;
      final a = await j1.prendreButin(p.campagne, id, argent: Bourse(or: 3));
      final b = await j2.prendreButin(p.campagne, id, argent: Bourse(or: 3));
      expect(a.argent.or, 3);
      expect(b.argent.vide, isTrue);
    });

    test('un envoi n\'est lu et pris que par son destinataire', () async {
      final p = await _partie();
      final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
      final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
      await j1.envoyerObjet(
        p.campagne,
        EnvoiObjet(
          destinataire: 'j2',
          auteur: 'j1',
          auteurNom: 'Brom',
          objet: Objet(nom: 'Corde'),
          discret: true,
        ),
      );
      expect(await j1.ecouterEnvois(p.campagne).first, isEmpty);
      final e = (await j2.ecouterEnvois(p.campagne).first).single;
      final relu = EnvoiObjet.depuisJson(e.id, e.versJson());
      expect(relu.objet.nom, 'Corde');
      expect(relu.discret, isTrue);
      expect(await j2.prendreEnvoi(p.campagne, e.id), isTrue);
      expect(await j2.prendreEnvoi(p.campagne, e.id), isFalse);
    });

    test('nom de séance : gardé après le numéro, donné par le MJ', () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      await mj.nommerSeance(p.campagne, 3, ' La tour noire ');
      final c = p.base.campagnes[p.campagne.id]!;
      expect(c.titreSeance(3), 'Séance 3 - La tour noire');
      expect(c.titreSeance(2), 'Séance 2');
      expect(
        Campagne.depuisJson(c.id, c.versJson()).titreSeance(3),
        'Séance 3 - La tour noire',
      );
      await expectLater(
        ServiceCampagnesMemoire(p.base, 'j1').nommerSeance(c, 3, 'Non'),
        throwsA(isA<ErreurCampagne>()),
      );
    });

    test('toucher raté : la CA de la cible n\'est pas affichée', () {
      JetSeance jet({required bool touche}) => JetSeance(
            auteur: 'j1',
            auteurNom: 'Brom',
            libelle: 'Toucher CaC',
            detail: '9 +3',
            total: 12,
            date: DateTime(2026),
            seance: 1,
            lecteurs: const ['j1'],
            caCible: 14,
            touche: touche,
          );
      expect(jet(touche: false).resultatCible, 'Raté');
      expect(jet(touche: true).resultatCible, 'Touché');
    });

    test(
        'écritures espacées : joueur 2 s en combat, 15 s en exploration, '
        'MJ 3 s', () {
      expect(SeanceController.delaiEcritureCombat.inSeconds, 2);
      expect(SeanceController.delaiEcritureExploration.inSeconds, 15);
      expect(SeanceController.delaiEcritureMj.inSeconds, 3);
    });

    test('jets suivis : seulement les plus récents', () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
      for (var i = 0; i < kJetsSuivis + 5; i++) {
        await mj.lancer(
          p.campagne,
          JetSeance(
            auteur: 'mj',
            auteurNom: 'MJ',
            libelle: 'Jet $i',
            detail: '',
            total: i,
            date: DateTime(2026, 11, 8, 20, i),
            seance: 1,
            lecteurs: const ['mj'],
          ),
        );
      }
      final jets = await mj.ecouterJets(p.campagne, 1).first;
      expect(jets, hasLength(kJetsSuivis));
      expect(jets.last.libelle, 'Jet ${kJetsSuivis + 4}');
    });
  });

  group('tours', () {
    test('initiative décroissante ; à égalité, les PJ d\'abord', () {
      expect(
        ordreCombat(
          [_membre('j1', 'Brom', initiative: 12), _membre('j2', 'Aria')],
          [_creature('loup', 12), _creature('rat', 3)],
        ),
        ['j1', 'loup', 'j2', 'rat'],
      );
    });

    test('suivant, précédent, manches', () {
      var e = const EtatJeu(mode: ModeJeu.combat, ordre: ['a', 'b']);
      expect(e.actif, 'a');
      expect(e.precedent().index, 0); // rien avant le premier tour
      e = e.suivant().suivant();
      expect((e.actif, e.manche), ('a', 2));
      e = e.precedent();
      expect((e.actif, e.manche), ('b', 1));
      expect(const EtatJeu(ordre: ['a']).actif, isNull); // pas en exploration
    });

    test('embuscade : embusqués en tête de la manche 1 seulement', () {
      var e =
          const EtatJeu().commencerCombat(['a', 'b', 'c'], embusques: ['c']);
      expect(e.ordreTour, ['c', 'a', 'b']);
      expect(e.embuscadeEnCours, isTrue);
      expect(e.actif, 'c');
      e = e.suivant();
      expect(e.actif, 'a');
      // Créature ajoutée pendant la manche 1 : l'embusqué reste en tête.
      final ajout = e.avecOrdre(['z', 'a', 'b', 'c']);
      expect(ajout.ordreTour, ['c', 'z', 'a', 'b']);
      expect(ajout.actif, 'a');
      e = e.suivant().suivant();
      // Manche 2 : ordre normal (initiative).
      expect((e.manche, e.actif, e.embuscadeEnCours), (2, 'a', false));
      expect(e.ordreTour, ['a', 'b', 'c']);
      expect((e.precedent().manche, e.precedent().actif), (1, 'b'));
      // Sauvegarde ; repasser en exploration l'oublie.
      final relu = EtatJeu.depuisJson(const EtatJeu()
          .commencerCombat(['a', 'c'], embusques: ['c']).versJson());
      expect(relu.ordreTour, ['c', 'a']);
      expect(relu.enExploration().embusques, isEmpty);
    });

    test('ordre recalculé : le tour reste à celui qui joue', () {
      const e = EtatJeu(mode: ModeJeu.combat, ordre: ['a', 'b', 'c'], index: 1);
      expect(e.avecOrdre(['z', 'a', 'b', 'c']).actif, 'b');
      expect(e.avecOrdre(['a', 'c']).actif, 'c'); // b retiré : au suivant
    });

    test('un PJ ne passe que son tour, le MJ tous ; retour MJ seul', () async {
      final p = await _partie();
      final c = p.campagne;
      final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
      final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
      final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
      await expectLater(
          j1.demarrerCombat(c, const []), throwsA(isA<ErreurCampagne>()));
      await mj.demarrerCombat(c, ['j1', 'j2']);
      await expectLater(j2.passerTour(c), throwsA(isA<ErreurCampagne>()));
      await j1.passerTour(c);
      expect(p.base.parties[c.id]!.etat.actif, 'j2');
      await expectLater(j2.tourPrecedent(c), throwsA(isA<ErreurCampagne>()));
      await mj.tourPrecedent(c);
      expect(p.base.parties[c.id]!.etat.actif, 'j1');
      await mj.passerEnExploration(c);
      expect(p.base.parties[c.id]!.etat.enCombat, isFalse);
    });
  });

  group('créatures', () {
    test('état approximatif selon les PV ; noms numérotés', () {
      expect(EtatCreature.depuisPv(12, 12), EtatCreature.indemne);
      expect(EtatCreature.depuisPv(4, 12), EtatCreature.blessee);
      expect(EtatCreature.depuisPv(3, 12), EtatCreature.gravement);
      expect(EtatCreature.depuisPv(0, 12), EtatCreature.vaincue);
      expect(nomNumerote('Loup', ['Rat']), 'Loup');
      expect(nomNumerote('Loup', ['Loup', 'Loup 2']), 'Loup 3');
    });

    test('un PJ ne reçoit ni carte cachée, ni vrai nom, ni PV', () async {
      final p = await _partie();
      final c = p.campagne;
      final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
      final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
      await mj.ajouterCreature(
          c, const CreatureSeance(id: 'a', nom: 'Ombre', cachee: true));
      await mj.ajouterCreature(
        c,
        const CreatureSeance(
            id: 'b', nom: 'Liche', nomCache: true, pv: 40, pvMax: 40),
      );
      expect(await mj.ecouterCreatures(c).first, hasLength(2));
      final vues = await j1.ecouterCreatures(c).first;
      expect(vues.single.nom, CreatureSeance.nomInconnu);
      expect(vues.single.pv, isNull);
      expect(vues.single.creatureId, isEmpty);
      // Partie publique en ligne : ni vrai nom, ni PV.
      const liche = CreatureSeance(
          id: 'b', nom: 'Liche', nomCache: true, pv: 40, pvMax: 40);
      expect(liche.versPublic(const ParametresCampagne())['nom'],
          CreatureSeance.nomInconnu);
      expect(liche.versPublic(const ParametresCampagne()).containsKey('pv'),
          isFalse);
      await expectLater(
          j1.retirerCreature(c, 'a'), throwsA(isA<ErreurCampagne>()));
    });
  });

  test('jets : chacun ne lit que ceux dont il est lecteur', () async {
    final p = await _partie();
    final c = p.campagne;
    final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
    final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
    final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
    JetSeance jet(String auteur, VisibiliteJet v, {String? cible}) => JetSeance(
          auteur: auteur,
          auteurNom: auteur,
          libelle: '1d20',
          detail: '12',
          total: 12,
          date: DateTime(2026, 11, 3),
          seance: 1,
          visibilite: v,
          lecteurs: lecteursDuJet(c, v, auteur: auteur, cible: cible),
        );
    Future<List<int>> vus() async => [
          for (final s in <ServiceSeance>[mj, j1, j2])
            (await s.ecouterJets(c, 1).first).length,
        ];

    await j1.lancer(c, jet('j1', VisibiliteJet.tous));
    expect(await vus(), [1, 1, 1]);
    // PJ : caché aux autres joueurs.
    await j1.lancer(c, jet('j1', VisibiliteJet.mjEtAuteur));
    expect(await vus(), [2, 2, 1]);
    // PJ : caché pour lui aussi, le MJ seul le voit.
    await j1.lancer(c, jet('j1', VisibiliteJet.mjSeul));
    expect(await vus(), [3, 2, 1]);
    // MJ : visible d'un seul PJ.
    await mj.lancer(c, jet('mj', VisibiliteJet.unJoueur, cible: 'j2'));
    expect(await vus(), [4, 2, 2]);
  });

  group('ressources', () {
    const r = RessourcesPj(pv: 9, pvMax: 13, pe: 3, peMax: 6);

    Future<void> publier(BaseCampagnesMemoire b, Campagne c) =>
        ServiceCampagnesMemoire(b, 'j1').seance.publierPersonnage(
              c,
              ressources: r,
              resume: 'x',
              initiative: 11,
              ca: 15,
            );

    test('publication partielle : les PV seuls ne touchent pas le membre',
        () async {
      final p = await _partie();
      await publier(p.base, p.campagne);
      await ServiceCampagnesMemoire(p.base, 'j1').seance.publierPersonnage(
            p.campagne,
            ressources: const RessourcesPj(pv: 2, pvMax: 13),
          );
      expect(p.base.parties[p.campagne.id]!.ressources['j1']!.pv, 2);
      final m = p.base.membres[p.campagne.id]!['j1']!;
      expect((m.personnageResume, m.initiative, m.ca), ('x', 11, 15));
    });

    test('fiches non partagées entre joueurs : PV, PM, PE cachés', () async {
      final p = await _partie();
      await publier(p.base, p.campagne);
      Future<Map<String, RessourcesPj>> vues(String uid) =>
          ServiceCampagnesMemoire(p.base, uid)
              .seance
              .ecouterRessources(p.campagne)
              .first;
      expect((await vues('mj'))['j1'], r);
      expect((await vues('j1'))['j1'], r);
      expect(await vues('j2'), isEmpty);
      expect(p.base.membres[p.campagne.id]!['j1']!.initiative, 11);
      expect(p.base.membres[p.campagne.id]!['j1']!.ca, 15);
      expect(
        MembreCampagne.depuisJson(
          p.base.membres[p.campagne.id]!['j1']!.versJson(),
        ).ca,
        15,
      );
    });

    test('fiches partagées entre joueurs : visibles ; MJ selon le paramètre',
        () async {
      final p = await _partie(
        parametres: const ParametresCampagne(
          fichesVisiblesMj: false,
          pjVoientRessources: true,
        ),
      );
      await publier(p.base, p.campagne);
      Future<Map<String, RessourcesPj>> vues(String uid) =>
          ServiceCampagnesMemoire(p.base, uid)
              .seance
              .ecouterRessources(p.campagne)
              .first;
      expect((await vues('j2'))['j1'], r);
      expect(await vues('mj'), isEmpty);
    });
  });

  test('notes de séance : propres au joueur et à la séance', () async {
    final p = await _partie();
    final c = p.campagne;
    final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
    final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
    await j1.ecrireNote(c, 1, 'Se méfier du maire');
    expect(await j1.lireNote(c, 1), 'Se méfier du maire');
    expect(await j1.lireNote(c, 2), isEmpty);
    expect(await j2.lireNote(c, 1), isEmpty);
  });

  test(
      'notes personnelles (5/12/2026) : une par campagne, anciennes notes '
      'par séance reprises', () async {
    final p = await _partie();
    final mj = ServiceCampagnesMemoire(p.base, 'mj');
    await mj.terminerSeance(p.campagne);
    await mj.demarrerSeance(p.base.campagnes[p.campagne.id]!);
    final c = p.base.campagnes[p.campagne.id]!;
    final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
    final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
    await j1.ecrireNote(c, 1, 'Le maire ment');
    await j1.ecrireNote(c, 2, ' Clé du puits ');
    // Jamais enregistrées : les anciennes sont reprises, séance par séance.
    expect(await j1.lireNotesPersonnelles(c), isNull);
    expect(await notesPersonnelles(j1, c),
        'Séance 1\nLe maire ment\n\nSéance 2\nClé du puits');
    expect(await notesPersonnelles(j2, c), isEmpty);
    // Enregistrées : elles seules comptent.
    await j1.ecrireNotesPersonnelles(c, 'Tout en un');
    expect(await notesPersonnelles(j1, c), 'Tout en un');
    expect(await notesPersonnelles(j2, c), isEmpty);
  });

  test('contrôleur : ressources et résumé publiés par le joueur', () async {
    final p = await _partie();
    final personnages = PersonnagesController(
      EnMemoirePersonnageRepository([_brom()]),
    );
    await personnages.charger();
    final compte = CompteController(
      service: _Compte(const Utilisateur(uid: 'j1')),
      personnages: personnages,
      local: personnages.repository,
      depotEnLigne: (_) => EnMemoireDepotEnLigne([_brom()]),
    );
    await compte.demarrer();
    final campagnes = CampagnesController(
      compte: compte,
      service: (u) => ServiceCampagnesMemoire(p.base, u.uid),
    );
    await pumpEventQueue();
    final s = SeanceController(
      campagnes: campagnes,
      personnages: personnages,
      referentiel: _referentiel,
      campagneId: p.campagne.id,
    );
    await pumpEventQueue();
    final r = p.base.parties[p.campagne.id]!.ressources['j1'];
    expect(r?.peMax, 6);
    expect(r?.pmMax, 0);
    expect(p.base.membres[p.campagne.id]!['j1']!.personnageResume,
        'Nain · Guerrier · niveau 1');
    // Sort d'une classe sans mana : payé en PE sur la fiche du joueur.
    await s.depenserSort(s.maFiche!, 'Cri sauvage', 3);
    expect(s.maFiche!.peActuels, 3);
    // Cibles : pas soi-même ; une carte cachée ne figure pas dans le jet.
    expect(s.cibles.map((c) => c.id), ['j2']);
    expect(s.nomCible('j2', VisibiliteJet.tous), 'aria');
    // Une créature arrive : cible par défaut d'un PJ.
    await ServiceCampagnesMemoire(p.base, 'mj')
        .seance
        .ajouterCreature(p.campagne, _creature('rat', 3));
    await pumpEventQueue();
    expect(s.cibles.first.id, 'rat');
    // Esquive et réaction : la même limite par manche (26/11/2026).
    await ServiceCampagnesMemoire(p.base, 'mj')
        .seance
        .demarrerCombat(p.campagne, ['j2', 'j1']);
    await pumpEventQueue();
    expect((s.reactionUtilisee, s.esquiveUtilisee), (false, false));
    expect(
      await s.lancer(
        libelle: "Jet d'esquive · Souffle",
        detail: '12',
        total: 12,
        visibilite: VisibiliteJet.tous,
      ),
      isNull,
    );
    await pumpEventQueue();
    expect((s.reactionUtilisee, s.esquiveUtilisee), (true, true));
    s.dispose();
    campagnes.dispose();
    compte.dispose();
    personnages.dispose();
  });

  /// Contrôleur de séance du compte [uid] (4/12/2026).
  Future<({SeanceController s, void Function() fermer})> controleur(
    BaseCampagnesMemoire base,
    Campagne c,
    String uid,
  ) async {
    final personnages = PersonnagesController(
      EnMemoirePersonnageRepository(const []),
    );
    await personnages.charger();
    final compte = CompteController(
      service: _Compte(Utilisateur(uid: uid)),
      personnages: personnages,
      local: personnages.repository,
      depotEnLigne: (_) => EnMemoireDepotEnLigne(const []),
    );
    await compte.demarrer();
    final campagnes = CampagnesController(
      compte: compte,
      service: (u) => ServiceCampagnesMemoire(base, u.uid),
    );
    await pumpEventQueue();
    final s = SeanceController(
      campagnes: campagnes,
      personnages: personnages,
      referentiel: _referentiel,
      campagneId: c.id,
    );
    await pumpEventQueue();
    return (
      s: s,
      fermer: () {
        s.dispose();
        campagnes.dispose();
        compte.dispose();
        personnages.dispose();
      },
    );
  }

  test('MJ : change la visibilité d\'un jet des logs (4/12/2026)', () async {
    final p = await _partie();
    final c = p.campagne;
    await ServiceCampagnesMemoire(p.base, 'j1').seance.lancer(
          c,
          JetSeance(
            auteur: 'j1',
            auteurNom: 'brom',
            libelle: 'Attaque',
            detail: '12',
            total: 12,
            date: DateTime(2026, 12, 4),
            seance: 1,
            lecteurs: const ['mj', 'j1', 'j2'],
          ),
        );
    final mj = await controleur(p.base, c, 'mj');
    final jet = mj.s.jets.single;
    Future<List<String>> vus(String uid) async => [
          for (final j in await ServiceCampagnesMemoire(p.base, uid)
              .seance
              .ecouterJets(c, 1)
              .first)
            j.id,
        ];
    expect(await vus('j2'), [jet.id]);
    // Caché aux autres joueurs : l'auteur et le MJ le voient encore.
    expect(
        await mj.s.changerVisibiliteJet(jet, VisibiliteJet.mjEtAuteur), isNull);
    await pumpEventQueue();
    expect(await vus('j2'), isEmpty);
    expect(await vus('j1'), [jet.id]);
    expect(mj.s.jets.single.visibilite, VisibiliteJet.mjEtAuteur);
    // Un seul joueur : j2 seulement.
    await mj.s.changerVisibiliteJet(mj.s.jets.single, VisibiliteJet.unJoueur,
        joueur: 'j2');
    await pumpEventQueue();
    expect(await vus('j2'), [jet.id]);
    expect(await vus('j1'), isEmpty);
    // Un joueur ne peut pas le faire.
    final j1 = await controleur(p.base, c, 'j1');
    expect(await j1.s.changerVisibiliteJet(jet, VisibiliteJet.tous), isNotNull);
    j1.fermer();
    mj.fermer();
  });

  test('messages lus : gardés quand on quitte puis rouvre la séance', () async {
    final p = await _partie();
    final c = p.campagne;
    await ServiceCampagnesMemoire(p.base, 'j1').seance.envoyerMessage(
          c,
          MessageSeance(
            de: 'j1',
            joueur: 'j1',
            mj: 'mj',
            texte: 'Bonjour',
            date: DateTime(2026, 12, 4),
            seance: 1,
          ),
        );
    var mj = await controleur(p.base, c, 'mj');
    expect(mj.s.nonLus, 1);
    mj.s.marquerMessagesLus('j1');
    expect(mj.s.nonLus, 0);
    mj.fermer();
    // Le MJ revient dans la séance : plus de pastille.
    mj = await controleur(p.base, c, 'mj');
    expect(mj.s.nonLus, 0);
    mj.fermer();
  });

  test(
      'contrôleur PJ (6/12/2026) : notes personnelles suivies en direct, '
      'anciennes reprises, brouillon enregistré à la fermeture', () async {
    final p = await _partie();
    final c = p.campagne;
    final service = ServiceCampagnesMemoire(p.base, 'j1').seance;
    await service.ecrireNote(c, 1, 'Ancienne note');
    final j1 = await controleur(p.base, c, 'j1');
    await pumpEventQueue();
    expect(j1.s.texteCharge, isTrue);
    expect(j1.s.texte, 'Séance 1\nAncienne note');
    await service.ecrireNotesPersonnelles(c, 'Écrites ailleurs');
    await pumpEventQueue();
    expect(j1.s.texte, 'Écrites ailleurs');
    // Tapé mais pas enregistré : enregistré quand la séance se ferme.
    j1.s.brouillonTexte = 'Pas encore enregistré';
    j1.fermer();
    await pumpEventQueue();
    expect(await service.lireNotesPersonnelles(c), 'Pas encore enregistré');
  });

  group('carte montrée à certains PJ (4/12/2026)', () {
    test('modèle : visible par, restreinte, JSON', () {
      final c = CarteCampagne(
        id: 'c',
        nom: 'Port',
        largeur: 40,
        hauteur: 30,
        octets: 10,
        ajouteeLe: DateTime(2026),
        visiblePour: const ['j1'],
      );
      expect((c.restreinte, c.visiblePar('j1'), c.visiblePar('j2')),
          (true, true, false));
      final relue = CarteCampagne.depuisJson('c', c.versJson());
      expect(relue.visiblePour, ['j1']);
      expect(c.copie(diffusee: true).restreinte, isFalse);
      expect(c.copie(diffusee: true).visiblePar('j2'), isTrue);
      expect(
          c.copie(visiblePour: const []).versJson().containsKey('visiblePour'),
          isFalse);
    });

    test('services et contrôleur : seuls les PJ choisis la voient', () async {
      final p = await _partie();
      final c = p.campagne;
      final mjService = ServiceCampagnesMemoire(p.base, 'mj');
      await mjService.ajouterCarte(c,
          nom: 'Crypte', image: _imageCarte, largeur: 40, hauteur: 30);
      final mj = await controleur(p.base, c, 'mj');
      final j1 = await controleur(p.base, c, 'j1');
      final j2 = await controleur(p.base, c, 'j2');
      addTearDown(() {
        mj.fermer();
        j1.fermer();
        j2.fermer();
      });
      final carte = mj.s.cartesDeLaListe.single;
      expect(await mj.s.montrerCarteA(carte, ['j1', 'j2']), isNull);
      await pumpEventQueue();
      expect(mj.s.visibiliteCarte(mj.s.cartesDeLaListe.single),
          'Visible uniquement par brom et aria');
      expect(await mj.s.montrerCarteA(carte, ['j1']), isNull);
      await pumpEventQueue();
      expect(j1.s.cartesDeLaListe.map((x) => x.nom), ['Crypte']);
      expect(j1.s.visibiliteCarte(j1.s.cartesDeLaListe.single),
          'Visible uniquement par brom');
      expect(j2.s.cartesDeLaListe, isEmpty);
      // Image et pions : lus par j1 seulement.
      final service2 = ServiceCampagnesMemoire(p.base, 'j2');
      final enLigne = p.base.cartes[c.id]!.values.single.carte;
      expect(
          await ServiceCampagnesMemoire(p.base, 'j1')
              .lireImageCarte(c, enLigne),
          _imageCarte);
      await expectLater(
          service2.lireImageCarte(c, enLigne), throwsA(isA<ErreurCampagne>()));
      // Diffusée à tous : plus de restriction.
      expect(await mj.s.diffuserCarte(enLigne, true), isNull);
      await pumpEventQueue();
      expect(p.base.cartes[c.id]!.values.single.carte.visiblePour, isEmpty);
      expect(j2.s.cartesDeLaListe, hasLength(1));
      expect(mj.s.visibiliteCarte(mj.s.cartesDeLaListe.single), isNull);
    });

    test('fusion des deux listes suivies : sans doublon, par date', () async {
      CarteCampagne carte(String id, int jour) => CarteCampagne(
            id: id,
            nom: id,
            largeur: 1,
            hauteur: 1,
            octets: 1,
            ajouteeLe: DateTime(2026, 1, jour),
          );
      final a = StreamController<List<CarteCampagne>>();
      final b = StreamController<List<CarteCampagne>>();
      final recu = <List<String>>[];
      final abonnement = fusionnerCartes(a.stream, b.stream)
          .listen((l) => recu.add([for (final c in l) c.id]));
      a.add([carte('y', 3), carte('x', 1)]);
      await pumpEventQueue();
      expect(recu, isEmpty);
      b.add([carte('x', 1), carte('z', 2)]);
      await pumpEventQueue();
      expect(recu.last, ['x', 'z', 'y']);
      b.add(const []);
      await pumpEventQueue();
      expect(recu.last, ['x', 'y']);
      await abonnement.cancel();
      await a.close();
      await b.close();
    });
  });

  group('cartes : brouillard, marqueurs, signaux, préparées (4/12/2026)', () {
    final port = CarteCampagne(
      id: 'p',
      nom: 'Port',
      largeur: 40,
      hauteur: 30,
      octets: 10,
      ajouteeLe: DateTime(2026),
      colonnes: 4,
    );

    test('cases de la grille, bords compris', () {
      final g = GrilleCarte(port);
      expect((g.colonnes, g.lignes), (5, 4));
      expect(g.caseDe(0.1, 0.1), 6);
      final r = g.rectDe(6);
      expect(r.gauche, 0);
      expect(r.droite, closeTo(0.25, 1e-9));
      expect(r.bas, closeTo(1 / 3, 1e-9));
      // Décalée d'une demi-case : le bord gauche devient une case à part.
      final d = GrilleCarte(port.copie(decalageX: 50));
      expect(d.caseDe(0.05, 0.1) % d.colonnes, 0);
      expect(d.caseDe(0.2, 0.1) % d.colonnes, 1);
    });

    test('brouillard enregistré ; effacé si le nombre de cases change', () {
      final c = port.copie(brouillard: {6, 2});
      final relue = CarteCampagne.depuisJson('p', c.versJson());
      expect(relue.brouillard, {2, 6});
      expect(port.versJson().containsKey('brouillard'), isFalse);
      expect(c.copie(epaisseur: 3).brouillard, {2, 6});
      expect(c.copie(colonnes: 8).brouillard, isEmpty);
    });

    test('marqueurs, signaux et pions préparés enregistrés', () {
      final m = MarqueurCarte.depuisJson(
          'm',
          const MarqueurCarte(id: '', type: TypeMarqueur.feu, taille: 3)
              .versJson());
      expect((m.type, m.taille), (TypeMarqueur.feu, 3));
      expect(m.copie(taille: 99).taille, MarqueurCarte.tailleMax);
      final sig = SignalCarte.depuisJson(
          'j1',
          SignalCarte(
                  id: 'j1', nom: 'Brom', x: 0.3, y: 0.4, date: DateTime(2026))
              .versJson());
      expect((sig.nom, sig.x, sig.y), ('Brom', 0.3, 0.4));
      const pion = PionCarte(id: 'x', nom: 'Loup', personnage: false);
      expect(pion.versJson().containsKey('preparee'), isFalse);
      expect(
        PionCarte.depuisJson(
                'x',
                const PionCarte(
                        id: 'x', nom: 'Loup', personnage: false, preparee: true)
                    .versJson())
            .deplace(0.1, 0.1)
            .preparee,
        isTrue,
      );
    });

    test('services : marqueurs et préparées au MJ, signaux pour tous',
        () async {
      final p = await _partie();
      final c = p.campagne;
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      final j1 = ServiceCampagnesMemoire(p.base, 'j1');
      await mj.ajouterCarte(c,
          nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
      var carte = (await mj.ecouterCartes(c).first).single;
      await mj.placerMarqueur(
          c, carte, const MarqueurCarte(id: '', type: TypeMarqueur.fumee));
      expect(p.base.marqueurs[c.id]![carte.id]!.length, 1);
      await expectLater(
        j1.placerMarqueur(
            c, carte, const MarqueurCarte(id: '', type: TypeMarqueur.feu)),
        throwsA(isA<ErreurCampagne>()),
      );
      // Carte pas encore diffusée : le PJ ne peut ni la voir ni y pointer.
      final signal = SignalCarte(
          id: 'j1', nom: 'Brom', x: 0.5, y: 0.5, date: DateTime(2026, 12, 4));
      await expectLater(
          j1.pointer(c, carte, signal), throwsA(isA<ErreurCampagne>()));
      await mj.modifierCarte(c, carte.copie(diffusee: true));
      carte = (await mj.ecouterCartes(c).first).single;
      await j1.pointer(c, carte, signal);
      expect((await mj.ecouterSignaux(c, carte).first).single.nom, 'Brom');
      expect((await j1.ecouterMarqueurs(c, carte).first).length, 1);
      // Préparées : le MJ seul.
      await expectLater(
        j1.preparerCreature(c, const CreatureSeance(id: '', nom: 'Loup')),
        throwsA(isA<ErreurCampagne>()),
      );
      final id = await mj.preparerCreature(c,
          CreatureSeance(id: '', nom: 'Loup', cachee: true, carte: carte.id));
      expect((await mj.ecouterPreparees(c).first).single.carte, carte.id);
      expect(await j1.ecouterPreparees(c).first, isEmpty);
      // Carte supprimée : ses marqueurs, signaux et préparées aussi.
      await mj.supprimerCarte(c, carte);
      expect(p.base.preparees[c.id], isNot(contains(id)));
      expect(p.base.marqueurs[c.id]?[carte.id], isNull);
    });

    test(
        'export puis import d\'une campagne : cartes, brouillard, '
        'marqueurs, préparées, notes ; sans les joueurs', () async {
      final p = await _partie();
      final c = p.campagne;
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      await mj.ecrireRecap(c.id, 1, 'La brume se lève.');
      await mj.ajouterCarte(c,
          nom: 'Crypte', image: _imageCarte, largeur: 40, hauteur: 30);
      var carte = (await mj.ecouterCartes(c).first).single;
      await mj.modifierCarte(
          c, carte.copie(diffusee: true, colonnes: 8, brouillard: {3, 4}));
      carte = (await mj.ecouterCartes(c).first).single;
      await mj.placerMarqueur(c, carte,
          const MarqueurCarte(id: '', type: TypeMarqueur.piege, taille: 3));
      final goule = await mj.preparerCreature(
          c,
          CreatureSeance(
              id: '', nom: 'Goule', pv: 12, cachee: true, carte: carte.id));
      await mj.placerPion(
          c,
          carte,
          PionCarte(id: goule, nom: 'Goule', personnage: false, preparee: true)
              .deplace(0.3, 0.6));
      // Pion d'un personnage : pas repris.
      await mj.placerPion(
          c, carte, const PionCarte(id: 'j1', nom: 'brom', personnage: true));
      final texte = await EchangeCampagne.exporter(mj, c);
      expect(EchangeCampagne.estCampagne(texte), isTrue);
      expect(EchangeCampagne.estCampagne('{"nom": "Brom"}'), isFalse);
      expect(EchangeCampagne.nomFichier(c, DateTime(2026, 12, 4)),
          'campagne_valfroid_20261204.json');
      // Un autre MJ l'importe : nouvelle campagne, sans joueurs.
      final autre = ServiceCampagnesMemoire(p.base, 'mj2');
      final n = await EchangeCampagne.importer(autre, texte, mjNom: 'Léa');
      expect(n.id, isNot(c.id));
      expect((n.nom, n.mj, n.joueurs.isEmpty), ('Valfroid', 'mj2', true));
      expect((await autre.lirePrive(n.id)).script, 'Acte I');
      expect((await autre.lireRecaps(n.id))[1], 'La brume se lève.');
      final copie = (await autre.ecouterCartes(n).first).single;
      expect(copie.id, isNot(carte.id));
      expect((copie.nom, copie.colonnes, copie.diffusee), ('Crypte', 8, false));
      expect(copie.brouillard, {3, 4});
      expect(await autre.lireImageCarte(n, copie), _imageCarte);
      expect((await autre.ecouterMarqueurs(n, copie).first).single.taille, 3);
      final prep = (await autre.ecouterPreparees(n).first).single;
      expect((prep.nom, prep.pv, prep.carte, prep.cachee),
          ('Goule', 12, copie.id, true));
      final pions = await autre.ecouterPions(n, copie).first;
      expect(pions.map((x) => x.id), [prep.id]);
      expect((pions.single.x, pions.single.y), (0.3, 0.6));
      // Pas une campagne : refusée.
      await expectLater(
        EchangeCampagne.importer(autre, '{}', mjNom: 'Léa'),
        throwsA(isA<ErreurCampagne>()),
      );
    });

    test(
        'séance du MJ : les préparées entrent dans la partie, cachées, '
        'hors du combat jusqu\'à leur révélation', () async {
      final p = await _partie();
      final c = p.campagne;
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      await mj.ajouterCarte(c,
          nom: 'Crypte', image: _imageCarte, largeur: 40, hauteur: 30);
      final carte = (await mj.ecouterCartes(c).first).single;
      final id = await mj.preparerCreature(
        c,
        CreatureSeance(
            id: '',
            nom: 'Goule',
            initiative: 30,
            cachee: true,
            carte: carte.id),
      );
      final x = await controleur(p.base, c, 'mj');
      await pumpEventQueue(times: 200);
      final goule = x.s.creatures.singleWhere((g) => g.id == id);
      expect(
          (goule.cachee, goule.carte, goule.preparee), (true, carte.id, true));
      expect(x.s.nomCarte(goule.carte), 'Crypte');
      expect(p.base.preparees[c.id], isEmpty);
      // Combat : elle n'y entre pas tant qu'elle est cachée.
      expect(ordreCombat(x.s.joueurs, x.s.creatures), isNot(contains(id)));
      await x.s.basculerMode();
      await pumpEventQueue();
      expect(x.s.etat.ordre, isNot(contains(id)));
      // Révélée : elle prend sa place (initiative 30 : en tête).
      await x.s.modifierCreature(goule.copie(cachee: false));
      await pumpEventQueue();
      expect(x.s.etat.ordre.first, id);
      x.fermer();
    });
  });

  test('contrôleur PJ : réaction proposée, équipement envoyé tout de suite',
      () async {
    final p = await _partie();
    final c = p.campagne;
    final brom = _brom()
      ..rangsVoies['garde'] = 1
      ..inventaire.add(Objet(nom: 'Bouclier'));
    final personnages =
        PersonnagesController(EnMemoirePersonnageRepository([brom]));
    await personnages.charger();
    final compte = CompteController(
      service: _Compte(const Utilisateur(uid: 'j1')),
      personnages: personnages,
      local: personnages.repository,
      depotEnLigne: (_) => EnMemoireDepotEnLigne([brom]),
    );
    await compte.demarrer();
    final campagnes = CampagnesController(
      compte: compte,
      service: (u) => ServiceCampagnesMemoire(p.base, u.uid),
    );
    await pumpEventQueue();
    final s = SeanceController(
      campagnes: campagnes,
      personnages: personnages,
      referentiel: _referentiel,
      campagneId: c.id,
    );
    await pumpEventQueue();
    final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
    await mj.ajouterCreature(c, _creature('bandit', 3));
    await mj.demarrerCombat(c, ['bandit', 'j1', 'j2']);
    await pumpEventQueue();
    JetSeance attaque(int total, {bool contact = true}) => JetSeance(
          auteur: 'mj',
          auteurNom: 'Bandit',
          libelle: 'Épée · toucher',
          detail: '$total',
          total: total,
          date: DateTime.now(),
          seance: 1,
          lecteurs: const ['mj', 'j1', 'j2'],
          genre: GenreJet.attaque,
          mode: ModeJeu.combat,
          attaquant: 'bandit',
          caCible: 15,
          touche: false,
          ciblesIds: const ['j1'],
          contact: contact,
        );
    // Ratée de 4 seulement, puis à distance : rien.
    await mj.lancer(c, attaque(11));
    await mj.lancer(c, attaque(5, contact: false));
    await pumpEventQueue();
    expect(s.reactionsProposees, isEmpty);
    // Ratée de 6 au contact : la Parade éclair est proposée.
    await mj.lancer(c, attaque(9));
    await pumpEventQueue();
    final r = s.reactionsProposees.single;
    expect(
        (r.competence, r.attaquant, r.ecart), ('Parade éclair', 'bandit', 6));
    expect(r.condition, 'Une attaque au contact rate de 5.');
    s.demanderReaction(r);
    expect(s.reactionsProposees, isEmpty);
    expect(s.reactionDemandee, r);
    // Jet d'une version plus ancienne (sans les ids des cibles) : relu
    // d'après le nom de la cible (1/12/2026).
    await mj.lancer(
      c,
      JetSeance(
        auteur: 'mj',
        auteurNom: 'bandit',
        libelle: 'Épée · toucher',
        detail: '8',
        total: 8,
        date: DateTime.now(),
        seance: 1,
        lecteurs: const ['mj', 'j1', 'j2'],
        genre: GenreJet.attaque,
        mode: ModeJeu.combat,
        cible: 'Brom',
        caCible: 15,
        touche: false,
      ),
    );
    await pumpEventQueue();
    final ancien = s.reactionsProposees.single;
    expect((ancien.attaquant, ancien.ecart), ('bandit', 7));
    s.reactionVue(ancien);
    // Pendant la séance, l'envoi est automatique, même en manuel.
    expect(compte.enSeance, isTrue);
    // Équipement changé : la fiche part en ligne même en envoi différé.
    await compte.regler(aChaqueModification: false);
    // Copie, comme l'onglet Inventaire (l'objet en mémoire reste intact).
    final f = Personnage.depuisJson(personnages.parId('brom')!.versJson());
    f.inventaire.single.equipe = true;
    await personnages.sauvegarder(f);
    await pumpEventQueue();
    expect(compte.nbEnAttente, 0);
    s.dispose();
    expect(compte.enSeance, isFalse);
    campagnes.dispose();
    compte.dispose();
    personnages.dispose();
  });

  test('contrôleur MJ : créature inconnue, critiques et embuscade notés',
      () async {
    final p = await _partie();
    final c = p.campagne;
    final mjSeance = ServiceCampagnesMemoire(p.base, 'mj').seance;
    await mjSeance.ajouterCreature(
        c,
        const CreatureSeance(
            id: 'o', nom: 'Ombre', cachee: true, nomCache: true));
    final personnages = PersonnagesController(EnMemoirePersonnageRepository());
    await personnages.charger();
    final compte = CompteController(
      service: _Compte(const Utilisateur(uid: 'mj')),
      personnages: personnages,
      local: personnages.repository,
      depotEnLigne: (_) => EnMemoireDepotEnLigne(),
    );
    await compte.demarrer();
    final campagnes = CampagnesController(
      compte: compte,
      service: (u) => ServiceCampagnesMemoire(p.base, u.uid),
    );
    await pumpEventQueue();
    final s = SeanceController(
      campagnes: campagnes,
      personnages: personnages,
      referentiel: _referentiel,
      campagneId: c.id,
    );
    await pumpEventQueue();
    // Créature cachée : « Créature inconnue » dans les logs, pas « MJ ».
    s.choisirCarte('o');
    expect(s.nomDuJet(VisibiliteJet.tous), CreatureSeance.nomInconnu);
    expect(s.nomDuJet(VisibiliteJet.mjSeul), 'Ombre');
    // Critiques d'un joueur : notés si tous les voient.
    final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
    JetSeance jet(String critique, VisibiliteJet v) => JetSeance(
          auteur: 'j1',
          auteurNom: 'Brom',
          libelle: 'Toucher CaC · Hache',
          detail: '20 +3',
          total: 23,
          date: DateTime.now(),
          seance: 1,
          lecteurs: const ['j1', 'mj'],
          visibilite: v,
          cible: 'Chef des bandits',
          touche: true,
          critique: critique,
        );
    await j1.lancer(c, jet(JetSeance.critiqueReussite, VisibiliteJet.tous));
    await j1.lancer(c, jet(JetSeance.critiqueEchec, VisibiliteJet.mjSeul));
    await j1.lancer(c, jet('', VisibiliteJet.tous));
    await pumpEventQueue();
    var notes = p.base.recaps[c.id]![1]!;
    expect(
        notes,
        contains('Réussite critique : Brom · Toucher CaC · Hache → '
            'Chef des bandits (Touché)'));
    expect(notes, isNot(contains('Échec critique')));
    expect('Réussite critique'.allMatches(notes), hasLength(1));
    // Embuscade de l'ombre : révélée aux PJ, notée au début du combat.
    expect(await s.basculerMode(embusques: ['o']), isNull);
    await pumpEventQueue();
    expect(p.base.parties[c.id]!.creatures['o']!.cachee, isFalse);
    // Et son vrai nom (1/12/2026).
    expect(p.base.parties[c.id]!.creatures['o']!.nomCache, isFalse);
    notes = p.base.recaps[c.id]![1]!;
    expect(notes, contains(', sur une embuscade (Ombre)'));
    // Deux critiques ensemble : les deux lignes sont notées (3/12/2026).
    unawaited(
        j1.lancer(c, jet(JetSeance.critiqueReussite, VisibiliteJet.tous)));
    unawaited(
        j1.lancer(c, jet(JetSeance.critiqueReussite, VisibiliteJet.tous)));
    await pumpEventQueue();
    expect(
        'Réussite critique'.allMatches(p.base.recaps[c.id]![1]!), hasLength(3));
    // Le MJ quitte la séance et revient : l'embuscade et l'ordre restent.
    final ordre = p.base.parties[c.id]!.etat.ordreTour;
    expect(p.base.parties[c.id]!.etat.embuscadeEnCours, isTrue);
    s.dispose();
    final s2 = SeanceController(
      campagnes: campagnes,
      personnages: personnages,
      referentiel: _referentiel,
      campagneId: c.id,
    );
    await pumpEventQueue();
    expect(p.base.parties[c.id]!.etat.embuscadeEnCours, isTrue);
    expect(p.base.parties[c.id]!.etat.ordreTour, ordre);
    s2.dispose();
    campagnes.dispose();
    compte.dispose();
    personnages.dispose();
  });

  test('messages : conversation privée entre le MJ et un joueur', () async {
    final p = await _partie();
    final c = p.campagne;
    final mj = ServiceCampagnesMemoire(p.base, 'mj').seance;
    final j1 = ServiceCampagnesMemoire(p.base, 'j1').seance;
    final j2 = ServiceCampagnesMemoire(p.base, 'j2').seance;
    await j1.envoyerMessage(
      c,
      MessageSeance(
        de: 'j1',
        joueur: 'j1',
        mj: 'mj',
        texte: 'Je trahis le groupe',
        date: DateTime(2026, 11, 4),
        seance: 2,
      ),
    );
    // Ancien message (séance précédente).
    await j1.envoyerMessage(
      c,
      MessageSeance(
        de: 'j1',
        joueur: 'j1',
        mj: 'mj',
        texte: 'Bonjour',
        date: DateTime(2026, 11, 1),
        seance: 1,
      ),
    );
    expect(await mj.ecouterMessages(c, 2).first, hasLength(1));
    expect(await j1.ecouterMessages(c, 2).first, hasLength(1));
    expect(await j2.ecouterMessages(c, 2).first, isEmpty);
    expect(await mj.lireMessages(c), hasLength(2));
    final relu = MessageSeance.depuisJson(
      'x',
      (await j1.ecouterMessages(c, 2).first).single.versJson(),
    );
    expect((relu.texte, relu.seance), ('Je trahis le groupe', 2));
  });

  group('types de dégâts', () {
    test('physique par défaut, sinon le type écrit', () {
      expect(typeDegatsDepuis('1d6 +2'), 'physique');
      expect(typeDegatsDepuis('3d6 feu (à qui le traverse)'), 'feu');
      expect(typeDegatsDepuis('5d6 mag'), 'magique');
      expect(typeDegatsDepuis('1d8 chaos (×2 contre morts-vivants)'), 'chaos');
    });

    test('tous les sorts à dégâts ont un type', () {
      final classes = jsonDecode(
        File('assets/data/classes.json').readAsStringSync(),
      ) as List;
      var n = 0;
      for (final c in classes.map((e) => Classe.depuisJson(e))) {
        for (final k in c.voies.expand((v) => v.competences)) {
          if (k.degats.isEmpty) continue;
          n++;
          expect(k.typeDegats, isNotEmpty, reason: k.nom);
        }
      }
      expect(n, 17);
    });

    test('RD selon le type, le chaos l\'ignore', () {
      final race = Race(
        id: 'r',
        nom: 'R',
        deVie: 8,
        deMana: 4,
        passif: Passif(
          nom: 'Écailles',
          description: '',
          effets: Effet.listeDepuisJson([
            {'type': 'bonus', 'categorie': 'RD feu', 'valeur': '2'},
          ]),
        ),
      );
      final f = FicheCalculee(
        personnage: _brom(),
        race: race,
        classe: _guerrier,
      );
      expect(f.rdContre('feu'), 2);
      expect(f.rdContre('physique'), 0);
      expect(f.rdContre('chaos'), 0);
    });
  });

  group('permissions', () {
    test('créatures : PV et fiche selon les permissions, nom caché prioritaire',
        () {
      const loup = CreatureSeance(
        id: 'a',
        nom: 'Loup',
        creatureId: 'loup',
        pv: 8,
        pvMax: 12,
      );
      const rien = ParametresCampagne();
      const tout = ParametresCampagne(
        pjVoientPvCreatures: true,
        pjVoientFichesCreatures: true,
      );
      expect(loup.pourJoueur(rien).pv, isNull);
      expect(loup.pourJoueur(rien).creatureId, isEmpty);
      expect(loup.pourJoueur(tout).pv, 8);
      expect(loup.pourJoueur(tout).creatureId, 'loup');
      expect(loup.versPublic(rien).containsKey('pv'), isFalse);
      expect(loup.versPublic(tout)['pv'], 8);
      // Nom caché : la fiche le révélerait.
      final cache = loup.copie(nomCache: true);
      expect(cache.pourJoueur(tout).creatureId, isEmpty);
      expect(cache.versPublic(tout).containsKey('creatureId'), isFalse);
    });

    test('inventaire et compétences verrouillés hors séance seulement',
        () async {
      final p = await _partie(
        parametres: const ParametresCampagne(
          pjInventaireHorsSeance: false,
          pjCompetencesHorsSeance: false,
        ),
      );
      final personnages = PersonnagesController(
        EnMemoirePersonnageRepository([_brom()]),
      );
      await personnages.charger();
      final compte = CompteController(
        service: _Compte(const Utilisateur(uid: 'j1')),
        personnages: personnages,
        local: personnages.repository,
        depotEnLigne: (_) => EnMemoireDepotEnLigne([_brom()]),
      );
      await compte.demarrer();
      final campagnes = CampagnesController(
        compte: compte,
        service: (u) => ServiceCampagnesMemoire(p.base, u.uid),
      );
      await pumpEventQueue();
      // Séance en cours : rien de verrouillé.
      expect(personnages.restrictionsDe('brom').inventaire, isFalse);
      await ServiceCampagnesMemoire(p.base, 'mj')
          .terminerSeance(p.base.campagnes[p.campagne.id]!);
      await pumpEventQueue();
      expect(personnages.restrictionsDe('brom').inventaire, isTrue);
      expect(personnages.restrictionsDe('brom').competences, isTrue);
      expect(personnages.restrictionsDe('autre').inventaire, isFalse);
      campagnes.dispose();
      compte.dispose();
      personnages.dispose();
    });

    test('inventaire défini par le MJ : vidé une fois, objets figés', () async {
      final p = await _partie(
        parametres: const ParametresCampagne(inventaireParMj: true),
      );
      final personnages = PersonnagesController(
        EnMemoirePersonnageRepository([
          _brom()
            ..bourse = Bourse(or: 3)
            ..inventaire.add(Objet(nom: 'Corde')),
        ]),
      );
      await personnages.charger();
      final compte = CompteController(
        service: _Compte(const Utilisateur(uid: 'j1')),
        personnages: personnages,
        local: personnages.repository,
        depotEnLigne: (_) => EnMemoireDepotEnLigne([_brom()]),
      );
      await compte.demarrer();
      final campagnes = CampagnesController(
        compte: compte,
        service: (u) => ServiceCampagnesMemoire(p.base, u.uid),
      );
      await pumpEventQueue();
      final brom = personnages.parId('brom')!;
      expect(brom.inventaire, isEmpty);
      expect(brom.bourse.vide, isTrue);
      expect(
        brom.objetsRecus,
        contains(CampagnesController.marqueInventaireMj(p.campagne.id)),
      );
      // Une seule fois : ce que le MJ donne ensuite reste.
      brom.inventaire.add(Objet(nom: 'Épée du MJ'));
      await personnages.sauvegarder(brom);
      await ServiceCampagnesMemoire(p.base, 'mj')
          .terminerSeance(p.base.campagnes[p.campagne.id]!);
      await pumpEventQueue();
      expect(personnages.parId('brom')!.inventaire, hasLength(1));
      // En campagne : seul le MJ modifie les objets (20/11/2026).
      expect(personnages.objetsFigesDe('brom'), isTrue);
      expect(personnages.objetsFigesDe('autre'), isFalse);
      campagnes.dispose();
      compte.dispose();
      personnages.dispose();
    });

    test('personnage existant refusé : seulement créé après la campagne',
        () async {
      final p = await _partie();
      final ancien = _brom();
      final nouveau = Personnage(
        id: 'n',
        nom: 'Nouveau',
        raceId: 'nain',
        classeId: 'guerrier',
        creeLe: p.campagne.creeLe.add(const Duration(minutes: 1)),
      );
      final vieux = Personnage(
        id: 'v',
        nom: 'Vieux',
        raceId: 'nain',
        classeId: 'guerrier',
        creeLe: p.campagne.creeLe.subtract(const Duration(days: 1)),
      );
      expect(personnageAdmis(p.campagne, ancien), isTrue);
      final strict = p.campagne.copie(
          parametres: const ParametresCampagne(personnageExistant: false));
      expect(personnageAdmis(strict, vieux), isFalse);
      expect(personnageAdmis(strict, nouveau), isTrue);
    });

    test('nouveaux paramètres : valeurs par défaut et sauvegarde', () {
      const defaut = ParametresCampagne();
      expect(defaut.actionsParTour, 1);
      expect(defaut.inventaireParMj, isFalse);
      expect(defaut.personnageExistant, isTrue);
      final p = ParametresCampagne.depuisJson(const ParametresCampagne(
        actionsParTour: 3,
        inventaireParMj: true,
        personnageExistant: false,
      ).versJson());
      expect(
        (p.actionsParTour, p.inventaireParMj, p.personnageExistant),
        (3, true, false),
      );
      // Pions (20/11/2026) : son pion oui, ceux des alliés non.
      expect(
        (defaut.pjGerentLeurPion, defaut.pjGerentPionsAllies),
        (true, false),
      );
      final pions = ParametresCampagne.depuisJson(const ParametresCampagne(
        pjGerentLeurPion: false,
        pjGerentPionsAllies: true,
      ).versJson());
      expect(
        (pions.pjGerentLeurPion, pions.pjGerentPionsAllies),
        (false, true),
      );
      // Ancienne campagne : une action par tour.
      expect(ParametresCampagne.depuisJson(const {}).actionsParTour, 1);
      // Notes de séances (3/12/2026) : PJ autorisés à les modifier.
      final notes = ParametresCampagne.depuisJson(
          const ParametresCampagne(editeursNotes: ['j1']).versJson());
      expect(
          (notes.editeurNotes('j1'), notes.editeurNotes('j2')), (true, false));
      expect(defaut.editeursNotes, isEmpty);
      // États des créatures au masculin (20/11/2026).
      expect(
        [for (final e in EtatCreature.values) e.libelle],
        ['Indemne', 'Blessé', 'Gravement blessé', 'Vaincu'],
      );
    });

    test('le MJ modifie une fiche que le joueur lui a ouverte', () async {
      final p = await _partie();
      final brom = _brom();
      p.base.fiches['brom'] = (
        fiche: brom,
        proprietaire: 'j1',
        partage: ['mj'],
        editeurs: <String>[],
      );
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      await expectLater(mj.ecrireFiche(brom), throwsA(isA<ErreurCampagne>()));
      await ServiceCampagnesMemoire(p.base, 'j1')
          .partagerFiche('brom', ['mj'], editeurs: ['mj']);
      await mj.ecrireFiche(brom..pvActuels = 3);
      expect(p.base.fiches['brom']!.fiche.pvActuels, 3);
      expect(p.base.fiches['brom']!.proprietaire, 'j1');
    });
  });

  test('favoris et butin caché : gardés à l\'enregistrement', () {
    final p = Personnage(id: 'p', nom: 'T', raceId: 'r', classeId: 'c')
      ..favoris.add('Moulinet');
    expect(Personnage.depuisJson(p.versJson()).favoris, {'Moulinet'});
    const b = ButinSeance(nom: 'Coffre', or: 3, cache: true);
    final relu = ButinSeance.depuisJson('b', b.versJson());
    expect(relu.cache, isTrue);
    expect(relu.prendre(demande: Bourse(or: 1)).reste.cache, isTrue);
  });

  testWidgets('permissions : hors séance puis pendant la séance',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FormulairePermissions(
              valeur: const ParametresCampagne(),
              onChange: (_) {},
            ),
          ),
        ),
      ),
    );
    double y(String cle) => tester.getTopLeft(find.byKey(Key(cle))).dy;
    expect(
        y('permissions-hors-seance'), lessThan(y('pj-inventaire-hors-seance')));
    expect(y('fiches-visibles-joueurs'), lessThan(y('permissions-seance')));
    expect(y('permissions-seance'), lessThan(y('pj-voient-ressources')));
    expect(
        y('pj-voient-ressources'), lessThan(y('pj-voient-fiches-creatures')));
  });

  test('présence : absent sans nouvelle depuis 7 minutes', () {
    final t = DateTime(2026, 11, 4, 12);
    final p = PresenceSeance(vu: t);
    expect(PresenceSeance.intervalle, const Duration(minutes: 3));
    expect(p.estLa(t.add(const Duration(minutes: 6))), isTrue);
    expect(p.estLa(t.add(const Duration(minutes: 8))), isFalse);
    expect(PresenceSeance(vu: t, present: false).estLa(t), isFalse);
  });

  group('écran', () {
    Future<({BaseCampagnesMemoire base, Campagne campagne})> ouvrir(
      WidgetTester tester,
      String uid, {
      Size taille = const Size(1400, 1000),
      List<Personnage> fiches = const [],
      Future<void> Function(BaseCampagnesMemoire, Campagne)? avant,
    }) async {
      tester.view.physicalSize = taille;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final p = await _partie();
      await avant?.call(p.base, p.campagne);
      final personnages = PersonnagesController(
        EnMemoirePersonnageRepository(),
      );
      await personnages.charger();
      final compte = CompteController(
        service: _Compte(Utilisateur(uid: uid, nom: uid)),
        personnages: personnages,
        local: personnages.repository,
        depotEnLigne: (_) => EnMemoireDepotEnLigne(fiches),
      );
      await compte.demarrer();
      final campagnes = CampagnesController(
        compte: compte,
        service: (u) => ServiceCampagnesMemoire(p.base, u.uid),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(MaterialApp(
        home: SeanceScreen(
          contexte: ContexteCampagnes(
            campagnes: campagnes,
            personnages: personnages,
            referentiel: _referentiel,
          ),
          campagneId: p.campagne.id,
          aleatoire: Random(1),
        ),
      ));
      await tester.pumpAndSettle();
      return p;
    }

    // Pas de ensureVisible ici : il ferait défiler les onglets de la séance.
    Future<void> tap(WidgetTester tester, Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    /// Déplie un groupe du panneau de dés replié selon le mode de jeu
    /// (combat et compétences repliés en exploration).
    Future<void> deplier(WidgetTester tester, String cle, Finder enfant) async {
      if (enfant.evaluate().isNotEmpty) return;
      final groupe = find.byWidgetPredicate(
        (w) =>
            w is ExpansionTile &&
            w.key is PageStorageKey<String> &&
            (w.key! as PageStorageKey<String>).value.startsWith(cle),
      );
      await tap(
        tester,
        find.descendant(of: groupe, matching: find.byType(ListTile)).first,
      );
    }

    /// Fenêtre de cibles (19/11/2026) : ids des cibles proposées, dans
    /// l'ordre affiché.
    List<String> ciblesProposees() => [
          for (final e in find
              .byWidgetPredicate((w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('choix-cible-'))
              .evaluate())
            (e.widget.key! as ValueKey<String>)
                .value
                .substring('choix-cible-'.length),
        ];

    /// Fenêtre à une seule cible ouverte : touche [id], sinon la première
    /// proposée (l'ancienne cible par défaut).
    Future<void> choisirCible(WidgetTester tester, [String? id]) async {
      if (find.byKey(const Key('fenetre-cibles')).evaluate().isEmpty) return;
      if (find.byKey(const Key('valider-cibles')).evaluate().isNotEmpty) {
        return;
      }
      await tap(tester,
          find.byKey(Key('choix-cible-${id ?? ciblesProposees().first}')));
    }

    /// Touche un bouton du panneau de dés, après l'avoir fait défiler à l'écran.
    /// Une fenêtre de cibles à une seule cible qui s'ouvre : la première
    /// cible proposée est choisie (sauf [cibleAuto] à `false`).
    Future<void> tapDes(WidgetTester tester, String cle,
        {bool cibleAuto = true}) async {
      final f = find.byKey(Key(cle));
      // Groupe replié selon le mode de jeu : on le déplie d'abord.
      final groupe = cle.startsWith('attaque-')
          ? 'groupe-combat'
          : cle.startsWith('test-seance-')
              ? 'groupe-stats'
              : cle.startsWith('aptitude-seance-')
                  ? 'groupe-aptitudes'
                  : cle.startsWith('competence-seance-')
                      ? 'groupe-competences'
                      : null;
      // Le panneau défile seul (pas ensureVisible : il ferait défiler les
      // onglets de la séance). Groupe affiché mais sans le bouton : il est
      // replié, on le déplie.
      for (var i = 0; i < 40 && f.hitTestable().evaluate().isEmpty; i++) {
        if (groupe != null && f.evaluate().isEmpty) {
          final g = find.byWidgetPredicate(
            (w) =>
                w is ExpansionTile &&
                w.key is PageStorageKey<String> &&
                (w.key! as PageStorageKey<String>).value.startsWith(groupe),
          );
          final entete =
              find.descendant(of: g, matching: find.byType(ListTile));
          if (entete.hitTestable().evaluate().isNotEmpty) {
            await tap(tester, entete.first);
            continue;
          }
        }
        await tester.drag(
          find.byKey(const Key('panneau-des')),
          const Offset(0, -80),
        );
        await tester.pumpAndSettle();
      }
      await tap(tester, f);
      if (cibleAuto) await choisirCible(tester);
    }

    testWidgets('MJ : navigation, créature ajoutée, combat', (tester) async {
      final x = await ouvrir(tester, 'mj');
      expect(find.byKey(const Key('seance-creatures')), findsOneWidget);
      expect(find.byKey(const Key('carte-script')), findsOneWidget);
      expect(find.byKey(const Key('carte-notes')), findsNothing);
      expect(find.byKey(const Key('carte-j1')), findsOneWidget);
      expect(find.byKey(const Key('passer-tour')), findsNothing);

      // Onglet Créatures : ajout avec le nom caché.
      await tap(tester, find.byKey(const Key('seance-creatures')));
      // Le bestiaire s'ouvre au centre : cartes et dés restent visibles.
      expect(find.byKey(const Key('liste-cartes')), findsOneWidget);
      expect(find.byKey(const Key('lancer-seance')), findsOneWidget);
      await tap(tester, find.text('Loup'));
      expect(find.text('Un grand loup gris.'), findsOneWidget);
      await tap(tester, find.byKey(const Key('ajouter-loup')));
      await tap(tester, find.byKey(const Key('ajout-nom-cache')));
      await tap(tester, find.byKey(const Key('confirmer-ajout')));
      final partie = x.base.parties[x.campagne.id]!;
      final loup = partie.creatures.values.single;
      expect((loup.nom, loup.nomCache, loup.pv), ('Loup', true, 12));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // La carte s'affiche sous les PJ, avec sa croix rouge.
      await tap(tester, find.byKey(const Key('seance-tableau')));
      final carte = find.byKey(Key('carte-${loup.id}'));
      expect(carte, findsOneWidget);
      expect(tester.getTopLeft(carte).dy,
          greaterThan(tester.getTopLeft(find.byKey(const Key('carte-j2'))).dy));
      await tap(tester, carte);
      await tap(tester, find.byKey(const Key('creature-pv-moins')));
      expect(partie.creatures[loup.id]!.pv, 11);

      // Créature sélectionnée : ses attaques dans le lancer de dés.
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.single.libelle, 'Morsure · toucher');
      // Jet visible des PJ et nom caché : le vrai nom n'y figure pas.
      expect(partie.jets.single.auteurNom, CreatureSeance.nomInconnu);
      await tapDes(tester, 'attaque-1');
      expect(partie.jets.last.libelle, 'Morsure · dégâts');
      // Nom montré aux PJ : la créature dans l'historique, pas « MJ ».
      await tap(tester, find.byKey(const Key('creature-nom-cache')));
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.last.auteurNom, 'Loup');
      await tap(tester, find.byKey(const Key('creature-nom-cache')));

      // Combat : le loup (14) passe avant les PJ (0), retour possible.
      await tap(tester, find.byKey(const Key('basculer-mode')));
      // En combat, l'initiative s'affiche sur les cartes.
      expect(find.byKey(Key('carte-${loup.id}-initiative')), findsOneWidget);
      expect(find.byKey(const Key('carte-j1-initiative')), findsOneWidget);
      expect(partie.etat.enCombat, isTrue);
      expect(partie.etat.actif, loup.id);
      // La carte de celui qui joue ressort en couleur.
      expect(find.byKey(Key('carte-${loup.id}-tour')), findsOneWidget);
      expect(find.byKey(const Key('carte-j1-tour')), findsNothing);
      await tap(tester, find.byKey(const Key('passer-tour')));
      expect(partie.etat.index, 1);
      await tap(tester, find.byKey(const Key('tour-precedent')));
      expect(partie.etat.index, 0);

      // Croix rouge : retirée de la partie et de l'ordre.
      await tap(tester, find.byKey(Key('retirer-${loup.id}')));
      expect(partie.creatures, isEmpty);
      expect(partie.etat.ordre, isNot(contains(loup.id)));

      // Ajout comme allié des PJ (12/11/2026).
      await tap(tester, find.byKey(const Key('seance-creatures')));
      if (find.byKey(const Key('ajouter-loup')).evaluate().isEmpty) {
        await tap(tester, find.text('Loup').last);
      }
      await tap(tester, find.byKey(const Key('ajouter-loup')));
      await tap(tester, find.byKey(const Key('ajout-allie')));
      await tap(tester, find.byKey(const Key('confirmer-ajout')));
      expect(partie.creatures.values.single.allie, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : jet visible par un seul PJ', (tester) async {
      final x = await ouvrir(tester, 'mj');
      await tap(tester, find.byKey(const Key('visibilite-jet')));
      await tap(tester, find.text('Visible par un seul joueur').last);
      // Sans joueur choisi : pas de lancer.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('lancer-seance')))
            .onPressed,
        isNull,
      );
      await tap(tester, find.byKey(const Key('cible-jet')));
      await tap(tester, find.text('aria').last);
      await tap(tester, find.byKey(const Key('lancer-seance')));
      final j = x.base.parties[x.campagne.id]!.jets.single;
      expect(j.lecteurs, unorderedEquals(['mj', 'j2']));
      await tap(tester, find.byKey(const Key('onglet-historique')));
      expect(find.byKey(const Key('historique-seance')), findsOneWidget);
    });

    testWidgets('PJ : pas de Créatures, notes, carte cachée invisible, tour',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'a', nom: 'Ombre', cachee: true));
          await mj.ajouterCreature(
            c,
            const CreatureSeance(
              id: 'b',
              nom: 'Liche',
              nomCache: true,
              description: 'Une silhouette décharnée.',
              pv: 3,
              pvMax: 40,
              etat: EtatCreature.gravement,
            ),
          );
          await mj.demarrerCombat(c, ['j1', 'a', 'b']);
        },
      );
      expect(find.byKey(const Key('seance-creatures')), findsNothing);
      expect(find.byKey(const Key('carte-script')), findsNothing);
      expect(find.byKey(const Key('basculer-mode')), findsNothing);
      expect(find.byKey(const Key('tour-precedent')), findsNothing);
      expect(find.byKey(const Key('carte-a')), findsNothing);

      // Nom caché : « Créature inconnue », état sans PV.
      await tap(tester, find.byKey(const Key('carte-b')));
      // Carte et détail (les cibles sont dans une fenêtre).
      expect(find.text(CreatureSeance.nomInconnu), findsNWidgets(2));
      expect(find.text('Liche'), findsNothing);
      expect(find.textContaining('PV 3'), findsNothing);
      expect(find.byKey(const Key('creature-etat')), findsOneWidget);
      expect(find.byKey(const Key('retirer-b')), findsNothing);

      // Notes personnelles de la séance : en bas du menu de gauche, ouvertes
      // (4/12/2026) ; le centre garde ce qui y était.
      expect(find.byKey(const Key('texte-seance')), findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('texte-seance')), 'Se méfier du maire');
      await tap(tester, find.byKey(const Key('enregistrer-texte-seance')));
      final partie = x.base.parties[x.campagne.id]!;
      // Une seule note pour la campagne (5/12/2026).
      expect(partie.notes['j1/campagne'], 'Se méfier du maire');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // Synchronisation (6/12/2026) : modifiées ailleurs (page de la
      // campagne, autre appareil), elles se mettent à jour ici.
      await ServiceCampagnesMemoire(x.base, 'j1')
          .seance
          .ecrireNotesPersonnelles(x.campagne, 'Le maire est innocent');
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<TextField>(find.byKey(const Key('texte-seance')))
              .controller!
              .text,
          'Le maire est innocent');
      // Enregistrement automatique 2 s après la dernière frappe.
      await tester.enterText(
          find.byKey(const Key('texte-seance')), 'Le maire est coupable');
      await tester.pump();
      expect(find.text('Modifications non enregistrées'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(partie.notes['j1/campagne'], 'Le maire est coupable');
      expect(find.text('Enregistré'), findsOneWidget);

      // Jet caché pour le joueur aussi : le résultat ne s'affiche pas.
      await tap(tester, find.byKey(const Key('visibilite-jet')));
      await tap(tester, find.text('Caché pour moi aussi (MJ seul)').last);
      await tapDes(tester, 'test-seance-FOR');
      expect(partie.jets.single.lecteurs, ['mj']);
      expect(find.text('Jet envoyé au MJ : résultat caché.'), findsOneWidget);

      // C'est son tour : il le passe ; la carte cachée joue → « MJ ».
      expect(find.text('Manche 1 · À toi de jouer'), findsOneWidget);
      await tap(tester, find.byKey(const Key('passer-tour')));
      expect(partie.etat.actif, 'a');
      expect(find.text('Manche 1 · Tour : MJ'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('passer-tour')))
            .onPressed,
        isNull,
      );
    });
    testWidgets('MJ : l\'invocation d\'un PJ frappe une créature, PV retirés',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
            c,
            const CreatureSeance(
              id: 'inv',
              nom: 'Loup',
              creatureId: 'loup',
              pv: 12,
              pvMax: 12,
              proprietaire: 'j1',
              toursRestants: 5,
            ),
          );
          await mj.ajouterCreature(
            c,
            const CreatureSeance(
              id: 'ours',
              nom: 'Jeune ours',
              pv: 12,
              pvMax: 12,
            ),
          );
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      await tap(tester, find.byKey(const Key('carte-inv')));
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-1')));
      await tapDes(tester, 'attaque-1', cibleAuto: false);
      await tap(tester, find.byKey(const Key('choix-cible-ours')));
      final jet = partie.jets.last;
      expect(jet.cible, 'Jeune ours');
      expect(partie.creatures['ours']!.pv, 12 - jet.total);
    });

    testWidgets('dégâts : retirés des PV de la créature ciblée',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) =>
            ServiceCampagnesMemoire(b, 'mj').seance.ajouterCreature(
                  c,
                  const CreatureSeance(
                    id: 'l',
                    nom: 'Loup',
                    creatureId: 'loup',
                    pv: 12,
                    pvMax: 12,
                  ),
                ),
      );
      final partie = x.base.parties[x.campagne.id]!;
      // Créature sélectionnée : sa cible par défaut est le premier PJ.
      await tap(tester, find.byKey(const Key('carte-l')));
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.last.cible, 'brom');
      // Un joueur frappe le loup : le MJ applique les dégâts.
      await ServiceCampagnesMemoire(x.base, 'j1').seance.envoyerDegats(
            x.campagne,
            const DegatsSeance(
              cible: 'l',
              destinataire: 'mj',
              auteur: 'j1',
              montant: 5,
              source: 'Brom · Dégâts',
            ),
          );
      await tester.pumpAndSettle();
      expect(partie.creatures['l']!.pv, 7);
      expect(partie.degats, isEmpty);
      expect(find.text('7/12'), findsOneWidget);
    });

    testWidgets('MJ : Glossaire, Séances précédentes, cadre de mode',
        (tester) async {
      final x = await ouvrir(tester, 'mj');
      expect(find.byKey(const Key('cadre-exploration')), findsOneWidget);
      await tap(tester, find.byKey(const Key('basculer-mode')));
      expect(find.byKey(const Key('cadre-combat')), findsOneWidget);
      await tap(tester, find.byKey(const Key('seance-glossaire')));
      expect(find.byKey(const Key('onglet-glossaire-classes')), findsOneWidget);
      // Cartes et dés restent visibles.
      expect(find.byKey(const Key('liste-cartes')), findsOneWidget);
      await tap(tester, find.byKey(const Key('seance-recaps')));
      await tester.enterText(
          find.byKey(const Key('recap-1')), 'La brume est tombée.');
      await tester.pump();
      await tap(tester, find.byKey(const Key('enregistrer-recap-1')));
      expect(x.base.recaps[x.campagne.id]![1], 'La brume est tombée.');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('messagerie : le PJ écrit au MJ, paramètres en consultation',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()]);
      await tap(tester, find.byKey(const Key('onglet-messages')));
      await tester.enterText(
          find.byKey(const Key('message-texte')), 'Bonjour MJ');
      await tap(tester, find.byKey(const Key('message-envoyer')));
      final m = x.base.parties[x.campagne.id]!.messages.single;
      expect((m.de, m.joueur, m.mj), ('j1', 'j1', 'mj'));
      expect(find.text('Bonjour MJ'), findsOneWidget);
      await tap(tester, find.byKey(const Key('seance-parametres')));
      expect(find.byKey(const Key('resume-parametres')), findsOneWidget);
      expect(find.byKey(const Key('pj-voient-ressources')), findsNothing);
      // Même présentation que le formulaire du MJ (5/12/2026) : coche ou
      // croix, valeurs en pastille.
      expect(find.byKey(const Key('resume-cartes')), findsOneWidget);
      expect(find.byKey(const Key('resume-pion-oui')), findsOneWidget);
      expect(find.byKey(const Key('resume-pions-allies-non')), findsOneWidget);
      expect(
          tester
              .widget<Text>(find.byKey(const Key('resume-joueurs-max-valeur')))
              .data,
          '5');
    });

    testWidgets('attaque sans jet : le joueur subit ou esquive',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()]);
      final mj = ServiceCampagnesMemoire(x.base, 'mj').seance;
      Future<void> souffle(int montant) async {
        await mj.envoyerDegats(
          x.campagne,
          DegatsSeance(
            cible: 'j1',
            destinataire: 'j1',
            auteur: 'mj',
            montant: montant,
            source: 'Dragon · Souffle · dégâts',
            type: 'feu',
            difficulteEsquive: 15,
            moitieSiEsquive: true,
          ),
        );
        await tester.pumpAndSettle();
      }

      final partie = x.base.parties[x.campagne.id]!;
      // Rien n'est retiré tant que le joueur n'a pas répondu.
      await souffle(4);
      final id = partie.degats.single.id;
      // Une fenêtre demande d'esquiver ou de subir (12/11/2026).
      expect(find.byKey(const Key('fenetre-esquive')), findsOneWidget);
      expect(find.text('10/10'), findsOneWidget);
      await tap(tester, find.byKey(Key('subir-$id')));
      expect(partie.degats, isEmpty);
      // Résultat : PV réellement perdus.
      expect(find.byKey(const Key('resultat-esquive')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('pv-perdus'))).data,
        '4',
      );
      await tap(tester, find.byKey(const Key('fermer-resultat-esquive')));
      expect(find.text('6/10'), findsOneWidget);
      // Esquive : jet lancé contre 15, noté dans les logs.
      await souffle(4);
      final id2 = partie.degats.single.id;
      await tap(tester, find.byKey(Key('esquiver-$id2')));
      await tester.pump(AnimationLancer.duree);
      await tester.pumpAndSettle();
      expect(partie.degats, isEmpty);
      final jet = partie.jets.last;
      expect(jet.libelle, "Jet d'esquive · Dragon · Souffle · dégâts");
      expect(jet.detail, contains('diff. 15'));
      final reussi = jet.detail.contains('esquive réussie');
      // Résultat clair : le jet contre la difficulté, les PV perdus.
      expect(
        tester.widget<Text>(find.byKey(const Key('jet-esquive'))).data,
        '${jet.total} contre 15',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('titre-resultat-esquive')))
            .data,
        reussi ? 'Esquive réussie' : 'Esquive ratée',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('pv-perdus'))).data,
        reussi ? '2' : '4',
      );
      await tap(tester, find.byKey(const Key('fermer-resultat-esquive')));
      expect(find.text(reussi ? '4/10' : '2/10'), findsOneWidget);
      // Les autres (PJ et MJ) voient les PV publiés : à jour aussi.
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(partie.ressources['j1']?.pv, reussi ? 4 : 2);
      expect(find.byKey(const Key('fenetre-esquive')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('dégâts reçus : retirés de la fiche du joueur, carte à jour',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()]);
      expect(find.text('6/6'), findsOneWidget); // PE
      await ServiceCampagnesMemoire(x.base, 'mj').seance.envoyerDegats(
            x.campagne,
            const DegatsSeance(
              cible: 'j1',
              destinataire: 'j1',
              auteur: 'mj',
              montant: 3,
              source: 'Loup · Morsure · dégâts',
            ),
          );
      await tester.pumpAndSettle();
      expect(x.base.parties[x.campagne.id]!.degats, isEmpty);
      // Nain guerrier : 10 PV − 3, sur la carte comme pour les autres.
      expect(find.text('7/10'), findsOneWidget);
      // Dégâts reçus : publiés tout de suite, sans attendre le délai
      // entre deux publications (13/11/2026).
      expect(x.base.parties[x.campagne.id]!.ressources['j1']!.pv, 7);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(x.base.parties[x.campagne.id]!.ressources['j1']!.pv, 7);
    });

    testWidgets('soins (19/11/2026) : PV rendus, sans dépasser le maximum',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()..pvActuels = 4]);
      Future<void> soin(int n) async {
        await ServiceCampagnesMemoire(x.base, 'mj').seance.envoyerDegats(
              x.campagne,
              DegatsSeance(
                cible: 'j1',
                destinataire: 'j1',
                auteur: 'mj',
                montant: n,
                source: 'Prêtre · Soin léger',
                type: kTypeSoin,
              ),
            );
        await tester.pumpAndSettle();
      }

      await soin(3);
      expect(find.text('7/10'), findsOneWidget);
      await soin(20);
      expect(find.text('10/10'), findsOneWidget);
      // Jauge animée sur la carte.
      expect(find.byType(JaugeAnimee), findsWidgets);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : soin d\'une créature, plafonné à ses PV max',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) =>
            ServiceCampagnesMemoire(b, 'mj').seance.ajouterCreature(
                  c,
                  const CreatureSeance(id: 'l', nom: 'Loup', pv: 5, pvMax: 12),
                ),
      );
      await ServiceCampagnesMemoire(x.base, 'j1').seance.envoyerDegats(
            x.campagne,
            const DegatsSeance(
              cible: 'l',
              destinataire: 'mj',
              auteur: 'j1',
              montant: 30,
              source: 'Brom · soin',
              type: kTypeSoin,
            ),
          );
      await tester.pumpAndSettle();
      expect(x.base.parties[x.campagne.id]!.creatures['l']!.pv, 12);
    });

    testWidgets(
        'sort de soin à plusieurs cibles : fenêtre, un seul jet pour toutes',
        (tester) async {
      final brom = _brom()
        ..rangsVoies['magie'] = 2
        ..pvActuels = 2;
      final x = await ouvrir(tester, 'j1', fiches: [brom]);
      final partie = x.base.parties[x.campagne.id]!;
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await deplier(
          tester, 'groupe-sorts', find.byKey(const Key('sort-seance-1')));
      await tester.scrollUntilVisible(
        find.byKey(const Key('sort-seance-1')),
        200,
        scrollable: panneau,
      );
      await tapDes(tester, 'sort-seance-1', cibleAuto: false);
      // Plusieurs cibles : 2 au plus, soi-même en doré, alliée en vert.
      expect(find.text('Sur qui ? (0 / 2 au plus)'), findsOneWidget);
      Color couleur(String id) => tester
          .widget<Text>(find.descendant(
              of: find.byKey(Key('choix-cible-$id')),
              matching: find.byType(Text)))
          .style!
          .color!;
      expect(couleur('j1'), OdvCouleurs.peFonce);
      expect(couleur('j2'), couleurModificateur(1, Brightness.light));
      await tap(tester, find.byKey(const Key('choix-cible-j1')));
      await tap(tester, find.byKey(const Key('choix-cible-j2')));
      await tap(tester, find.byKey(const Key('valider-cibles')));
      final jet = partie.jets.lastWhere((j) => j.libelle.contains('soin'));
      expect(jet.cible, 'soi-même, aria');
      // Le soin de l'autre PJ part chez lui ; le sien est appliqué ici.
      final pourAria = partie.degats.single;
      expect((pourAria.cible, pourAria.type, pourAria.montant),
          ('j2', kTypeSoin, jet.total));
      expect(find.text('${min(10, 2 + jet.total)}/10'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('attaque : fenêtre de cibles colorée, ennemis en rouge',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .ajouterCreature(c, const CreatureSeance(id: 'l', nom: 'Loup')),
      );
      final partie = x.base.parties[x.campagne.id]!;
      // Plus de liste déroulante dans le groupe Combat.
      expect(find.byKey(const Key('cible-attaque')), findsNothing);
      await tapDes(tester, 'attaque-0', cibleAuto: false);
      expect(ciblesProposees(), ['l', 'j2', 'j1']);
      final loup = tester.widget<Text>(find.descendant(
          of: find.byKey(const Key('choix-cible-l')),
          matching: find.byType(Text)));
      expect(loup.style!.color, couleurModificateur(-1, Brightness.light));
      await tap(tester, find.byKey(const Key('choix-cible-j2')));
      expect(partie.jets.last.cible, 'aria');
      // La fenêtre suivante met la dernière cible en évidence.
      await tapDes(tester, 'attaque-0', cibleAuto: false);
      expect(
        tester
            .widget<ActionChip>(find.byKey(const Key('choix-cible-j2')))
            .avatar,
        isNotNull,
      );
      await tap(tester, find.byKey(const Key('annuler-cibles')));
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'PJ : son personnage en tête, icône de bonus selon les permissions',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          for (final (cible, valeur) in [('j1', -1), ('j2', 2)]) {
            await mj.poserBonus(
              c,
              BonusSeance(
                nom: 'Effet',
                valeur: valeur,
                portee: PorteeBonus.attaque,
                cibles: [cible],
                auteur: 'mj',
                auteurNom: 'MJ',
                duree: DureeBonus.finCombat,
                seance: 1,
                date: DateTime(2026, 11, 19),
              ),
            );
          }
        },
      );
      // brom avant aria (le sien d'abord, pas l'ordre alphabétique).
      expect(tester.getTopLeft(find.byKey(const Key('carte-j1'))).dy,
          lessThan(tester.getTopLeft(find.byKey(const Key('carte-j2'))).dy));
      // Son malus : icône ; celui d'aria : caché sans la permission.
      expect(find.byKey(const Key('carte-j1-bonus')), findsOneWidget);
      expect(find.byKey(const Key('carte-j2-bonus')), findsNothing);
      await ServiceCampagnesMemoire(x.base, 'mj').modifier(x.campagne.copie(
          parametres: const ParametresCampagne(pjVoientEffetsAllies: true)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('carte-j2-bonus')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('nuit de repos : notée dans les logs (PE, pas de PM)',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()..pvActuels = 3]);
      await tap(tester, find.byKey(const Key('carte-j1')));
      await tester.scrollUntilVisible(
        find.byKey(const Key('bouton-repos')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(TabBarView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(tester, find.byKey(const Key('bouton-repos')));
      await tap(tester, find.byKey(const Key('repos-nuit')));
      final note = x.base.parties[x.campagne.id]!.jets.last.libelle;
      expect(note, startsWith('brom · Nuit complète : jet d'));
      expect(note, contains('PE'));
      expect(note, isNot(contains('PM')));
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : état de santé des autres PJ sans la permission des PV',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'j2')
            .seance
            .publierPersonnage(c,
                resume: 'Nain · Guerrier · niveau 1',
                initiative: 10,
                ca: 15,
                sante: SantePj.grave.name),
      );
      final carte = find.byKey(const Key('carte-j2'));
      expect(
          find.descendant(of: carte, matching: find.text('Gravement blessé')),
          findsOneWidget);
      // Ni ses PV ni sa CA (même visibilité).
      expect(find.byKey(const Key('ca-j2')), findsNothing);
      // Sa propre carte : PV et CA.
      expect(find.byKey(const Key('ca-j1')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('combat : cartes par initiative, créatures en rouge',
        (tester) async {
      await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          for (final (id, ini) in [('lent', 2), ('vif', 18)]) {
            await mj.ajouterCreature(
                c,
                CreatureSeance(
                    id: id, nom: id, initiative: ini, creatureId: 'loup'));
          }
          await mj.demarrerCombat(c, ['vif', 'j1', 'j2', 'lent']);
        },
      );
      // Personnages et créatures mêlés, le plus rapide en haut.
      double haut(String cle) => tester.getTopLeft(find.byKey(Key(cle))).dy;
      expect(haut('carte-vif'), lessThan(haut('carte-j1')));
      expect(haut('carte-j2'), lessThan(haut('carte-lent')));
      expect(find.byKey(const Key('partie-creatures')), findsNothing);
      // Le MJ voit la CA des créatures rencontrées.
      expect(find.byKey(const Key('ca-vif')), findsOneWidget);
      final carte = tester.widget<Card>(find
          .ancestor(
              of: find.byKey(const Key('carte-lent')),
              matching: find.byType(Card))
          .first);
      expect(carte.color, OdvCouleurs.red.withValues(alpha: 0.18));
    });

    testWidgets('PJ : CA des alliés visible, pas celle des ennemis',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
              c,
              const CreatureSeance(
                  id: 'garde', nom: 'Garde', ca: 14, allie: true));
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'rat', nom: 'Rat', ca: 11));
        },
      );
      expect(find.byKey(const Key('ca-garde')), findsOneWidget);
      expect(find.byKey(const Key('ca-rat')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ en séance : pas de soin ni d\'objet ajouté à la main',
        (tester) async {
      await ouvrir(tester, 'j1', fiches: [_brom()..pvActuels = 5]);
      await tap(tester, find.byKey(const Key('carte-j1')));
      expect(
          tester.widget<IconButton>(find.byKey(const Key('pv-plus'))).onPressed,
          isNull);
      expect(
          tester
              .widget<IconButton>(find.byKey(const Key('pv-moins')))
              .onPressed,
          isNotNull);
      await tap(tester, find.byKey(const Key('vue-inventaire')));
      expect(find.byKey(const Key('ajouter-objet')), findsNothing);
      expect(find.byKey(const Key('inventaire-ajout-mj')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('panneau : recherche et étoile de favori', (tester) async {
      await ouvrir(tester, 'j1', fiches: [_brom()..rangsVoies['chant'] = 3]);
      await tester.enterText(find.byKey(const Key('recherche-actions')), 'hym');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('resultats-recherche')), findsOneWidget);
      // Dans le panneau (la fiche au centre a aussi ses compétences).
      final resultats = find.byKey(const Key('resultats-recherche'));
      expect(
          find.descendant(
              of: resultats, matching: find.textContaining('Hymne')),
          findsOneWidget);
      expect(
          find.descendant(
              of: resultats, matching: find.textContaining('Bénir')),
          findsNothing);
      // Étoile : en favori.
      await tap(tester, find.byKey(const Key('etoile-trouve-competence-1')));
      final enregistre = tester
          .widget<SeanceScreen>(find.byType(SeanceScreen))
          .contexte
          .personnages
          .parId('brom')!;
      expect(enregistre.favoris, contains('Hymne'));
      await tap(tester, find.byKey(const Key('effacer-recherche')));
      expect(find.byKey(const Key('resultats-recherche')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('réaction : hors de son tour, une par manche', (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [
          _brom()
            ..rangsVoies['garde'] = 1
            ..rangsVoies['chant'] = 1,
        ],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .demarrerCombat(c, ['j2', 'j1']),
      );
      final partie = x.base.parties[x.campagne.id]!;
      expect(
          tester
              .widget<InputChip>(find.byKey(const Key('attaque-0')))
              .onPressed,
          isNull);
      await tap(tester, find.byKey(const Key('reaction')));
      expect(find.byKey(const Key('en-reaction')), findsOneWidget);
      // Seules les compétences de réaction (26/11/2026) : ni l'attaque,
      // ni le Chant de guerre ; la Parade éclair, oui.
      expect(tester.widget<Text>(find.byKey(const Key('texte-reaction'))).data,
          contains('Parade éclair'));
      expect(
          tester
              .widget<InputChip>(find.byKey(const Key('attaque-0')))
              .onPressed,
          isNull);
      await tapDes(tester, 'competence-seance-1');
      // Au tour de celui qui a fait réagir (3/12/2026).
      expect(partie.jets.last.libelle,
          startsWith('Réaction · Parade éclair · au tour de '));
      expect(
          tester
              .widget<InputChip>(find.byKey(const Key('competence-seance-0')))
              .onPressed,
          isNull);
      await tap(tester, find.byKey(const Key('fin-reaction')));
      expect(
          tester
              .widget<OutlinedButton>(find.byKey(const Key('reaction')))
              .onPressed,
          isNull);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('réaction : hors combat aussi, sans limite', (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [
          _brom()
            ..rangsVoies['garde'] = 1
            ..rangsVoies['chant'] = 1
        ],
      );
      final partie = x.base.parties[x.campagne.id]!;
      for (var i = 0; i < 2; i++) {
        await tap(tester, find.byKey(const Key('reaction')));
        expect(find.byKey(const Key('en-reaction')), findsOneWidget);
        await tapDes(tester, 'competence-seance-1');
        expect(partie.jets.last.libelle, 'Réaction · Parade éclair');
        await tap(tester, find.byKey(const Key('fin-reaction')));
      }
      expect(
          tester
              .widget<OutlinedButton>(find.byKey(const Key('reaction')))
              .onPressed,
          isNotNull);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('réaction : fenêtre après une attaque ratée au contact',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()..rangsVoies['garde'] = 1],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(c, _creature('bandit', 3));
          await mj.demarrerCombat(c, ['bandit', 'j1', 'j2']);
        },
      );
      await ServiceCampagnesMemoire(x.base, 'mj').seance.lancer(
            x.campagne,
            JetSeance(
              auteur: 'mj',
              auteurNom: 'bandit',
              libelle: 'Épée · toucher',
              detail: '9',
              total: 9,
              date: DateTime.now(),
              seance: 1,
              lecteurs: const ['mj', 'j1', 'j2'],
              genre: GenreJet.attaque,
              mode: ModeJeu.combat,
              attaquant: 'bandit',
              caCible: 15,
              touche: false,
              ciblesIds: const ['j1'],
              contact: true,
            ),
          );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fenetre-reaction')), findsOneWidget);
      expect(find.text('Parade éclair possible !'), findsOneWidget);
      await tap(tester, find.byKey(const Key('utiliser-reaction')));
      // Le panneau passe en réaction, la parade cherchée dans les actions.
      expect(find.byKey(const Key('en-reaction')), findsOneWidget);
      expect(
          tester
              .widget<TextField>(find.byKey(const Key('recherche-actions')))
              .controller!
              .text,
          'Parade éclair');
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('groupes repliables : tous pour le MJ, cartes pour les PJ',
        (tester) async {
      Future<void> avant(BaseCampagnesMemoire b, Campagne c) async {
        final mj = ServiceCampagnesMemoire(b, 'mj');
        await mj.seance.ajouterCreature(c, _creature('r', 3));
        await mj.ajouterCarte(c,
            nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
        final port = (await mj.ecouterCartes(c).first).last;
        await mj.modifierCarte(c, port.copie(diffusee: true));
      }

      await ouvrir(tester, 'mj', avant: avant);
      expect(find.byKey(const Key('carte-r')), findsOneWidget);
      await tap(tester, find.byKey(const Key('replier-partie-creatures')));
      expect(find.byKey(const Key('carte-r')), findsNothing);
      expect(find.text('CRÉATURES RENCONTRÉES (1)'), findsOneWidget);
      await tap(tester, find.byKey(const Key('replier-partie-creatures')));
      expect(find.byKey(const Key('carte-r')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('groupes repliables : le PJ replie les cartes seulement',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          final port = (await mj.ecouterCartes(c).first).last;
          await mj.modifierCarte(c, port.copie(diffusee: true));
        },
      );
      expect(find.byKey(const Key('replier-partie-personnages')), findsNothing);
      expect(find.textContaining('Port'), findsWidgets);
      await tap(tester, find.byKey(const Key('replier-partie-cartes')));
      expect(find.text('CARTES (1)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : tour d\'une créature à terre, il confirme',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
              c,
              const CreatureSeance(
                  id: 'mort', nom: 'Gobelin', pv: 0, pvMax: 7));
          await mj.demarrerCombat(c, ['mort', 'j1', 'j2']);
        },
      );
      expect(find.byKey(const Key('fenetre-tour-au-sol')), findsOneWidget);
      await tap(tester, find.byKey(const Key('passer-tour-au-sol')));
      expect(x.base.parties[x.campagne.id]!.etat.actif, isNot('mort'));
    });

    testWidgets('messages : toute la table, et entre deux joueurs',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()]);
      await tap(tester, find.byKey(const Key('onglet-messages')));
      await tap(tester, find.byKey(const Key('message-joueur')));
      await tap(tester, find.text('Toute la table').last);
      await tester.enterText(find.byKey(const Key('message-texte')), 'Salut !');
      await tap(tester, find.byKey(const Key('message-envoyer')));
      final partie = x.base.parties[x.campagne.id]!;
      expect(partie.messages.last.conversation, MessageSeance.general);
      await tap(tester, find.byKey(const Key('message-joueur')));
      await tap(tester, find.text('aria').last);
      await tester.enterText(find.byKey(const Key('message-texte')), 'Psst');
      await tap(tester, find.byKey(const Key('message-envoyer')));
      expect(partie.messages.last.participants, ['j1', 'j2']);
      // Le MJ lit la table, pas la conversation privée des joueurs.
      final mj = await ServiceCampagnesMemoire(x.base, 'mj')
          .seance
          .lireMessages(x.campagne);
      expect(mj.map((m) => m.texte), ['Salut !']);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : PV publiés par le joueur, même si la fiche a du retard',
        (tester) async {
      // Fiche en ligne en retard (envoi différé) : 10 PV ; le joueur a
      // publié 4 PV après une esquive ratée.
      await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          b.fiches['brom'] = (
            fiche: _brom(),
            proprietaire: 'j1',
            partage: ['mj'],
            editeurs: <String>[],
          );
          await ServiceCampagnesMemoire(b, 'j1').seance.publierPersonnage(
                c,
                ressources: const RessourcesPj(
                  pv: 4,
                  pvMax: 14,
                  pe: 6,
                  peMax: 6,
                ),
              );
        },
      );
      await tester.pumpAndSettle();
      // Montée de niveau comprise : nouveau maximum (14) publié.
      expect(find.text('4/14'), findsOneWidget);
      expect(find.text('10/10'), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('présence : icône sur la carte du joueur absent',
        (tester) async {
      final x = await ouvrir(tester, 'mj');
      expect(find.byKey(const Key('carte-j1-absent')), findsOneWidget);
      await ServiceCampagnesMemoire(x.base, 'j1')
          .seance
          .signalerPresence(x.campagne, present: true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('carte-j1-absent')), findsNothing);
      expect(find.byKey(const Key('carte-j2-absent')), findsOneWidget);
      await ServiceCampagnesMemoire(x.base, 'j1')
          .seance
          .signalerPresence(x.campagne, present: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('carte-j1-absent')), findsOneWidget);
    });

    testWidgets('présence : le joueur se signale, et part en quittant',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()]);
      final presences = x.base.parties[x.campagne.id]!.presences;
      expect(presences['j1']?.present, isTrue);
      expect(find.byKey(const Key('carte-j1-absent')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(presences['j1']?.present, isFalse);
    });

    testWidgets('PJ : sa fiche complète au centre et ses attaques',
        (tester) async {
      final partie = await ouvrir(tester, 'j1', fiches: [_brom()]);
      JetSeance dernierJet() =>
          partie.base.parties[partie.campagne.id]!.jets.last;
      await tap(tester, find.byKey(const Key('carte-j1')));
      expect(find.byKey(const Key('vue-fiche')), findsOneWidget);
      await tap(tester, find.byKey(const Key('vue-competences')));
      expect(find.byKey(const Key('points-disponibles')), findsOneWidget);
      await tap(tester, find.byKey(const Key('vue-inventaire')));
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      expect(find.byKey(const Key('attaque-0')), findsOneWidget);
      expect(find.textContaining('Toucher CaC'), findsOneWidget);
      // Sans arme : mains nues ; ni arme à distance, ni attaque magique.
      expect(find.textContaining('Toucher distance'), findsNothing);
      expect(find.textContaining('Toucher magie'), findsNothing);
      expect(find.textContaining('Mains nues'), findsOneWidget);
      // Bouton pour quitter en haut à droite.
      expect(find.byKey(const Key('quitter-seance')), findsOneWidget);
      // Attaque : cible par défaut, un autre que soi, notée dans l'historique.
      await tapDes(tester, 'attaque-0');
      final x = dernierJet();
      expect(x.cible, 'aria');
      expect(x.auteurNom, 'Brom');
      await tap(tester, find.byKey(const Key('onglet-historique')));
      expect(find.textContaining('→ aria'), findsOneWidget);
      // Logs : nature du jet en icône, résultat final mis en avant.
      expect(find.text('Logs'), findsOneWidget);
      expect(x.genre, GenreJet.attaque);
      expect(find.byKey(const Key('genre-attaque')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(Key('total-jet-${x.id}')),
          matching: find.text('${x.total}'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('en-tête : le MJ définit le lieu, le mode ressort',
        (tester) async {
      final x = await ouvrir(tester, 'mj');
      expect(find.text('Lieu à définir'), findsOneWidget);
      await tap(tester, find.byKey(const Key('modifier-lieu')));
      await tester.enterText(find.byKey(const Key('champ-lieu')), 'Taverne');
      await tap(tester, find.byKey(const Key('valider-lieu')));
      expect(x.base.parties[x.campagne.id]!.etat.lieu, 'Taverne');
      expect(find.text('Taverne'), findsOneWidget);
      expect(find.byKey(const Key('menu-droite')), findsOneWidget);
      await tap(tester, find.byKey(const Key('basculer-mode')));
      expect(tester.widget<Text>(find.byKey(const Key('mode-jeu'))).data,
          'Combat');
      expect(find.text('Taverne'), findsOneWidget);
    });

    testWidgets('PJ : boutons de dés regroupés, sans jet libre',
        (tester) async {
      await ouvrir(tester, 'j1', fiches: [_brom()]);
      for (final k in ['lancer-seance', 'nombre-des', 'de-20']) {
        expect(find.byKey(Key(k)), findsNothing);
      }
      expect(find.byKey(const PageStorageKey('groupe-combat-exploration')),
          findsOneWidget);
      expect(find.byKey(const Key('test-seance-FOR')), findsOneWidget);
      await tester.drag(
        find.byKey(const PageStorageKey('groupe-stats-exploration')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const PageStorageKey('groupe-aptitudes-exploration')),
        findsOneWidget,
      );
    });

    testWidgets('attaque : comparée à la CA, alerte à la deuxième, logs',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          // Sans limite d'actions : la deuxième attaque n'est qu'alertée.
          b.campagnes[c.id] =
              c.copie(parametres: const ParametresCampagne(actionsParTour: 0));
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
            b.campagnes[c.id]!,
            const CreatureSeance(id: 'l', nom: 'Loup', ca: 14),
          );
          await mj.demarrerCombat(b.campagnes[c.id]!, ['j1', 'l']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      expect(find.byKey(const Key('actions-restantes')), findsNothing);
      await tapDes(tester, 'attaque-0');
      final j = partie.jets.last;
      // L'arme utilisée est notée (20/11/2026).
      expect(j.libelle, startsWith('Toucher CaC · '));
      expect(j.action, isTrue);
      expect(j.caCible, 14);
      expect(j.touche, isNotNull);
      expect(j.attaquant, 'j1');
      expect(j.mode, ModeJeu.combat);
      expect(find.byKey(const Key('alerte-attaque')), findsNothing);
      await tapDes(tester, 'attaque-0');
      // Simple alerte : le jet est quand même lancé.
      expect(find.byKey(const Key('alerte-attaque')), findsOneWidget);
      expect(partie.jets.length, 2);

      await tap(tester, find.byKey(const Key('onglet-historique')));
      expect(find.byKey(const Key('logs-combat')), findsOneWidget);
      // Les deux attaques dans les logs, chacune avec son résultat.
      for (final x in partie.jets) {
        expect(find.byKey(Key('touche-jet-${x.id}')), findsOneWidget);
      }
      expect(find.text(j.resultatCible), findsWidgets);
      final h = j.date.hour.toString().padLeft(2, '0');
      expect(find.textContaining('$h:', findRichText: true), findsWidgets);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('montée de niveau : possible après l\'accord du MJ',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .changerInfos(c, montees: {'j1:brom': 2}),
      );
      await tap(tester, find.byKey(const Key('carte-j1')));
      expect(find.byKey(const Key('monter-niveau-seance')), findsOneWidget);
    });

    testWidgets('MJ : allié des PJ, avec les personnages, joué par le MJ',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
            c,
            const CreatureSeance(
              id: 'garde',
              nom: 'Garde du marchand',
              creatureId: 'loup',
              initiative: 8,
              pv: 10,
              pvMax: 10,
              allie: true,
            ),
          );
          await mj.ajouterCreature(
            c,
            const CreatureSeance(id: 'rat', nom: 'Rat', initiative: 3),
          );
          await mj.demarrerCombat(c, ['j1', 'garde', 'rat']);
        },
      );
      await tester.pumpAndSettle();
      // En combat : une seule liste, dans l'ordre du combat (20/11/2026).
      expect(find.byKey(const Key('partie-combat')), findsOneWidget);
      double haut(String cle) => tester.getTopLeft(find.byKey(Key(cle))).dy;
      expect(haut('carte-j1'), lessThan(haut('carte-garde')));
      expect(haut('carte-garde'), lessThan(haut('carte-rat')));
      // CA de l'allié (loup du bestiaire : 13).
      expect(find.byKey(const Key('ca-garde')), findsOneWidget);
      expect(find.text('Allié · joué par le MJ'), findsOneWidget);
      // Le MJ le fait agir : il vise d'abord la créature rencontrée.
      await tap(tester, find.byKey(const Key('carte-garde')));
      await tapDes(tester, 'attaque-0', cibleAuto: false);
      expect(ciblesProposees().first, 'rat');
      await tap(tester, find.byKey(const Key('annuler-cibles')));
      // Interrupteur du détail : il repasse avec les créatures.
      final partie = x.base.parties[x.campagne.id]!;
      expect(partie.creatures['garde']!.allie, isTrue);
      await tap(tester, find.byKey(const Key('creature-allie')));
      expect(partie.creatures['garde']!.allie, isFalse);
      // Lu côté PJ : allié, PV visibles.
      final vu = partie.creatures['rat']!
          .copie(allie: true)
          .pourJoueur(const ParametresCampagne(pjVoientPvCreatures: false));
      expect(vu.allie, isTrue);
      expect(
        CreatureSeance.depuisDocuments(
          'g',
          const CreatureSeance(id: 'g', nom: 'G', pv: 4, pvMax: 6, allie: true)
              .versPublic(const ParametresCampagne(pjVoientPvCreatures: false)),
        ).pv,
        4,
      );
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('montée accordée à un autre personnage : pas de montée',
        (tester) async {
      // Le joueur a changé de personnage (12/11/2026) : l'accord donné à
      // l'ancien (ou l'ancien format, sans personnage) ne passe pas.
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .changerInfos(c, montees: {'j1:ancien': 2, 'j1': 2}),
      );
      await tap(tester, find.byKey(const Key('carte-j1')));
      expect(find.byKey(const Key('monter-niveau-seance')), findsNothing);
    });

    testWidgets('compagnon qui se bat : carte sous son propriétaire',
        (tester) async {
      final brom = _brom()..rangsVoies['meute'] = 1;
      await ouvrir(tester, 'j1', fiches: [brom]);
      final joueur = tester.getRect(find.byKey(const Key('carte-j1')));
      final cle = find.byKey(const Key('carte-compagnon-j1-loup'));
      expect(cle, findsOneWidget);
      final compagnon = tester.getRect(cle);
      // Juste dessous, en retrait.
      expect(compagnon.top, greaterThanOrEqualTo(joueur.bottom));
      expect(compagnon.left, greaterThan(joueur.left));
      expect(find.text('Compagnon de brom'), findsOneWidget);
      await tap(tester, cle);
      expect(find.byKey(const Key('fenetre-creature-loup')), findsOneWidget);
    });

    testWidgets('joueur : les attaques de son compagnon dans ses dés',
        (tester) async {
      final brom = _brom()..rangsVoies['meute'] = 1;
      final x = await ouvrir(tester, 'j1', fiches: [brom]);
      final partie = x.base.parties[x.campagne.id]!;
      // Mains nues (toucher, dégâts), puis la morsure du loup.
      await tapDes(tester, 'attaque-2');
      expect(partie.jets.last.libelle, 'Loup · Morsure · toucher');
      expect(partie.jets.last.attaquant, 'j1');
      await tapDes(tester, 'attaque-3');
      expect(partie.jets.last.libelle, 'Loup · Morsure · dégâts');
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : le compagnon entre dans la partie (PV, tour du maître)',
        (tester) async {
      final brom = _brom()..rangsVoies['meute'] = 1;
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          b.fiches['brom'] = (
            fiche: brom,
            proprietaire: 'j1',
            partage: ['mj'],
            editeurs: ['mj'],
          );
          await ServiceCampagnesMemoire(b, 'mj')
              .seance
              .demarrerCombat(c, ['j1', 'j2']);
          await ServiceCampagnesMemoire(b, 'mj')
              .seance
              .ajouterCreature(c, _creature('rat', 3));
        },
      );
      await tester.pumpAndSettle();
      final partie = x.base.parties[x.campagne.id]!;
      final loup = partie.creatures['compagnon-j1-loup']!;
      expect(loup.proprietaire, 'j1');
      expect((loup.pv, loup.initiative), (12, 14));
      // Pas de tour à lui : il agit au tour de son maître (11/11/2026),
      // sa carte s'allume avec celle de j1.
      expect(partie.etat.ordre, ['j1', 'j2', 'rat']);
      expect(partie.etat.actif, 'j1');
      expect(find.byKey(const Key('carte-compagnon-j1-loup-tour')),
          findsOneWidget);
      // Sous son propriétaire, pas dans les créatures du MJ.
      final joueur = tester.getRect(find.byKey(const Key('carte-j1')));
      final carte =
          tester.getRect(find.byKey(const Key('carte-compagnon-j1-loup')));
      expect(carte.top, greaterThanOrEqualTo(joueur.bottom));
      expect(find.byKey(const Key('retirer-compagnon-j1-loup')), findsNothing);
      // Détail : à qui il appartient ; PV modifiables par le MJ.
      await tap(tester, find.byKey(const Key('carte-compagnon-j1-loup')));
      expect(
        tester.widget<Text>(find.byKey(const Key('mention-compagnon'))).data,
        'Compagnon de brom',
      );
      expect(find.byKey(const Key('creature-cachee')), findsNothing);
      await tap(tester, find.byKey(const Key('creature-pv-moins')));
      expect(partie.creatures['compagnon-j1-loup']!.pv, 11);
      // Première cible proposée à ses attaques : la créature rencontrée.
      await tapDes(tester, 'attaque-0', cibleAuto: false);
      expect(ciblesProposees().first, 'rat');
      await tap(tester, find.byKey(const Key('annuler-cibles')));
      // Les PJ voient ses PV et sa fiche.
      final vu = partie.creatures['compagnon-j1-loup']!
          .pourJoueur(const ParametresCampagne(pjVoientPvCreatures: false));
      expect((vu.pv, vu.creatureId, vu.proprietaire), (11, 'loup', 'j1'));
    });

    testWidgets('invocation temporaire : sous le lanceur, tours décomptés',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .demarrerCombat(c, ['j1', 'j2']),
      );
      final partie = x.base.parties[x.campagne.id]!;
      // Le joueur lance son sort : un jet d'invocation (2 loups, 2 tours).
      await ServiceCampagnesMemoire(x.base, 'j1').seance.lancer(
            x.base.campagnes[x.campagne.id]!,
            JetSeance(
              auteur: 'j1',
              auteurNom: 'brom',
              libelle: 'Invocation : Loup ×2',
              detail: '2 tours',
              total: 2,
              date: DateTime.now(),
              seance: 1,
              lecteurs: const ['j1', 'mj'],
              attaquant: 'j1',
              invocation: 'loup',
              nombre: 2,
              tours: 2,
            ),
          );
      await tester.pumpAndSettle();
      final invoques = [
        for (final c in partie.creatures.values)
          if (c.toursRestants != null) c,
      ];
      expect(invoques.map((c) => c.nom).toSet(), {'Loup', 'Loup 2'});
      expect(invoques.every((c) => c.proprietaire == 'j1'), isTrue);
      expect(partie.etat.ordre, hasLength(4));
      // Carte sous le lanceur, avec les tours restants.
      final id = invoques.first.id;
      expect(find.byKey(Key('tours-$id')), findsOneWidget);
      expect(find.text('2 tours'), findsNWidgets(2));
      await tap(tester, find.byKey(Key('carte-$id')));
      expect(
        tester.widget<Text>(find.byKey(const Key('mention-compagnon'))).data,
        'Invocation de brom · 2 tours restants',
      );
      // Dégâts envoyés par un joueur : retirés de ses PV (loup : 12).
      await ServiceCampagnesMemoire(x.base, 'j2').seance.envoyerDegats(
            x.base.campagnes[x.campagne.id]!,
            DegatsSeance(
              cible: id,
              destinataire: 'mj',
              auteur: 'j2',
              montant: 5,
              source: 'Aria · Épée · dégâts',
            ),
          );
      await tester.pumpAndSettle();
      expect(partie.creatures[id]!.pv, 7);
      // Une manche passe : un tour de moins ; deux manches : disparus.
      final mj = ServiceCampagnesMemoire(x.base, 'mj').seance;
      Future<void> manche() async {
        final debut = partie.etat.manche;
        while (partie.etat.manche == debut) {
          await mj.passerTour(x.base.campagnes[x.campagne.id]!);
          await tester.pumpAndSettle();
        }
      }

      await manche();
      expect(partie.creatures[id]!.toursRestants, 1);
      expect(find.text('1 tour'), findsNWidgets(2));
      // Le lanceur renvoie le second loup (jet de renvoi) ; un autre joueur
      // ne peut pas renvoyer l'invocation d'autrui.
      final second = invoques.last.id;
      JetSeance renvoi(String auteur) => JetSeance(
            auteur: auteur,
            auteurNom: auteur,
            libelle: 'Renvoi : Loup 2',
            detail: '',
            total: 0,
            date: DateTime.now(),
            seance: 1,
            lecteurs: [auteur, 'mj'],
            renvoi: second,
          );
      await ServiceCampagnesMemoire(x.base, 'j2')
          .seance
          .lancer(x.base.campagnes[x.campagne.id]!, renvoi('j2'));
      await tester.pumpAndSettle();
      expect(partie.creatures.containsKey(second), isTrue);
      await ServiceCampagnesMemoire(x.base, 'j1')
          .seance
          .lancer(x.base.campagnes[x.campagne.id]!, renvoi('j1'));
      await tester.pumpAndSettle();
      expect(partie.creatures.containsKey(second), isFalse);
      // Disparition notée dans les logs, avec la raison (19/11/2026).
      bool note(String texte) => partie.jets.any((j) => j.libelle == texte);
      expect(
        note(
            'Loup 2 (invocation de brom) disparaît : renvoyée par son lanceur'),
        isTrue,
      );
      // À 0 PV, l'invocation se dissipe (et sort de l'ordre).
      await ServiceCampagnesMemoire(x.base, 'j2').seance.envoyerDegats(
            x.base.campagnes[x.campagne.id]!,
            DegatsSeance(
              cible: id,
              destinataire: 'mj',
              auteur: 'j2',
              montant: 9,
              source: 'Aria · Épée · dégâts',
            ),
          );
      await tester.pumpAndSettle();
      expect(partie.creatures.containsKey(id), isFalse);
      expect(partie.etat.ordre, ['j1', 'j2']);
      expect(note('Loup (invocation de brom) disparaît : vaincu'), isTrue);
    });

    testWidgets('invocation d\'un autre PJ : selon les permissions',
        (tester) async {
      Future<void> avecInvocation(
          BaseCampagnesMemoire b, Campagne c, ParametresCampagne p) async {
        b.campagnes[c.id] = c.copie(parametres: p);
        await ServiceCampagnesMemoire(b, 'mj').seance.ajouterCreature(
              b.campagnes[c.id]!,
              const CreatureSeance(
                id: 'invocation-x-0',
                nom: 'Loup',
                creatureId: 'loup',
                pv: 12,
                pvMax: 12,
                proprietaire: 'j1',
                toursRestants: 3,
              ),
            );
      }

      // Permissions par défaut : ni ses PV ni sa fiche pour j2.
      await ouvrir(tester, 'j2',
          avant: (b, c) => avecInvocation(b, c, const ParametresCampagne()));
      expect(find.byKey(const Key('carte-invocation-x-0')), findsOneWidget);
      expect(find.text('12/12'), findsNothing);
      await tap(tester, find.byKey(const Key('carte-invocation-x-0')));
      expect(find.byKey(const Key('creature-etat')), findsOneWidget);
      expect(find.byKey(const Key('creature-pv')), findsNothing);
      // Nouvel écran (sinon l'ancien garde sa séance).
      await tester.pumpWidget(const SizedBox());
      // PV et fiches visibles entre PJ : il voit tout.
      await ouvrir(tester, 'j2',
          avant: (b, c) => avecInvocation(
              b,
              c,
              const ParametresCampagne(
                pjVoientRessources: true,
                fichesVisiblesJoueurs: true,
              )));
      expect(find.text('12/12'), findsOneWidget);
      await tap(tester, find.byKey(const Key('carte-invocation-x-0')));
      expect(find.byKey(const Key('creature-etat')), findsNothing);
      expect(find.text('Loup · PV 12/12'), findsOneWidget);
    });

    testWidgets('téléphone, joueur : en-tête réduit, sans bouton quitter',
        (tester) async {
      await ouvrir(tester, 'j1',
          taille: const Size(400, 900), fiches: [_brom()]);
      expect(find.byKey(const Key('quitter-seance')), findsNothing);
      expect(tester.getSize(find.byKey(const Key('seance-tableau'))).height,
          lessThanOrEqualTo(40));
      expect(tester.getSize(find.byType(AppBar)).height, lessThan(120));
    });

    testWidgets('joueur : renvoie son invocation après confirmation',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
            c,
            const CreatureSeance(
              id: 'invocation-x-0',
              nom: 'Loup',
              creatureId: 'loup',
              pv: 12,
              pvMax: 12,
              proprietaire: 'j1',
              toursRestants: 3,
            ),
          );
          await mj.ajouterCreature(
            c,
            const CreatureSeance(id: 'gob', nom: 'Gobelin', pv: 7, pvMax: 7),
          );
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      // Deux parties : personnages (et leurs invocations), puis créatures.
      final perso = tester.getRect(find.byKey(const Key('partie-personnages')));
      final creatures =
          tester.getRect(find.byKey(const Key('partie-creatures')));
      final loup =
          tester.getRect(find.byKey(const Key('carte-invocation-x-0')));
      final gob = tester.getRect(find.byKey(const Key('carte-gob')));
      expect(perso.bottom, lessThanOrEqualTo(loup.top));
      expect(loup.bottom, lessThanOrEqualTo(creatures.top));
      expect(creatures.bottom, lessThanOrEqualTo(gob.top));
      // Pas de croix sur la créature du MJ ; sur son invocation, oui.
      expect(find.byKey(const Key('retirer-gob')), findsNothing);
      await tap(tester, find.byKey(const Key('retirer-invocation-x-0')));
      // Fenêtre de confirmation : « Garder » ne fait rien.
      await tap(tester, find.text('Garder'));
      expect(partie.jets.where((j) => j.renvoi.isNotEmpty), isEmpty);
      await tap(tester, find.byKey(const Key('retirer-invocation-x-0')));
      await tap(tester, find.byKey(const Key('confirmer-renvoi')));
      expect(partie.jets.last.renvoi, 'invocation-x-0');
      expect(partie.jets.last.libelle, 'Renvoi : Loup');
    });

    testWidgets('sans accord du MJ : pas de montée de niveau', (tester) async {
      await ouvrir(tester, 'j1', fiches: [_brom()]);
      await tap(tester, find.byKey(const Key('carte-j1')));
      expect(find.byKey(const Key('monter-niveau-seance')), findsNothing);
    });

    testWidgets('MJ : autorise la montée et donne un objet aléatoire',
        (tester) async {
      final brom = _brom();
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async => b.fiches['brom'] = (
          fiche: brom,
          proprietaire: 'j1',
          partage: ['mj'],
          editeurs: ['mj'],
        ),
      );
      await tap(tester, find.byKey(const Key('carte-j1')));
      await tap(tester, find.byKey(const Key('autoriser-montee-j1')));
      final partie = x.base.parties[x.campagne.id]!;
      expect(partie.etat.montees, {'j1:brom': 2});
      await tap(tester, find.byKey(const Key('autoriser-montee-j1')));
      expect(partie.etat.montees, isEmpty);

      await tap(tester, find.byKey(const Key('objet-aleatoire-j1')));
      final nom = tester
          .widget<Text>(find.byKey(const Key('nom-objet-aleatoire')))
          .data!;
      await tap(tester, find.byKey(const Key('donner-objet')));
      expect(
        x.base.fiches['brom']!.fiche.inventaire.map((o) => o.nom),
        contains(nom),
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : crée un butin et y met de l\'argent', (tester) async {
      final x = await ouvrir(tester, 'mj');
      await tap(tester, find.byKey(const Key('creer-butin')));
      await tester.enterText(
          find.byKey(const Key('champ-nom-butin')), 'Coffre');
      await tap(tester, find.byKey(const Key('valider-nom-butin')));
      final partie = x.base.parties[x.campagne.id]!;
      final b = partie.butins.values.single;
      expect(b.nom, 'Coffre');
      // Caché par défaut : le MJ le remplit avant de le révéler.
      expect(b.cache, isTrue);
      await tap(tester, find.byKey(Key('carte-${b.id}')));
      await tap(tester, find.byKey(const Key('argent-du-butin')));
      await tester.enterText(find.byKey(const Key('butin-or')), '12');
      await tap(tester, find.byKey(const Key('valider-argent-butin')));
      expect(partie.butins[b.id]!.or, 12);
      expect(find.byKey(const Key('argent-butin')), findsOneWidget);
      // Objet aléatoire, mis dans le butin (18/11/2026).
      await tap(tester, find.byKey(const Key('objet-aleatoire-butin')));
      final tire = tester
          .widget<Text>(find.byKey(const Key('nom-objet-aleatoire')))
          .data!;
      expect(find.text('Mettre dans le butin'), findsOneWidget);
      await tap(tester, find.byKey(const Key('donner-objet')));
      expect(partie.butins[b.id]!.objets.map((o) => o.nom), contains(tire));
      expect(find.text('12 or'), findsWidgets);
      // Le MJ le révèle aux PJ, puis le cache à nouveau.
      expect(find.text('Caché aux PJ'), findsOneWidget);
      await tap(tester, find.byKey(const Key('butin-visible')));
      expect(partie.butins[b.id]!.cache, isFalse);
      expect(partie.butins[b.id]!.or, 12);
      await tap(tester, find.byKey(const Key('butin-visible')));
      expect(partie.butins[b.id]!.cache, isTrue);
    });

    testWidgets('PJ : un butin caché par le MJ n\'apparaît pas',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (base, c) async {
          final mj = ServiceCampagnesMemoire(base, 'mj').seance;
          await mj.ecrireButin(
            c,
            const ButinSeance(id: 'cache', nom: 'Trésor', cache: true),
          );
          await mj.ecrireButin(c, const ButinSeance(id: 'vu', nom: 'Bourse'));
        },
      );
      expect(find.byKey(const Key('carte-cache')), findsNothing);
      expect(find.byKey(const Key('carte-vu')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    test('créature neutre : ni alliée ni ennemie', () {
      const c = CreatureSeance(id: 'm', nom: 'Marchand', neutre: true);
      expect((c.neutre, c.duCotePj, c.ennemie), (true, false, false));
      // Allié ou neutre : l'un exclut l'autre.
      expect(c.copie(allie: true).neutre, isFalse);
      expect(c.copie(allie: true).copie(neutre: true).allie, isFalse);
      // Lue par les PJ.
      final relue = CreatureSeance.depuisDocuments(
          'm', c.versPublic(const ParametresCampagne()));
      expect(relue.neutre, isTrue);
      expect(c.pourJoueur(const ParametresCampagne()).neutre, isTrue);
      expect(const CreatureSeance(id: 'r', nom: 'Rat').ennemie, isTrue);
    });

    testWidgets('créature neutre : à part dans la liste et dans les cibles',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'm', nom: 'Marchand', neutre: true));
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'r', nom: 'Rat', ca: 10));
        },
      );
      expect(find.byKey(const Key('partie-neutres')), findsOneWidget);
      double haut(String cle) => tester.getTopLeft(find.byKey(Key(cle))).dy;
      expect(haut('partie-neutres'), lessThan(haut('carte-m')));
      expect(haut('carte-m'), lessThan(haut('partie-creatures')));
      // Fenêtre de cibles : le marchand dans « Neutres », en gris.
      await tapDes(tester, 'attaque-0', cibleAuto: false);
      expect(ciblesProposees(), containsAll(['m', 'r']));
      final marchand = tester.widget<Text>(find.descendant(
          of: find.byKey(const Key('choix-cible-m')),
          matching: find.byType(Text)));
      expect(marchand.style!.color, OdvCouleurs.grey);
      expect(find.text('Neutres'), findsOneWidget);
      await tap(tester, find.byKey(const Key('annuler-cibles')));
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'MJ : pion mort barré, effets actifs, acteur gardé sur la carte',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.seance.ajouterCreature(
              c,
              const CreatureSeance(
                  id: 'rat', nom: 'Rat', pv: 0, pvMax: 4, creatureId: 'loup'));
          await mj.seance.ajouterCreature(
              c,
              const CreatureSeance(
                  id: 'loup',
                  nom: 'Loup',
                  pv: 9,
                  pvMax: 9,
                  creatureId: 'loup'));
          await mj.seance.poserBonus(
            c,
            BonusSeance(
              nom: 'Bénédiction',
              valeur: 2,
              portee: PorteeBonus.attaque,
              cibles: const ['loup'],
              auteur: 'mj',
              auteurNom: 'MJ',
              duree: DureeBonus.finCombat,
              seance: 1,
              date: DateTime(2026, 11, 21),
            ),
          );
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          final port = (await mj.ecouterCartes(c).first).last;
          await mj.modifierCarte(c, port.copie(diffusee: true));
          for (final id in ['rat', 'loup']) {
            await mj.placerPion(
              c,
              port,
              PionCarte(id: id, nom: id, personnage: false)
                  .deplace(id == 'rat' ? 0.2 : 0.7, 0.5),
            );
          }
        },
      );
      final port = x.base.cartes[x.campagne.id]!.values.single.carte;
      // Le MJ touche le loup : il agit ; puis il affiche la carte.
      await tap(tester, find.byKey(const Key('carte-loup')));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${port.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(Key('vue-carte-${port.id}')), findsOneWidget);
      // Croix rouge sur le rat mort, pas sur le loup.
      expect(find.byKey(const Key('pion-mort-rat')), findsOneWidget);
      expect(find.byKey(const Key('pion-mort-loup')), findsNothing);
      // Effet actif du loup à côté de son pion.
      expect(find.byKey(const Key('effets-pion-loup')), findsOneWidget);
      expect(find.byKey(const Key('effets-pion-rat')), findsNothing);
      // Le loup agit toujours : ses attaques restent dans les dés.
      expect(find.text('Loup'), findsWidgets);
      final choix = tester.widget<DropdownButtonFormField<String>>(
          find.byKey(const Key('acteur-mj')));
      expect(choix.initialValue, 'loup');
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      expect(find.byKey(const Key('attaque-0')), findsOneWidget);
      // Statistiques de la créature (26/11/2026) : le loup du bestiaire,
      // sans modificateurs, fait un test de FOR à +0.
      final groupeStats = find.byWidgetPredicate((w) =>
          w is ExpansionTile && '${w.key}'.contains('groupe-stats-creature'));
      await tester.dragUntilVisible(groupeStats,
          find.byKey(const Key('panneau-des')), const Offset(0, -200));
      await tester.pumpAndSettle();
      await deplier(tester, 'groupe-stats-creature',
          find.byKey(const Key('test-creature-FOR')));
      expect(find.textContaining('Statistiques à définir'), findsOneWidget);
      await tap(tester, find.byKey(const Key('test-creature-FOR')));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      final test = x.base.parties[x.campagne.id]!.jets.last;
      expect((test.libelle, test.auteurNom), ('Test de FOR', 'Loup'));
      // Choisir une autre créature dans les dés, sans quitter la carte :
      // liste regroupée par camp (26/11/2026).
      await tester.dragUntilVisible(find.byKey(const Key('acteur-mj')),
          find.byKey(const Key('panneau-des')), const Offset(0, 200));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('acteur-mj')));
      expect(find.byKey(const Key('groupe-acteur-Personnages')), findsWidgets);
      expect(find.byKey(const Key('groupe-acteur-Ennemis')), findsWidgets);
      await tap(tester, find.text('Rat').last);
      expect(
        tester
            .widget<DropdownButtonFormField<String>>(
                find.byKey(const Key('acteur-mj')))
            .initialValue,
        'rat',
      );
      expect(find.byKey(Key('vue-carte-${port.id}')), findsOneWidget);
      // Loup caché aux PJ : son pion reste pour le MJ, estompé.
      await tester.tap(find.byKey(const Key('carte-loup')),
          buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-creature-cachee')));
      final estompe = tester.widget<Opacity>(find
          .ancestor(
              of: find.byKey(const Key('pion-loup')),
              matching: find.byType(Opacity))
          .first);
      expect(estompe.opacity, lessThan(1));
      // Rat retiré de la partie : son pion disparaît de la carte.
      await tester.tap(find.byKey(const Key('carte-rat')),
          buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-creature-retirer')));
      expect(x.base.pions[x.campagne.id]![port.id]!.containsKey('rat'), false);
      expect(find.byKey(const Key('pion-rat')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : quantité des objets du butin', (tester) async {
      final fleches = Objet(nom: 'Flèche', quantite: 2);
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj').seance.ecrireButin(
              c,
              ButinSeance(id: 'b', nom: 'Coffre', objets: [fleches]),
            ),
      );
      final partie = x.base.parties[x.campagne.id]!;
      await tap(tester, find.byKey(const Key('carte-b')));
      await tap(tester, find.byKey(Key('plus-objet-butin-${fleches.id}')));
      expect(partie.butins['b']!.objets.single.quantite, 3);
      await tap(tester, find.byKey(Key('moins-objet-butin-${fleches.id}')));
      await tap(tester, find.byKey(Key('moins-objet-butin-${fleches.id}')));
      expect(partie.butins['b']!.objets.single.quantite, 1);
      // Au moins 1 : pour l'enlever, la corbeille.
      expect(
        tester
            .widget<IconButton>(
                find.byKey(Key('moins-objet-butin-${fleches.id}')))
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : prend l\'argent et les objets du butin', (tester) async {
      final brom = _brom();
      final epee = Objet(nom: 'Épée courte');
      final fleches = Objet(nom: 'Flèche', quantite: 5);
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [brom],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj').seance.ecrireButin(
              c,
              ButinSeance(
                id: 'b',
                nom: 'Coffre',
                or: 4,
                objets: [epee, fleches],
              ),
            ),
      );
      final partie = x.base.parties[x.campagne.id]!;
      await tap(tester, find.byKey(const Key('carte-b')));
      await tap(tester, find.byKey(Key('prendre-objet-${epee.id}')));
      // Curseur de quantité : 2 flèches sur 5.
      await tap(tester, find.byKey(Key('prendre-objet-${fleches.id}')));
      tester
          .widget<Slider>(find.byKey(const Key('butin-quantite')))
          .onChanged!(2);
      await tester.pump();
      await tap(tester, find.byKey(const Key('valider-quantite-butin')));
      expect(partie.butins['b']!.objets.single.quantite, 3);
      // Curseur d'argent : 3 or sur 4.
      await tap(tester, find.byKey(const Key('argent-du-butin')));
      tester.widget<Slider>(find.byKey(const Key('butin-or'))).onChanged!(3);
      await tester.pump();
      expect(find.text('3 / 4'), findsOneWidget);
      await tap(tester, find.byKey(const Key('valider-argent-butin')));
      expect(partie.butins['b']!.or, 1);
      expect(partie.jets.map((j) => j.libelle), contains(contains('3 or')));
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : reçoit un objet, prévenu sauf s\'il est discret',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final j2 = ServiceCampagnesMemoire(b, 'j2').seance;
          await j2.envoyerObjet(
            c,
            EnvoiObjet(
              destinataire: 'j1',
              auteur: 'j2',
              auteurNom: 'Aria',
              objet: Objet(nom: 'Corde'),
            ),
          );
          await j2.envoyerObjet(
            c,
            EnvoiObjet(
              destinataire: 'j1',
              auteur: 'j2',
              auteurNom: 'Aria',
              objet: Objet(nom: 'Dague cachée'),
              discret: true,
            ),
          );
        },
      );
      await tester.pumpAndSettle();
      expect(find.text('Aria t\'a envoyé : Corde'), findsOneWidget);
      expect(find.textContaining('Dague cachée'), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : envoie un objet non équipé à un autre PJ',
        (tester) async {
      final corde = Objet(nom: 'Corde');
      final epee = Objet(nom: 'Épée', equipe: true);
      final brom = _brom()..inventaire.addAll([corde, epee]);
      final x = await ouvrir(tester, 'j1', fiches: [brom]);
      await tap(tester, find.byKey(const Key('carte-j1')));
      await tap(tester, find.byKey(const Key('vue-inventaire')));
      await tap(tester, find.byKey(Key('menu-objet-${epee.id}')));
      expect(find.byKey(Key('envoyer-objet-${epee.id}')), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(Key('menu-objet-${corde.id}')));
      await tap(tester, find.byKey(Key('envoyer-objet-${corde.id}')));
      await tap(tester, find.byKey(const Key('envoi-discret')));
      await tap(tester, find.byKey(const Key('valider-envoi')));
      final envoi = x.base.parties[x.campagne.id]!.envois.single;
      expect(envoi.destinataire, 'j2');
      expect(envoi.discret, isTrue);
      expect(envoi.objet.nom, 'Corde');
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : ses compétences et ses sorts sont dans le panneau',
        (tester) async {
      final brom = _brom()..rangsVoies['brute'] = 1;
      final x = await ouvrir(tester, 'j1', fiches: [brom]);
      final panneau = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.byKey(const PageStorageKey('groupe-competences-exploration')),
        200,
        scrollable: panneau,
      );
      await deplier(
        tester,
        'groupe-competences',
        find.byKey(const Key('endurance-seance-0')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Moulinet : 2 PE'), findsOneWidget);
      await tap(tester, find.byKey(const Key('endurance-seance-0')));
      expect(
        x.base.parties[x.campagne.id]!.jets.last.libelle,
        'Moulinet (2 PE)',
      );
      await tap(tester, find.byKey(const Key('detail-competences')));
      expect(
          find.descendant(
              of: find.byType(Dialog),
              matching: find.text('Frappe tout autour.')),
          findsOneWidget);
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : sorts repliés en exploration, ouverts en combat',
        (tester) async {
      final pip = _brom()..rangsVoies['magie'] = 1;
      final x = await ouvrir(tester, 'j1', fiches: [pip]);
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const PageStorageKey('groupe-sorts-exploration')),
        200,
        scrollable: panneau,
      );
      // Exploration : replié (13/11/2026).
      expect(find.byKey(const Key('sort-seance-0')), findsNothing);
      await ServiceCampagnesMemoire(x.base, 'mj')
          .seance
          .demarrerCombat(x.campagne, ['j1', 'j2']);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('sort-seance-0')),
        200,
        scrollable: panneau,
      );
      expect(find.byKey(const Key('sort-seance-0')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : fenêtre « Gérer les favoris »', (tester) async {
      final brom = _brom()..rangsVoies['brute'] = 1;
      await ouvrir(tester, 'j1', fiches: [brom]);
      // Groupe Favoris toujours là, même vide, avec son bouton.
      expect(find.byKey(const PageStorageKey<String>('groupe-favoris')),
          findsOneWidget);
      expect(find.textContaining('Aucun favori'), findsOneWidget);
      await tap(tester, find.byKey(const Key('gerer-favoris')));
      expect(find.byKey(const Key('fenetre-favoris')), findsOneWidget);
      // Toutes les familles d'actions : compétence, statistique…
      await tap(tester, find.byKey(const Key('etoile-Moulinet')));
      await tester.scrollUntilVisible(
        find.byKey(const Key('etoile-stat:FOR')),
        100,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('fenetre-favoris')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(tester, find.byKey(const Key('etoile-stat:FOR')));
      Finder dansFenetre(String t) => find.descendant(
          of: find.byKey(const Key('fenetre-favoris')), matching: find.text(t));
      expect(dansFenetre('Favoris (2)'), findsOneWidget);
      // Toucher encore : retiré.
      await tap(tester, find.byKey(const Key('etoile-stat:FOR')));
      expect(dansFenetre('Favoris (1)'), findsOneWidget);
      await tap(tester, find.byTooltip('Fermer'));
      // Moulinet en tête, dans le groupe Favoris.
      expect(find.byKey(const Key('favori-endurance-0')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : compétences favorites en tête du panneau',
        (tester) async {
      final brom = _brom()..rangsVoies['brute'] = 1;
      await ouvrir(tester, 'j1', fiches: [brom]);
      final panneau = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.byKey(const PageStorageKey('groupe-competences-exploration')),
        200,
        scrollable: panneau,
      );
      await deplier(
        tester,
        'groupe-competences',
        find.byKey(const Key('endurance-seance-0')),
      );
      await tester.pumpAndSettle();
      // Plus d'appui long (12/11/2026) : rien ne change.
      await tester.longPress(find.byKey(const Key('endurance-seance-0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('aux favoris'), findsNothing);
      expect(find.byKey(const Key('endurance-seance-0')), findsOneWidget);
      // La fenêtre des favoris : Moulinet passe en tête.
      await tester.drag(
        find.byKey(const Key('panneau-des')),
        const Offset(0, 2000),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('gerer-favoris')));
      await tap(tester, find.byKey(const Key('etoile-Moulinet')));
      await tap(tester, find.byTooltip('Fermer'));
      // Les favoris restent aussi dans leur catégorie (4/12/2026).
      expect(find.byKey(const Key('endurance-seance-0')), findsOneWidget);
      // Le groupe Favoris est en haut du panneau.
      await tester.scrollUntilVisible(
        find.byKey(const Key('favori-endurance-0')),
        -200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('panneau-des')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const PageStorageKey<String>('groupe-favoris')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('favori-endurance-0')), findsOneWidget);
      // L'étoile du détail le retire des favoris.
      await tester.scrollUntilVisible(
        find.byKey(const Key('detail-competences')),
        200,
        scrollable: panneau,
      );
      await tap(tester, find.byKey(const Key('detail-competences')));
      final etoile = find.byIcon(Icons.star);
      expect(etoile, findsWidgets);
      await tap(tester, etoile.last);
      expect(find.byIcon(Icons.star), findsNothing);
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      // Moulinet est revenu parmi les compétences.
      expect(find.byKey(const Key('endurance-seance-0')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'PJ : avantage permanent en vert, situation cochée, résultat lisible, '
        'jet dans l\'historique', (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_pip()]);
      // CHAN : avantage permanent du gnome, annoncé sur le bouton.
      await tapDes(tester, 'test-seance-CHAN');
      final partie = x.base.parties[x.campagne.id]!;
      expect(partie.jets.last.detail, startsWith('Avantage (Chanceux)'));
      // Le résultat est en haut du panneau.
      await tester.drag(
          find.byKey(const Key('panneau-des')), const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('resultat-seance')), findsOneWidget);
      expect(find.byKey(const Key('resultat-total')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('resultat-total'))).data,
        '${partie.jets.last.total}',
      );
      expect(find.textContaining('CHAN +0 · avantage'), findsOneWidget);
      // Situation « en montagne » cochée : +2 au test de FOR.
      await tester.drag(
        find.byKey(const Key('panneau-des')),
        const Offset(0, 2000),
      );
      await tester.pumpAndSettle();
      await deplier(
        tester,
        'groupe-situations',
        find.byKey(const Key('bloc-situations')),
      );
      for (var i = 0;
          i < 30 &&
              find
                  .descendant(
                      of: find.byKey(const Key('panneau-des')),
                      matching: find.textContaining('en montagne'))
                  .hitTestable()
                  .evaluate()
                  .isEmpty;
          i++) {
        await tester.drag(
            find.byKey(const Key('panneau-des')), const Offset(0, -80));
        await tester.pumpAndSettle();
      }
      await tap(
          tester,
          find
              .descendant(
                  of: find.byKey(const Key('panneau-des')),
                  matching: find.textContaining('en montagne'))
              .first);
      await tapDes(tester, 'test-seance-FOR');
      expect(partie.jets.last.detail, contains('+2 (Chanceux)'));
      // Le jet de séance est dans l'historique du personnage.
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      final enregistre = tester
          .widget<SeanceScreen>(find.byType(SeanceScreen))
          .contexte
          .personnages
          .parId('brom')!;
      // Rattaché à la séance (regroupé dans l'historique).
      final jet = enregistre.historique
          .firstWhere((e) => e.message.startsWith('Test de CHAN : '));
      expect(jet.seance, endsWith('Séance 1'));
      // Fin de séance : plus rien n'y est rattaché.
      await tester.pumpWidget(const SizedBox());
      expect(Personnage.seancesEnCours, isEmpty);
    });

    testWidgets(
        'PJ : n\'importe quelle action en favori ; groupes selon le '
        'mode', (tester) async {
      await ouvrir(tester, 'j1', fiches: [_brom()]);
      // Exploration : statistiques ouvertes, combat replié.
      expect(find.byKey(const Key('test-seance-FOR')), findsOneWidget);
      expect(find.byKey(const Key('attaque-0')), findsNothing);
      // Le test de FOR en favori (fenêtre) : en tête.
      await tap(tester, find.byKey(const Key('gerer-favoris')));
      final fenetre = find
          .descendant(
            of: find.byKey(const Key('fenetre-favoris')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('etoile-stat:FOR')),
        100,
        scrollable: fenetre,
      );
      await tap(tester, find.byKey(const Key('etoile-stat:FOR')));
      // Une attaque aussi.
      final etoileAttaque = find.byWidgetPredicate((w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('etoile-att:'));
      await tester.scrollUntilVisible(etoileAttaque.first, -100,
          scrollable: fenetre);
      await tap(tester, etoileAttaque.first);
      await tap(tester, find.byTooltip('Fermer'));
      // Les favoris restent aussi dans leur catégorie.
      expect(find.byKey(const Key('test-seance-FOR')), findsOneWidget);
      expect(find.byKey(const Key('favori-stat-0')), findsOneWidget);
      expect(find.byKey(const Key('favori-attaque-0')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : lieu, combat et montée notés dans le récapitulatif',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          for (final n in ['Aigle', 'Aigle 2', 'Loup']) {
            await mj.ajouterCreature(
                c, CreatureSeance(id: '', nom: n, initiative: 5));
          }
          // Le familier d'un joueur n'est pas un adversaire.
          await mj.ajouterCreature(
            c,
            const CreatureSeance(
              id: '',
              nom: 'Corbeau',
              initiative: 5,
              proprietaire: 'j1',
            ),
          );
        },
      );
      Future<void> lieu(String texte) async {
        await tap(tester, find.byKey(const Key('modifier-lieu')));
        await tester.enterText(find.byKey(const Key('champ-lieu')), texte);
        await tester.pump();
        await tap(tester, find.byKey(const Key('valider-lieu')));
      }

      await lieu('Taverne');
      await lieu('Forêt enchantée');
      await tap(tester, find.byKey(const Key('basculer-mode')));
      await tap(tester, find.byKey(const Key('basculer-mode')));
      final recap = x.base.recaps[x.campagne.id]![1]!;
      final lignes = recap.split('\n');
      expect(lignes, hasLength(4));
      expect(lignes[0], matches(RegExp(r'^- \d\d:\d\d · Lieu : Taverne$')));
      // Ancien et nouveau lieu (12/11/2026).
      expect(lignes[1], endsWith('· Lieu : Taverne → Forêt enchantée'));
      // Heure de début, adversaires regroupés, sans le familier.
      expect(
        lignes[2],
        matches(RegExp(r'· Début du combat à \d\d:\d\d : 2 Aigles, Loup$')),
      );
      // Heure de fin et durée.
      expect(lignes[3],
          matches(RegExp(r'· Fin du combat à \d\d:\d\d \(\d+ min\)$')));
      // Changements de lieu aussi dans les logs, pour tous (21/11/2026).
      final lieux = [
        for (final j in x.base.parties[x.campagne.id]!.jets)
          if (j.genre == GenreJet.lieu) j,
      ];
      expect([for (final j in lieux) j.libelle],
          ['Lieu : Taverne', 'Lieu : Taverne → Forêt enchantée']);
      expect(lieux.first.auteurNom, 'MJ');
      expect(lieux.first.lecteurs, containsAll(['mj', 'j1', 'j2']));
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('logs : sections par combat et exploration, repliables',
        (tester) async {
      JetSeance jet(String libelle, ModeJeu mode) => JetSeance(
            auteur: 'mj',
            auteurNom: 'MJ',
            libelle: libelle,
            detail: '3 +1',
            total: 4,
            date: DateTime.now(),
            seance: 1,
            lecteurs: const ['mj', 'j1', 'j2'],
            mode: mode,
          );
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final s = ServiceCampagnesMemoire(b, 'mj').seance;
          for (final (l, m) in [
            ('Jet A', ModeJeu.exploration),
            ('Jet B', ModeJeu.combat),
            ('Jet C', ModeJeu.combat),
            ('Jet D', ModeJeu.exploration),
          ]) {
            await s.lancer(c, jet(l, m));
          }
        },
      );
      final ids = {
        for (final j in x.base.parties[x.campagne.id]!.jets) j.libelle: j.id,
      };
      await tap(tester, find.byKey(const Key('onglet-historique')));
      // Plus récente ouverte (exploration 2), les autres repliées.
      expect(find.byKey(const Key('logs-exploration-2')), findsOneWidget);
      expect(find.byKey(const Key('logs-combat-1')), findsOneWidget);
      expect(find.byKey(const Key('logs-exploration-1')), findsOneWidget);
      expect(find.byKey(Key('jet-${ids['Jet D']}')), findsOneWidget);
      expect(find.byKey(Key('jet-${ids['Jet B']}')), findsNothing);
      expect(find.textContaining('Combat 1 · 2 lignes'), findsOneWidget);
      // Ouvrir le combat pour revoir un jet plus ancien.
      await tap(tester, find.byKey(const Key('logs-combat-1')));
      expect(find.byKey(Key('jet-${ids['Jet B']}')), findsOneWidget);
      expect(find.byKey(Key('jet-${ids['Jet C']}')), findsOneWidget);
      // Replier la plus récente.
      await tap(tester, find.byKey(const Key('logs-exploration-2')));
      expect(find.byKey(Key('jet-${ids['Jet D']}')), findsNothing);
      // Tout déplier.
      await tap(tester, find.byKey(const Key('logs-tout')));
      for (final id in ids.values) {
        expect(find.byKey(Key('jet-$id')), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : combat avec embuscade, embusqués en tête',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .ajouterCreature(
                c,
                const CreatureSeance(
                    id: 'r', nom: 'Rat', initiative: 1, cachee: true)),
      );
      await tap(tester, find.byKey(const Key('combat-embuscade')));
      // Rien de coché : on ne peut pas démarrer.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('demarrer-embuscade')))
            .onPressed,
        isNull,
      );
      await tap(tester, find.byKey(const Key('embusque-r')));
      await tap(tester, find.byKey(const Key('demarrer-embuscade')));
      final etat = x.base.parties[x.campagne.id]!.etat;
      expect(etat.enCombat, isTrue);
      expect(etat.embusques, ['r']);
      // Le rat, moins rapide, joue quand même en premier.
      expect(etat.actif, 'r');
      expect(etat.ordre.first, isNot('r'));
      expect(find.byKey(const Key('embuscade-en-cours')), findsOneWidget);
      double haut(String cle) => tester.getTopLeft(find.byKey(Key(cle))).dy;
      expect(haut('carte-r'), lessThan(haut('carte-j1')));
      // Notes de séance : le combat commence sur une embuscade (26/11/2026).
      expect(x.base.recaps[x.campagne.id]![1]!,
          contains(', sur une embuscade (Rat) : Rat'));
      // Le rat embusqué, caché, est révélé aux PJ.
      expect(x.base.parties[x.campagne.id]!.creatures['r']!.cachee, isFalse);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : crayon de visibilité sur les cartes, créatures, butins',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        taille: const Size(1800, 1000),
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.seance
              .ajouterCreature(c, const CreatureSeance(id: 'r', nom: 'Rat'));
          await mj.seance
              .ecrireButin(c, const ButinSeance(id: 'b', nom: 'Coffre'));
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      final plan = x.base.cartes[x.campagne.id]!.values.single.carte;
      await tap(tester, find.byKey(const Key('editer-carte-r')));
      await tap(tester, find.byKey(const Key('menu-creature-cachee')));
      expect(partie.creatures['r']!.cachee, isTrue);
      await tap(tester, find.byKey(const Key('editer-carte-b')));
      await tap(tester, find.byKey(const Key('menu-butin-cache')));
      expect(partie.butins['b']!.cache, isTrue);
      await tap(tester, find.byKey(const Key('editer-carte-b')));
      await tap(tester, find.byKey(const Key('menu-butin-visible')));
      expect(partie.butins['b']!.cache, isFalse);
      await tap(tester, find.byKey(Key('editer-carte-plan-${plan.id}')));
      await tap(tester, find.byKey(const Key('menu-plan-visible')));
      expect(x.base.cartes[x.campagne.id]![plan.id]!.carte.diffusee, isTrue);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : pas de crayon de visibilité', (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .ajouterCreature(c, const CreatureSeance(id: 'r', nom: 'Rat')),
      );
      expect(find.byKey(const Key('editer-carte-r')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : clic droit sur une créature, visibilité et camp',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .ajouterCreature(c, const CreatureSeance(id: 'r', nom: 'Rat')),
      );
      CreatureSeance rat() => x.base.parties[x.campagne.id]!.creatures['r']!;
      await tester.tap(find.byKey(const Key('carte-r')),
          buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-creature-cachee')));
      expect(rat().cachee, isTrue);
      await tester.tap(find.byKey(const Key('carte-r')),
          buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-creature-nom')));
      expect((rat().cachee, rat().nomCache), (false, true));
      // Appui long (téléphone) : même menu.
      await tester.longPress(find.byKey(const Key('carte-r')));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-creature-neutre')));
      expect(rat().neutre, isTrue);
      await tester.longPress(find.byKey(const Key('carte-r')));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-creature-retirer')));
      expect(
          x.base.parties[x.campagne.id]!.creatures.containsKey('r'), isFalse);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ en combat, hors de son tour : attaques bloquées',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .demarrerCombat(c, ['j2', 'j1']),
      );
      expect(find.byKey(const Key('hors-tour')), findsOneWidget);
      final attaque =
          tester.widget<InputChip>(find.byKey(const Key('attaque-0')));
      expect(attaque.onPressed, isNull);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ en combat, à son tour : attaques possibles',
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .demarrerCombat(c, ['j1', 'j2']),
      );
      expect(find.byKey(const Key('hors-tour')), findsNothing);
      final attaque =
          tester.widget<InputChip>(find.byKey(const Key('attaque-0')));
      expect(attaque.onPressed, isNotNull);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ en combat : une action par tour, les dégâts restent',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'l', nom: 'Loup', ca: 14));
          await mj.demarrerCombat(c, ['j1', 'l']);
        },
      );
      expect(find.text('Actions restantes ce tour : 1'), findsOneWidget);
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      await tapDes(tester, 'attaque-0');
      final partie = x.base.parties[x.campagne.id]!;
      expect(partie.jets.last.action, isTrue);
      expect(find.byKey(const Key('actions-restantes')), findsOneWidget);
      expect(find.textContaining("Plus d'action ce tour"), findsOneWidget);
      expect(
        tester.widget<InputChip>(find.byKey(const Key('attaque-0'))).onPressed,
        isNull,
      );
      final degats = tester.widget<InputChip>(find
          .ancestor(
            of: find.textContaining('Dégâts · '),
            matching: find.byType(InputChip),
          )
          .first);
      expect(degats.onPressed, isNotNull);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('créature morte : un crâne sur sa carte', (tester) async {
      await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'mort', nom: 'Rat', pv: 0, pvMax: 4));
          await mj.ajouterCreature(
              c, const CreatureSeance(id: 'vif', nom: 'Loup', pv: 3, pvMax: 8));
        },
      );
      expect(find.byKey(const Key('mort-carte-mort')), findsOneWidget);
      expect(find.byKey(const Key('mort-carte-vif')), findsNothing);
    });

    testWidgets('fiche en campagne : objets ni modifiés ni supprimés',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final personnages = PersonnagesController(
        EnMemoirePersonnageRepository(
            [_brom()..inventaire.add(Objet(nom: 'Corde'))]),
      )..objetsFiges = (_) => true;
      await personnages.charger();
      await tester.pumpWidget(MaterialApp(
        home: FicheScreen(
          personnageId: 'brom',
          referentiel: _referentiel,
          controller: personnages,
        ),
      ));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Inventaire').first);
      final menu = find.byWidgetPredicate((w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('menu-objet-'));
      await tap(tester, menu.first);
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Supprimer'), findsNothing);
      expect(find.text('Quantité −1'), findsOneWidget);
    });

    testWidgets('PJ renommé pendant la séance : nom à jour pour tous',
        (tester) async {
      final x = await ouvrir(tester, 'j1', fiches: [_brom()]);
      final personnages = tester
          .widget<SeanceScreen>(find.byType(SeanceScreen))
          .contexte
          .personnages;
      final brom = personnages.parId('brom')!..nom = 'Brom le Brave';
      await personnages.sauvegarder(brom);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
      expect(
          x.base.membres[x.campagne.id]!['j1']!.personnageNom, 'Brom le Brave');
      expect(find.text('Brom le Brave'), findsWidgets);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : diffuse une carte de la campagne pendant la séance',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        taille: const Size(1800, 1000),
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj').ajouterCarte(
          c,
          nom: 'Port',
          image: _imageCarte,
          largeur: 40,
          hauteur: 30,
        ),
      );
      final carte = x.base.cartes[x.campagne.id]!.values.single.carte;
      bool diffusee() =>
          x.base.cartes[x.campagne.id]![carte.id]!.carte.diffusee;
      await tap(tester, find.byKey(const Key('seance-cartes')));
      expect(find.byKey(Key('ligne-carte-${carte.id}')), findsOneWidget);
      // Pas encore diffusée : dans la liste du MJ, signalée (22/11/2026).
      expect(find.byKey(Key('carte-plan-${carte.id}')), findsOneWidget);
      expect(find.text('Cachée aux PJ'), findsOneWidget);
      await tap(tester, find.byKey(Key('diffuser-${carte.id}')));
      expect(diffusee(), isTrue);
      expect(find.text('Cachée aux PJ'), findsNothing);
      // Appui long sur la carte de la liste : la cacher, puis la montrer.
      await tester.longPress(find.byKey(Key('carte-plan-${carte.id}')));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-plan-cachee')));
      expect(diffusee(), isFalse);
      await tester.longPress(find.byKey(Key('carte-plan-${carte.id}')));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-plan-visible')));
      expect(diffusee(), isTrue);
      // Visible par certains PJ (4/12/2026) : cases à cocher.
      await tester.longPress(find.byKey(Key('carte-plan-${carte.id}')));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('menu-plan-certains')));
      await tap(tester, find.byKey(const Key('voir-carte-j2')));
      await tap(tester, find.byKey(const Key('valider-voir-carte')));
      final enLigne = x.base.cartes[x.campagne.id]![carte.id]!.carte;
      expect(enLigne.diffusee, isFalse);
      expect(enLigne.visiblePour, ['j2']);
      expect(find.text('Visible uniquement par aria'), findsOneWidget);
      expect(find.text('Cachée aux PJ'), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets("PJ : voit la carte que le MJ ne montre qu'à lui (4/12/2026)",
        (tester) async {
      await ouvrir(
        tester,
        'j1',
        taille: const Size(1800, 1000),
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          final carte = (await mj.ecouterCartes(c).first).single;
          await mj.modifierCarte(c, carte.copie(visiblePour: const ['j1']));
        },
      );
      expect(find.text('Port'), findsOneWidget);
      expect(find.text('Visible uniquement par brom'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'carte (4/12/2026) : brouillard opaque pour les PJ, créatures '
        'dessous cachées, marqueurs, endroit pointé 5 secondes',
        (tester) async {
      late CarteCampagne port;
      final x = await ouvrir(
        tester,
        'j1',
        taille: const Size(1800, 1000),
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          for (final (id, cachee) in [('loup', false), ('rat', false)]) {
            await mj.seance.ajouterCreature(
                c, CreatureSeance(id: id, nom: id, cachee: cachee));
          }
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          port = (await mj.ecouterCartes(c).first).last;
          // Le loup (à droite) est sous le brouillard, pas le rat.
          final loup = GrilleCarte(port).caseDe(0.7, 0.5);
          await mj.modifierCarte(
              c, port.copie(diffusee: true, brouillard: {loup}));
          port = (await mj.ecouterCartes(c).first).last;
          for (final id in ['rat', 'loup']) {
            await mj.placerPion(
              c,
              port,
              PionCarte(id: id, nom: id, personnage: false)
                  .deplace(id == 'rat' ? 0.2 : 0.7, 0.5),
            );
          }
          await mj.placerMarqueur(c, port,
              const MarqueurCarte(id: '', type: TypeMarqueur.feu, x: 0.3));
        },
      );
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${port.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pion-rat')), findsOneWidget);
      expect(find.byKey(const Key('pion-loup')), findsNothing);
      final brouillard = tester
          .widget<CustomPaint>(find.byKey(const Key('brouillard-carte')))
          .painter! as PeintreBrouillard;
      expect(brouillard.opaque, isTrue);
      final marqueur = x.base.marqueurs[x.campagne.id]![port.id]!.values.single;
      expect(find.byKey(Key('marqueur-${marqueur.id}')), findsOneWidget);
      // Pas de réglages pour un PJ.
      expect(find.byKey(const Key('reglages-carte')), findsNothing);
      // Appui long : l'endroit est montré à tous, avec le nom du personnage.
      await tester.longPress(find.byKey(const Key('zone-carte')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('signal-j1')), findsOneWidget);
      expect(x.base.signaux[x.campagne.id]![port.id]!['j1']!.nom, 'brom');
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('signal-j1')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'carte (4/12/2026) : réglages du MJ à côté de la carte, '
        'brouillard et marqueurs', (tester) async {
      late CarteCampagne port;
      final x = await ouvrir(
        tester,
        'mj',
        taille: const Size(1800, 2000),
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          port = (await mj.ecouterCartes(c).first).last;
        },
      );
      CarteCampagne enLigne() => x.base.cartes[x.campagne.id]![port.id]!.carte;
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${port.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      // Écran large : le panneau est toujours à côté de la carte, sans
      // bouton pour l'ouvrir ni le fermer (4/12/2026).
      expect(find.byKey(const Key('reglages-carte')), findsNothing);
      expect(find.byKey(const Key('panneau-reglages')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('panneau-reglages'))).dx,
        greaterThanOrEqualTo(
            tester.getTopRight(find.byKey(Key('vue-carte-${port.id}'))).dx),
      );
      // Tout couvrir, puis tout découvrir. Enregistré 3 s après la dernière
      // modification (6/12/2026), pas à chaque case.
      await tap(tester, find.byKey(const Key('brouillard-tout')));
      expect(enLigne().brouillard, isEmpty);
      expect(find.byKey(const Key('brouillard-en-attente')), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(enLigne().brouillard, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(enLigne().brouillard.length, GrilleCarte(port).total);
      expect(find.byKey(const Key('brouillard-en-attente')), findsNothing);
      // Le MJ voit dessous (brouillard voilé).
      expect(
        (tester
                .widget<CustomPaint>(find.byKey(const Key('brouillard-carte')))
                .painter! as PeintreBrouillard)
            .opaque,
        isFalse,
      );
      await tap(tester, find.byKey(const Key('brouillard-rien')));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(enLigne().brouillard, isEmpty);
      // Pinceau : toucher une case la cache ; plusieurs touches rapprochées,
      // un seul enregistrement à la fin.
      await tap(tester, find.byKey(const Key('brouillard-pinceau')));
      final centre = tester.getCenter(find.byKey(const Key('zone-carte')));
      await tester.tapAt(centre);
      await tester.pump(const Duration(seconds: 2));
      await tester.tapAt(centre + const Offset(60, 0));
      await tester.pump(const Duration(seconds: 2));
      expect(enLigne().brouillard, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(enLigne().brouillard.length, 2);
      // Marqueur : posé au centre.
      await tap(tester, find.byKey(const Key('ajouter-marqueur-fumee')));
      expect(x.base.marqueurs[x.campagne.id]![port.id]!.length, 1);
      expect(find.byKey(const Key('panneau-preparees')), findsOneWidget);
      // Les réglages se cachent (5/12/2026) et se rouvrent au bouton.
      await tap(tester, find.byKey(const Key('fermer-reglages')));
      expect(find.byKey(const Key('panneau-reglages')), findsNothing);
      // Bouton « Réglages » à droite de la carte, du style des pions.
      expect(
          tester.getCenter(find.byKey(const Key('reglages-carte'))).dx,
          greaterThan(
              tester.getCenter(find.byKey(Key('vue-carte-${port.id}'))).dx));
      expect(find.text('Réglages'), findsOneWidget);
      await tap(tester, find.byKey(const Key('reglages-carte')));
      expect(find.byKey(const Key('panneau-reglages')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : grille d\'échelle de la carte, réglée à droite',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        taille: const Size(1800, 1000),
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj').ajouterCarte(c,
            nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30),
      );
      final carte = x.base.cartes[x.campagne.id]!.values.single.carte;
      CarteCampagne enLigne() => x.base.cartes[x.campagne.id]![carte.id]!.carte;
      // Carte cachée aux PJ : le MJ peut quand même l'ouvrir et la régler.
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${carte.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      // Réglages toujours affichés à droite (4/12/2026).
      expect(find.byKey(const Key('panneau-grille')), findsOneWidget);
      // Cachée aux PJ, mais réglable (22/11/2026) : le MJ la voit tant que
      // les réglages sont affichés.
      expect(enLigne().grille, isFalse);
      expect(find.byKey(const Key('grille-carte')), findsOneWidget);
      // Curseur : plus de cases (enregistré en fin de glissement).
      final curseur =
          tester.widget<Slider>(find.byKey(const Key('grille-curseur')));
      expect(curseur.onChanged, isNotNull);
      curseur.onChanged!(30);
      curseur.onChangeEnd!(30);
      await tester.pumpAndSettle();
      expect(enLigne().colonnes, 30);
      expect(find.textContaining('30 cases sur la largeur'), findsOneWidget);
      // Épaisseur des traits.
      final epaisseur =
          tester.widget<Slider>(find.byKey(const Key('grille-epaisseur')));
      epaisseur.onChanged!(4);
      epaisseur.onChangeEnd!(4);
      await tester.pumpAndSettle();
      expect(enLigne().epaisseur, 4);
      final peintre = tester
          .widget<CustomPaint>(find.byKey(const Key('grille-carte')))
          .painter! as PeintreGrille;
      expect((peintre.colonnes, peintre.epaisseur), (30, 4));
      // Décalage horizontal et vertical (26/11/2026).
      for (final (cle, v) in [
        ('grille-decalage-x', 40),
        ('grille-decalage-y', 75)
      ]) {
        final s = tester.widget<Slider>(find.byKey(Key(cle)));
        s.onChanged!(v.toDouble());
        s.onChangeEnd!(v.toDouble());
        await tester.pumpAndSettle();
      }
      expect((enLigne().decalageX, enLigne().decalageY), (40, 75));
      final decale = tester
          .widget<CustomPaint>(find.byKey(const Key('grille-carte')))
          .painter! as PeintreGrille;
      expect((decale.decalageX, decale.decalageY), (40, 75));
      // Visible des PJ.
      await tap(tester, find.byKey(const Key('grille-affichee')));
      expect(enLigne().grille, isTrue);
      expect(find.byKey(const Key('grille-carte')), findsOneWidget);
      expect(find.text('Grille : 30 cases'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    test('grille : bornes et sauvegarde', () {
      final c = CarteCampagne(
        id: 'c',
        nom: 'Port',
        largeur: 40,
        hauteur: 30,
        octets: 10,
        ajouteeLe: DateTime(2026),
      );
      expect((c.grille, c.colonnes), (false, 20));
      expect(c.copie(colonnes: 500).colonnes, CarteCampagne.colonnesMax);
      expect(c.copie(colonnes: 1).colonnes, 2);
      expect(c.copie(epaisseur: 99).epaisseur, CarteCampagne.epaisseurMax);
      // Décalage de la grille (26/11/2026), en % d'une case.
      expect((c.decalageX, c.decalageY), (0, 0));
      expect(c.copie(decalageX: 150).decalageX, CarteCampagne.decalageMax);
      expect(c.copie(decalageY: -3).decalageY, 0);
      final decalee = CarteCampagne.depuisJson(
          'c', c.copie(decalageX: 25, decalageY: 60).versJson());
      expect((decalee.decalageX, decalee.decalageY), (25, 60));
      final relue = CarteCampagne.depuisJson(
          'c', c.copie(grille: true, colonnes: 2, epaisseur: 3).versJson());
      expect((relue.grille, relue.colonnes, relue.epaisseur), (true, 2, 3));
    });

    testWidgets('PJ : voit la carte diffusée et l\'ouvre au centre',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.ajouterCarte(c,
              nom: 'Secret', image: _imageCarte, largeur: 40, hauteur: 30);
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          final port = (await mj.ecouterCartes(c).first).last;
          await mj.modifierCarte(c, port.copie(diffusee: true));
        },
      );
      final cartes = x.base.cartes[x.campagne.id]!.values.map((e) => e.carte);
      final port = cartes.firstWhere((c) => c.nom == 'Port');
      final secret = cartes.firstWhere((c) => c.nom == 'Secret');
      expect(find.byKey(Key('carte-plan-${secret.id}')), findsNothing);
      // Pas d'onglet de gestion pour un joueur.
      expect(find.byKey(const Key('seance-cartes')), findsNothing);
      // En haut, dans le bloc « Cartes », au-dessus des personnages.
      final y = tester.getRect(find.byKey(Key('carte-plan-${port.id}')));
      expect(
          y.top,
          greaterThanOrEqualTo(
              tester.getRect(find.byKey(const Key('partie-cartes'))).bottom));
      expect(
          y.bottom,
          lessThan(
              tester.getRect(find.byKey(const Key('partie-personnages'))).top));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${port.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(Key('vue-carte-${port.id}')), findsOneWidget);
      // Carte affichée : les dés du personnage restent à droite (20/11/2026).
      expect(find.byKey(const Key('onglet-des')), findsOneWidget);
      expect(find.byKey(const Key('panneau-des')), findsOneWidget);
      // Le MJ la retire : elle disparaît, la vue revient aux notes.
      await ServiceCampagnesMemoire(x.base, 'mj')
          .modifierCarte(x.campagne, port.copie(diffusee: false));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('carte-plan-${port.id}')), findsNothing);
      expect(find.byKey(Key('vue-carte-${port.id}')), findsNothing);
      expect(find.byKey(const Key('onglet-des')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    test('pions des cartes : permissions du MJ et des PJ', () async {
      final p = await _partie();
      final mj = ServiceCampagnesMemoire(p.base, 'mj');
      final j1 = ServiceCampagnesMemoire(p.base, 'j1');
      await mj.ajouterCarte(p.campagne,
          nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
      var carte = (await mj.ecouterCartes(p.campagne).first).single;
      const brom = PionCarte(
          id: 'j1',
          nom: 'Brom',
          personnage: true,
          proprietaire: 'j1',
          allie: true);
      const aria = PionCarte(
          id: 'j2',
          nom: 'Aria',
          personnage: true,
          proprietaire: 'j2',
          allie: true);
      const rat = PionCarte(id: 'rat', nom: 'Rat', personnage: false);
      Future<bool> essai(Future<void> Function() f) async {
        try {
          await f();
          return true;
        } on ErreurCampagne {
          return false;
        }
      }

      // Carte pas diffusée : rien pour les PJ.
      expect(await essai(() => j1.placerPion(p.campagne, carte, brom)), false);
      carte = carte.copie(diffusee: true);
      await mj.modifierCarte(p.campagne, carte);
      // Par défaut : son propre pion seulement.
      expect(await essai(() => j1.placerPion(p.campagne, carte, brom)), true);
      expect(await essai(() => j1.placerPion(p.campagne, carte, aria)), false);
      expect(await essai(() => j1.placerPion(p.campagne, carte, rat)), false);
      // Le MJ gère tout.
      expect(await essai(() => mj.placerPion(p.campagne, carte, rat)), true);
      expect(await essai(() => mj.placerPion(p.campagne, carte, aria)), true);
      expect(await essai(() => j1.retirerPion(p.campagne, carte, rat)), false);
      // Pions des alliés permis : Aria, mais toujours pas le rat.
      p.base.campagnes[p.campagne.id] = p.base.campagnes[p.campagne.id]!.copie(
          parametres: const ParametresCampagne(pjGerentPionsAllies: true));
      expect(
          await essai(
              () => j1.placerPion(p.campagne, carte, aria.deplace(0.2, 0.3))),
          true);
      expect(await essai(() => j1.retirerPion(p.campagne, carte, rat)), false);
      // Son propre pion interdit.
      p.base.campagnes[p.campagne.id] = p.base.campagnes[p.campagne.id]!
          .copie(parametres: const ParametresCampagne(pjGerentLeurPion: false));
      expect(await essai(() => j1.retirerPion(p.campagne, carte, brom)), false);
      final pions = await j1.ecouterPions(p.campagne, carte).first;
      expect({for (final x in pions) x.id}, {'j1', 'j2', 'rat'});
      expect(pions.firstWhere((x) => x.id == 'j2').x, 0.2);
      // Carte supprimée : ses pions aussi.
      await mj.supprimerCarte(p.campagne, carte);
      expect(p.base.pions[p.campagne.id]?[carte.id], isNull);
      // Sauvegarde.
      // Contour selon le camp (21/11/2026).
      expect(couleurCampPion(brom), OdvCouleurs.green);
      expect(couleurCampPion(rat), OdvCouleurs.red);
      expect(
          couleurCampPion(const PionCarte(
              id: 'm', nom: 'Marchand', personnage: false, neutre: true)),
          OdvCouleurs.grey);
      expect(
          couleurCampPion(const PionCarte(
              id: 'e', nom: 'Écuyer', personnage: false, allie: true)),
          OdvCouleurs.green);
      final relu = PionCarte.depuisJson('j1', brom.deplace(2, -1).versJson());
      expect((relu.x, relu.y, relu.personnage, relu.allie),
          (1.0, 0.0, true, true));
    });

    testWidgets(
        'cartes : réglages et pions à placer cachés par défaut '
        '(paramètre, 5/12/2026)', (tester) async {
      expect(const ParametresCampagne().panneauxCarteVisibles, isTrue);
      expect(
          ParametresCampagne.depuisJson(
                  const ParametresCampagne(panneauxCarteVisibles: false)
                      .versJson())
              .panneauxCarteVisibles,
          isFalse);
      late CarteCampagne port;
      await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.modifier(c.copie(
              parametres: c.parametres.copie(panneauxCarteVisibles: false)));
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          port = (await mj.ecouterCartes(c).first).last;
          await mj.modifierCarte(c, port.copie(diffusee: true));
        },
      );
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${port.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('panneau-pions')), findsNothing);
      await tap(tester, find.byKey(const Key('ajouter-pion')));
      expect(find.byKey(const Key('panneau-pions')), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : pose, déplace et retire son pion sur la carte',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.seance.ajouterCreature(
              c, const CreatureSeance(id: 'rat', nom: 'Rat', famille: 'Bêtes'));
          await mj.ajouterCarte(c,
              nom: 'Port', image: _imageCarte, largeur: 40, hauteur: 30);
          final port = (await mj.ecouterCartes(c).first).last;
          await mj.modifierCarte(c, port.copie(diffusee: true));
        },
      );
      final port = x.base.cartes[x.campagne.id]!.values.single.carte;
      await tester.runAsync(() async {
        await tester.tap(find.byKey(Key('carte-plan-${port.id}')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      // Pions à placer à gauche de la carte (5/12/2026) : seulement son
      // personnage, ni Aria, ni le rat.
      expect(find.byKey(const Key('panneau-pions')), findsOneWidget);
      expect(find.byKey(const Key('ajouter-pion')), findsNothing);
      expect(find.byKey(const Key('pion-a-placer-j1')), findsOneWidget);
      expect(find.byKey(const Key('pion-a-placer-j2')), findsNothing);
      expect(find.byKey(const Key('pion-a-placer-rat')), findsNothing);
      // Caché, puis rouvert au bouton « Pion ».
      await tap(tester, find.byKey(const Key('fermer-pions')));
      expect(find.byKey(const Key('panneau-pions')), findsNothing);
      // Le bouton qui les rouvre est à gauche de la carte (5/12/2026).
      final vue = find.byKey(Key('vue-carte-${port.id}'));
      expect(tester.getCenter(find.byKey(const Key('ajouter-pion'))).dx,
          lessThan(tester.getCenter(vue).dx));
      await tap(tester, find.byKey(const Key('ajouter-pion')));
      expect(find.byKey(const Key('panneau-pions')), findsOneWidget);
      // Glissé sur la carte : posé là où on le lâche.
      final depart =
          tester.getCenter(find.byKey(const Key('pion-a-placer-j1')));
      final arrivee = tester.getTopLeft(find.byKey(const Key('zone-carte'))) +
          const Offset(10, 10);
      final geste = await tester.startGesture(depart);
      await tester.pump(const Duration(milliseconds: 50));
      await geste.moveTo(depart + const Offset(40, 0));
      await tester.pump();
      await geste.moveTo(arrivee);
      await tester.pump();
      await geste.up();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pion-j1')), findsOneWidget);
      final pose = x.base.pions[x.campagne.id]![port.id]!['j1']!;
      expect([pose.x, pose.y], everyElement(lessThan(0.2)));
      expect(find.text('Tous tes pions sont sur la carte.'), findsOneWidget);
      // Remis au centre pour la suite.
      await ServiceCampagnesMemoire(x.base, 'j1')
          .placerPion(x.campagne, port, pose.deplace(0.5, 0.5));
      await tester.pumpAndSettle();
      // Son personnage (6/12/2026) : race et classe cerclées d'orange, plus
      // d'anneau autour de tout ; celui d'un allié : vert.
      expect(
          tester
              .widget<AvatarClasse>(find.byKey(const Key('contour-pion-j1')))
              .contour,
          OdvCouleurs.accent);
      await ServiceCampagnesMemoire(x.base, 'mj').placerPion(
          x.campagne,
          port,
          const PionCarte(
              id: 'j2',
              nom: 'aria',
              personnage: true,
              proprietaire: 'j2',
              allie: true));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<AvatarClasse>(find.byKey(const Key('contour-pion-j2')))
              .contour,
          OdvCouleurs.green);
      await ServiceCampagnesMemoire(x.base, 'mj').retirerPion(x.campagne, port,
          const PionCarte(id: 'j2', nom: 'aria', personnage: true));
      await tester.pumpAndSettle();
      // Nom au-dessus de l'icône : celui du personnage dans la séance.
      final seance = tester.widget<VueCarte>(find.byType(VueCarte)).seance!;
      expect(
        find.descendant(
            of: find.byKey(const Key('pion-j1')),
            matching: find.text(
                seance.joueurs.firstWhere((m) => m.uid == 'j1').personnageNom)),
        findsOneWidget,
      );
      final pions = x.base.pions[x.campagne.id]![port.id]!;
      expect(pions['j1']!.x, 0.5);
      // Le nom ne déplace pas le pion, seul le cercle (6/12/2026).
      await tester.drag(
          find.byKey(const Key('nom-pion-j1')), const Offset(60, 40),
          warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(pions['j1']!.x, 0.5);
      await tester.drag(
          find.byKey(const Key('cercle-pion-j1')), const Offset(60, 40));
      await tester.pumpAndSettle();
      expect(pions['j1']!.x, greaterThan(0.5));
      expect(pions['j1']!.y, greaterThan(0.5));
      // Le pion du rat, posé par le MJ : visible, mais pas gérable.
      await ServiceCampagnesMemoire(x.base, 'mj').placerPion(
          x.campagne,
          port,
          const PionCarte(
              id: 'rat',
              nom: 'Ancien nom',
              personnage: false,
              famille: 'Bêtes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pion-rat')), findsOneWidget);
      // Nom de la séance (à jour), en entier sur plusieurs lignes.
      final nom = tester.widget<Text>(find.byKey(const Key('nom-pion-rat')));
      expect(nom.data, 'Rat');
      expect((nom.maxLines, nom.overflow), (null, null));
      await tester.tap(find.byKey(const Key('pion-rat')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('retirer-pion-rat')), findsNothing);
      // Retirer le sien.
      await tester.tap(find.byKey(const Key('pion-j1')));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('retirer-pion-j1')));
      expect(pions.containsKey('j1'), isFalse);
      expect(find.byKey(const Key('pion-j1')), findsNothing);
      // Pion lié à sa créature (21/11/2026) : le MJ cache le rat, son pion
      // disparaît pour les PJ.
      final rat = x.base.parties[x.campagne.id]!.creatures['rat']!;
      await ServiceCampagnesMemoire(x.base, 'mj')
          .seance
          .modifierCreature(x.campagne, rat.copie(cachee: true));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pion-rat')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    BonusSeance musique({
      String auteur = 'j2',
      DureeBonus duree = DureeBonus.finCombat,
      int? tours,
    }) =>
        BonusSeance(
          nom: 'Musique vivifiante',
          valeur: 2,
          portee: PorteeBonus.attaque,
          cibles: const ['j1'],
          auteur: auteur,
          auteurNom: 'aria',
          duree: duree,
          toursRestants: tours,
          seance: 1,
          date: DateTime(2026, 11, 18),
        );

    testWidgets('PJ : lancer la compétence donne le bonus aux alliés',
        (tester) async {
      final brom = _brom()..rangsVoies['chant'] = 2;
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [brom],
        avant: (b, c) {
          // Deux compétences dans le même tour : deux actions.
          b.campagnes[c.id] =
              c.copie(parametres: const ParametresCampagne(actionsParTour: 2));
          return ServiceCampagnesMemoire(b, 'mj')
              .seance
              .demarrerCombat(b.campagnes[c.id]!, ['j1', 'j2']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('competence-seance-0')),
        200,
        scrollable: panneau,
      );
      await tapDes(tester, 'competence-seance-0');
      // Alliés : les autres PJ (pas le lanceur), jusqu'à la fin du combat.
      final b =
          partie.bonus.values.firstWhere((x) => x.nom == 'Chant de guerre');
      expect(b.cibles, ['j2']);
      expect((
        b.nom,
        b.valeur,
        b.portee,
        b.duree,
        b.auteurNom
      ), (
        'Chant de guerre',
        2,
        PorteeBonus.attaque,
        DureeBonus.finCombat,
        'Brom',
      ));
      // Alliés lanceur compris : tous les PJ.
      await tapDes(tester, 'competence-seance-1');
      final hymne = partie.bonus.values.firstWhere((x) => x.nom == 'Hymne');
      expect(hymne.cibles, ['j1', 'j2']);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('bonus de CA : compté quand on attaque ce personnage',
        (tester) async {
      BonusSeance ca(String nom, int v, String contre) => BonusSeance(
            nom: nom,
            valeur: v,
            portee: PorteeBonus.ca,
            contre: contre,
            cibles: const ['j2'],
            auteur: 'mj',
            auteurNom: 'MJ',
            duree: DureeBonus.finCombat,
            seance: 1,
            date: DateTime(2026, 11, 19),
          );
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          await ServiceCampagnesMemoire(b, 'j2')
              .seance
              .publierPersonnage(c, resume: 'r', initiative: 10, ca: 12);
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          await mj.poserBonus(c, ca('Écorces partagées', 2, 'CaC'));
          await mj.poserBonus(c, ca("Mur d'air", 10, 'DIST'));
          await mj.poserBonus(c, ca('Cri de ralliement', 2, ''));
          await mj.demarrerCombat(c, ['j1', 'j2']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      // Attaque au corps à corps sur Aria : 12 + 2 (CaC) + 2 (toute CA) ;
      // le mur d'air (distance) ne compte pas.
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.last.caCible, 16);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : immobilise une créature (1 cible au plus), carte à jour',
        (tester) async {
      final brom = _brom()..rangsVoies['chant'] = 4;
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [brom],
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj').seance;
          for (final (id, nom) in [('l1', 'Loup'), ('l2', 'Loup 2')]) {
            await mj.ajouterCreature(
                c, CreatureSeance(id: id, nom: nom, initiative: 3));
          }
          await mj.demarrerCombat(c, ['j1', 'j2', 'l1', 'l2']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('competence-seance-3')),
        200,
        scrollable: panneau,
      );
      // Créatures proposées (ennemis d'abord) ; une seule cible au plus.
      await tapDes(tester, 'competence-seance-3', cibleAuto: false);
      expect(ciblesProposees().take(2), ['l1', 'l2']);
      expect(find.byKey(const Key('valider-cibles')), findsNothing);
      await tap(tester, find.byKey(const Key('choix-cible-l1')));
      final b = partie.bonus.values.single;
      expect((b.portee, b.etat, b.cibles.single, b.toursRestants),
          (PorteeBonus.etat, 'Immobilisation', 'l1', 1));
      // Sur la carte de la créature, pour tous.
      expect(find.text('Immobilisation · 1 tour'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'MJ : montée de niveau notée quand elle a lieu, durée de séance',
        (tester) async {
      final x = await ouvrir(tester, 'mj');
      final j1 = ServiceCampagnesMemoire(x.base, 'j1').seance;
      // Autoriser n'écrit rien dans les notes.
      await j1.publierPersonnage(x.campagne,
          resume: 'Nain · Guerrier · niveau 1', initiative: 10);
      await tester.pumpAndSettle();
      await j1.publierPersonnage(x.campagne,
          resume: 'Nain · Guerrier · niveau 2', initiative: 10);
      await tester.pumpAndSettle();
      final recap = x.base.recaps[x.campagne.id]?[1] ?? '';
      expect(recap, contains('brom passe au niveau 2'));
      expect(recap, isNot(contains('peut passer')));
      // Clôture : heure de fin et durée.
      await tap(tester, find.byKey(const Key('terminer-seance')));
      await tap(tester, find.byKey(const Key('confirmer-cloture')));
      expect(x.base.recaps[x.campagne.id]![1],
          matches(RegExp(r'Fin de la séance à \d\d:\d\d \(durée : \d+ min\)')));
    });

    testWidgets('PJ : compétence à option et à cible unique (bénir une arme)',
        (tester) async {
      final brom = _brom()..rangsVoies['chant'] = 3;
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [brom],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .demarrerCombat(c, ['j1', 'j2']),
      );
      final partie = x.base.parties[x.campagne.id]!;
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('competence-seance-0')),
        200,
        scrollable: panneau,
      );
      // Ordre alphabétique : Bénir en tête.
      await tapDes(tester, 'competence-seance-0', cibleAuto: false);
      // Qui ? puis quelle option ?
      expect(find.byKey(const Key('fenetre-cibles')), findsOneWidget);
      await tap(tester, find.byKey(const Key('choix-cible-j2')));
      expect(find.byKey(const Key('fenetre-option-bonus')), findsOneWidget);
      await tap(tester, find.byKey(const Key('option-bonus-Arme')));
      final poses = partie.bonus.values.where((b) => b.nom == 'Bénir');
      expect(poses.map((b) => b.portee).toSet(),
          {PorteeBonus.attaque, PorteeBonus.degats});
      expect(poses.every((b) => b.cibles.single == 'j2'), isTrue);
      expect(poses.first.duree, DureeBonus.jours);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : un bonus « en actions » s\'use à chaque jet',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          await ServiceCampagnesMemoire(b, 'j2').seance.poserBonus(
                c,
                BonusSeance(
                  nom: 'Inspiration',
                  valeur: 1,
                  portee: PorteeBonus.attaque,
                  cibles: const ['j1'],
                  auteur: 'j2',
                  auteurNom: 'aria',
                  duree: DureeBonus.actions,
                  toursRestants: 1,
                  seance: 1,
                  date: DateTime(2026, 11, 19),
                ),
              );
          await ServiceCampagnesMemoire(b, 'mj')
              .seance
              .demarrerCombat(c, ['j1', 'j2']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.where((j) => j.detail.contains('(Inspiration)')),
          isNotEmpty);
      // Une seule action : terminé après le jet.
      expect(partie.bonus, isEmpty);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : bonus reçu, verrouillé et ajouté à ses attaques',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) async {
          await ServiceCampagnesMemoire(b, 'j2')
              .seance
              .poserBonus(c, musique());
          await ServiceCampagnesMemoire(b, 'mj')
              .seance
              .demarrerCombat(c, ['j1', 'j2']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      final b = partie.bonus.values.single;
      // Verrouillé : affiché, sans bouton pour le retirer.
      expect(find.byKey(Key('bonus-recu-${b.id}')), findsOneWidget);
      expect(find.byKey(Key('retirer-bonus-${b.id}')), findsNothing);
      // Ajouté tout seul au jet d'attaque.
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.last.detail, contains('+2 (Musique vivifiante)'));
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('PJ : pas de bonus donné à la main (19/11/2026)',
        (tester) async {
      await ouvrir(tester, 'j1', fiches: [_brom()]);
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const PageStorageKey('groupe-bonus')),
        200,
        scrollable: panneau,
      );
      await deplier(
          tester, 'groupe-bonus', find.byKey(const Key('bloc-bonus')));
      expect(find.byKey(const Key('bloc-bonus')), findsOneWidget);
      expect(find.byKey(const Key('donner-bonus')), findsNothing);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : donne un bonus à un PJ, puis le retire', (tester) async {
      final x = await ouvrir(tester, 'mj');
      final partie = x.base.parties[x.campagne.id]!;
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const PageStorageKey('groupe-bonus')),
        200,
        scrollable: panneau,
      );
      await deplier(
          tester, 'groupe-bonus', find.byKey(const Key('donner-bonus')));
      await tap(tester, find.byKey(const Key('donner-bonus')));
      final valider = find.byKey(const Key('valider-bonus'));
      // Sans nom ni personnage : impossible.
      expect(tester.widget<FilledButton>(valider).onPressed, isNull);
      await tester.enterText(
          find.byKey(const Key('bonus-nom')), 'Chant de guerre');
      await tap(tester, find.byKey(const Key('cible-bonus-j2')));
      await tap(tester, find.byKey(const Key('bonus-moins')));
      await tap(tester, find.byKey(const Key('duree-tours')));
      await tap(tester, valider);
      final b = partie.bonus.values.single;
      expect(b.cibles, ['j2']);
      expect((b.nom, b.valeur, b.portee, b.auteur, b.toursRestants),
          ('Chant de guerre', 1, PorteeBonus.attaque, 'mj', 3));
      // Noté dans les logs de la table.
      expect(partie.jets.last.libelle,
          startsWith('Chant de guerre (+1 aux attaques, 3 tours)'));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(Key('retirer-bonus-${b.id}')));
      expect(partie.bonus, isEmpty);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : bonus ou malus à n\'importe quelle créature',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .ajouterCreature(
                c, const CreatureSeance(id: 'r', nom: 'Rat', ca: 12)),
      );
      final partie = x.base.parties[x.campagne.id]!;
      final panneau = find
          .descendant(
            of: find.byKey(const Key('panneau-des')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const PageStorageKey('groupe-bonus')),
        200,
        scrollable: panneau,
      );
      await deplier(
          tester, 'groupe-bonus', find.byKey(const Key('donner-bonus')));
      await tap(tester, find.byKey(const Key('donner-bonus')));
      await tester.enterText(find.byKey(const Key('bonus-nom')), 'Bénédiction');
      // Le rat est proposé, quel que soit le bonus (pas seulement un état).
      await tap(tester, find.byKey(const Key('cible-bonus-r')));
      await tap(tester, find.byKey(const Key('valider-bonus')));
      expect(partie.bonus.values.single.cibles, ['r']);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : tours décomptés, fin du combat : bonus terminés',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final j2 = ServiceCampagnesMemoire(b, 'j2').seance;
          await j2.poserBonus(c, musique());
          await j2.poserBonus(
            c,
            musique(duree: DureeBonus.tours, tours: 1),
          );
          await j2.poserBonus(c, musique(duree: DureeBonus.retrait));
          await ServiceCampagnesMemoire(b, 'mj')
              .seance
              .demarrerCombat(c, ['j1', 'j2']);
        },
      );
      final partie = x.base.parties[x.campagne.id]!;
      expect(partie.bonus, hasLength(3));
      // Un tour complet (j1 puis j2) : la manche change.
      final mj = ServiceCampagnesMemoire(x.base, 'mj').seance;
      while (partie.etat.manche == 1) {
        await mj.passerTour(x.base.campagnes[x.campagne.id]!);
        await tester.pumpAndSettle();
      }
      expect(partie.etat.manche, 2);
      expect(partie.bonus.values.map((b) => b.duree),
          isNot(contains(DureeBonus.tours)));
      // Fin du combat : seul « jusqu'à ce qu'on le retire » reste.
      await tap(tester, find.byKey(const Key('basculer-mode')));
      expect(partie.bonus.values.map((b) => b.duree), [DureeBonus.retrait]);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : nomme la séance, le numéro reste', (tester) async {
      final x = await ouvrir(tester, 'mj');
      await tap(tester, find.byKey(const Key('nommer-seance')));
      await tester.enterText(
          find.byKey(const Key('champ-nom-seance')), 'La tour');
      await tap(tester, find.byKey(const Key('valider-nom-seance')));
      final c = x.base.campagnes[x.campagne.id]!;
      expect(c.nomsSeances[c.seance!.numero], 'La tour');
      expect(
        find.text('${c.titreSeance(c.seance!.numero)} · ${c.nom}'),
        findsOneWidget,
      );
    });

    testWidgets('attaque non comparée : le jet dit pourquoi', (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        fiches: [_brom()],
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj')
            .seance
            .ajouterCreature(c, const CreatureSeance(id: 'o', nom: 'Ombre')),
      );
      final partie = x.base.parties[x.campagne.id]!;
      await deplier(
          tester, 'groupe-combat', find.byKey(const Key('attaque-0')));
      await tapDes(tester, 'attaque-0');
      expect(partie.jets.last.touche, isNull);
      expect(partie.jets.last.resultatCible, 'CA de la cible inconnue');
      await tapDes(tester, 'attaque-0', cibleAuto: false);
      await tap(tester, find.byKey(const Key('aucune-cible')));
      expect(
        partie.jets.last.resultatCible,
        'Sans cible : pas de comparaison',
      );
      await tap(tester, find.byKey(const Key('onglet-historique')));
      expect(find.text('CA de la cible inconnue'), findsWidgets);
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();
    });

    testWidgets('MJ : la CA manquante d\'une créature est complétée',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) =>
            ServiceCampagnesMemoire(b, 'mj').seance.ajouterCreature(
                  c,
                  CreatureSeance(id: 'l', nom: 'Loup', creatureId: _loup.id),
                ),
      );
      expect(
        x.base.parties[x.campagne.id]!.creatures['l']!.ca,
        _loup.ca,
      );
    });

    testWidgets('objet aléatoire : le MJ choisit la puissance', (tester) async {
      final brom = _brom();
      await ouvrir(
        tester,
        'mj',
        avant: (b, c) async => b.fiches['brom'] = (
          fiche: brom,
          proprietaire: 'j1',
          partage: ['mj'],
          editeurs: ['mj'],
        ),
      );
      await tap(tester, find.byKey(const Key('carte-j1')));
      await tap(tester, find.byKey(const Key('objet-aleatoire-j1')));
      await tap(tester, find.byKey(const Key('puissance-faible')));
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const Key('puissance-faible')))
            .selected,
        isTrue,
      );
      expect(find.byKey(const Key('nom-objet-aleatoire')), findsOneWidget);
    });

    testWidgets('notes de séances : le MJ autorise un PJ à les modifier',
        (tester) async {
      final x = await ouvrir(tester, 'mj', taille: const Size(1800, 2600));
      await tap(tester, find.byKey(const Key('seance-parametres')));
      final caseJ1 = find.byKey(const Key('editeur-notes-j1'));
      await tap(tester, caseJ1);
      expect(x.base.campagnes[x.campagne.id]!.parametres.editeursNotes, ['j1']);
    });

    testWidgets('notes de séances : PJ autorisé, texte sans nom ni date',
        (tester) async {
      final x = await ouvrir(
        tester,
        'j1',
        avant: (b, c) => ServiceCampagnesMemoire(b, 'mj').modifier(
            c.copie(parametres: c.parametres.copie(editeursNotes: ['j1']))),
      );
      await tap(tester, find.byKey(const Key('seance-recaps')));
      final n = x.base.campagnes[x.campagne.id]!.seance!.numero;
      expect(find.byKey(Key('recap-$n')), findsOneWidget);
      expect(find.byKey(Key('date-recap-$n')), findsNothing);
      expect(find.byKey(Key('nom-recap-$n')), findsNothing);
      // Le MJ a ajouté une ligne entre-temps : elle est gardée.
      await ServiceCampagnesMemoire(x.base, 'mj')
          .ecrireRecap(x.campagne.id, n, '- 20:00 · Début du combat');
      await tester.enterText(find.byKey(Key('recap-$n')), 'Un pont.');
      await tester.pump();
      await tap(tester, find.byKey(Key('enregistrer-recap-$n')));
      expect(find.byKey(const Key('conflit-recap')), findsNothing);
      expect(x.base.recaps[x.campagne.id]![n],
          'Un pont.\n- 20:00 · Début du combat');
      // Notes réécrites par le MJ : on demande avant de remplacer.
      await ServiceCampagnesMemoire(x.base, 'mj')
          .ecrireRecap(x.campagne.id, n, 'Réécrit');
      await tester.enterText(find.byKey(Key('recap-$n')), 'Un pont.');
      await tester.pump();
      await tap(tester, find.byKey(Key('enregistrer-recap-$n')));
      expect(find.byKey(const Key('conflit-recap')), findsOneWidget);
      await tap(tester, find.byKey(const Key('remplacer-recap')));
      expect(x.base.recaps[x.campagne.id]![n], 'Un pont.');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('notes de séances : date, bouton actif s\'il y a du neuf',
        (tester) async {
      final x = await ouvrir(
        tester,
        'mj',
        avant: (b, c) async {
          final mj = ServiceCampagnesMemoire(b, 'mj');
          await mj.ecrireDateRecap(c.id, 1, DateTime(2026, 3, 14));
        },
      );
      await tap(tester, find.byKey(const Key('seance-recaps')));
      final derniere = x.base.campagnes[x.campagne.id]!.seance!.numero;
      expect(find.byKey(const Key('resume-recaps')), findsOneWidget);
      expect(find.byKey(Key('recap-$derniere')), findsOneWidget);
      expect(find.byKey(Key('date-recap-$derniere')), findsOneWidget);
      // Rien de neuf : rien à enregistrer.
      final bouton = find.byKey(Key('enregistrer-recap-$derniere'));
      expect(tester.widget<ButtonStyleButton>(bouton).onPressed, isNull);
      await tester.enterText(find.byKey(Key('recap-$derniere')), 'Un pont.');
      await tester.pump();
      expect(tester.widget<ButtonStyleButton>(bouton).onPressed, isNotNull);
      expect(find.textContaining('14 mars 2026'), findsOneWidget);
    });

    testWidgets('carte de créature : icône de sa famille, comme le bestiaire',
        (tester) async {
      await ouvrir(
        tester,
        'mj',
        avant: (b, c) =>
            ServiceCampagnesMemoire(b, 'mj').seance.ajouterCreature(
                  c,
                  const CreatureSeance(id: '', nom: 'Loup', famille: 'Bêtes'),
                ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('liste-cartes')),
          matching: find.byIcon(Icons.pets),
        ),
        findsOneWidget,
      );
    });

    testWidgets('fiche hors séance : inventaire et compétences verrouillés',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final personnages = PersonnagesController(
        EnMemoirePersonnageRepository([_brom()]),
      )..restrictions = (_) => (inventaire: true, competences: true);
      await personnages.charger();
      await tester.pumpWidget(MaterialApp(
        home: FicheScreen(
          personnageId: 'brom',
          referentiel: _referentiel,
          controller: personnages,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bouton-monter-niveau')), findsNothing);
      await tap(tester, find.text('Compétences').first);
      expect(find.byKey(const Key('competences-verrouillees')), findsOneWidget);
      expect(find.byKey(const Key('depenser-points')), findsNothing);
      await tap(tester, find.text('Inventaire').first);
      expect(find.byKey(const Key('inventaire-verrouille')), findsOneWidget);
      expect(find.textContaining('Plastron 0/1'), findsOneWidget);
      expect(find.byKey(const Key('ajouter-objet')), findsNothing);
    });

    testWidgets('MJ : permissions et taille des portions', (tester) async {
      final x = await ouvrir(tester, 'mj', taille: const Size(1800, 2200));
      await tap(tester, find.byKey(const Key('seance-parametres')));
      expect(find.byKey(const Key('portion-gauche')), findsOneWidget);
      await tap(tester, find.byKey(const Key('pj-voient-pv-creatures')));
      expect(
        x.base.campagnes[x.campagne.id]!.parametres.pjVoientPvCreatures,
        isTrue,
      );
      // Nouvelles permissions (19/11/2026) : effets des alliés et des
      // créatures, montée de niveau hors séance.
      await tap(tester, find.byKey(const Key('pj-voient-effets-allies')));
      await tap(tester, find.byKey(const Key('pj-montee-hors-seance')));
      final p = x.base.campagnes[x.campagne.id]!.parametres;
      expect(
        (
          p.pjVoientEffetsAllies,
          p.pjVoientEffetsCreatures,
          p.pjMonteeHorsSeance
        ),
        (true, false, true),
      );
      // Panneaux des cartes cachés par défaut (5/12/2026).
      await tap(tester, find.byKey(const Key('panneaux-carte-visibles')));
      expect(
        x.base.campagnes[x.campagne.id]!.parametres.panneauxCarteVisibles,
        isFalse,
      );
    });

    testWidgets(
        'messages non lus : pastille par conversation, visible '
        'depuis le téléphone', (tester) async {
      final x = await ouvrir(tester, 'mj', taille: const Size(420, 900));
      Future<void> ecrire(String de) async {
        await ServiceCampagnesMemoire(x.base, de).seance.envoyerMessage(
              x.campagne,
              MessageSeance(
                de: de,
                joueur: de,
                mj: 'mj',
                texte: 'Message de $de',
                date: DateTime(2026, 11, 7),
                seance: 1,
              ),
            );
        await tester.pumpAndSettle();
      }

      Text pastille(String cle) =>
          tester.widget<Badge>(find.byKey(Key(cle))).label! as Text;

      // Vue Cartes : la pastille se voit sur l'onglet « Dés ».
      await ecrire('j1');
      await ecrire('j2');
      expect(
        tester
            .widget<Badge>(find.byKey(const Key('vue-des-non-lus')))
            .isLabelVisible,
        isTrue,
      );
      expect(pastille('vue-des-non-lus').data, '2');
      // Conversation avec j1 ouverte : celle de j2 reste non lue.
      await tap(tester, find.byKey(const Key('vue-des')));
      await tap(tester, find.byKey(const Key('onglet-messages')));
      expect(find.text('Message de j1'), findsOneWidget);
      expect(pastille('vue-des-non-lus').data, '1');
      // Un message arrive dans la conversation ouverte : lu aussitôt.
      await ecrire('j1');
      expect(pastille('vue-des-non-lus').data, '1');
      // Le MJ passe à j2 : plus rien de non lu.
      await tap(tester, find.byKey(const Key('message-joueur')));
      await tap(tester, find.text('aria').last);
      expect(find.text('Message de j2'), findsOneWidget);
      // Les messages des séances précédentes se chargent à la demande.
      await ServiceCampagnesMemoire(x.base, 'j2').seance.envoyerMessage(
            x.campagne,
            MessageSeance(
              de: 'j2',
              joueur: 'j2',
              mj: 'mj',
              texte: 'Souvenir',
              date: DateTime(2026, 10, 1),
            ),
          );
      await tester.pumpAndSettle();
      expect(find.text('Souvenir'), findsNothing);
      await tap(tester, find.byKey(const Key('anciens-messages')));
      expect(find.text('Souvenir'), findsOneWidget);
      expect(find.byKey(const Key('anciens-messages')), findsNothing);
      expect(
        tester
            .widget<Badge>(find.byKey(const Key('vue-des-non-lus')))
            .isLabelVisible,
        isFalse,
      );
    });

    testWidgets('téléphone : trois vues, une carte ouvre le détail',
        (tester) async {
      await ouvrir(tester, 'mj', taille: const Size(420, 900));
      expect(find.byKey(const Key('vue-cartes')), findsOneWidget);
      await tap(tester, find.byKey(const Key('carte-script')));
      expect(find.byKey(const Key('texte-seance')), findsOneWidget);
      await tap(tester, find.byKey(const Key('vue-des')));
      expect(find.byKey(const Key('lancer-seance')), findsOneWidget);
    });
  });
}

/// Petite image JPEG pour les cartes de campagne.
final Uint8List _imageCarte = Uint8List.fromList(
  img.encodeJpg(
      img.Image(width: 40, height: 30)..clear(img.ColorRgb8(30, 90, 60))),
);
