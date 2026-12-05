import 'dart:math';

/// Campagnes (03/11/2026) : parties à plusieurs menées par un maître du jeu
/// (MJ). Le MJ crée la campagne (nom, script, notes, paramètres) et invite
/// les joueurs avec un code ; chaque joueur demande à la rejoindre avec un
/// de ses personnages, le MJ accepte ou refuse. Le MJ démarre les séances.

/// Paramètres d'une campagne, choisis par le MJ.
class ParametresCampagne {
  const ParametresCampagne({
    this.joueursMax = 5,
    this.fichesVisiblesMj = true,
    this.fichesVisiblesJoueurs = false,
    this.pjInventaireHorsSeance = true,
    this.pjCompetencesHorsSeance = true,
    this.pjVoientRessources = false,
    this.pjVoientPvCreatures = false,
    this.pjVoientFichesCreatures = false,
    this.pjMonteeHorsSeance = false,
    this.pjVoientEffetsAllies = false,
    this.pjVoientEffetsCreatures = false,
    this.pjVoientFichesEnSeance = false,
    this.inventaireParMj = false,
    this.personnageExistant = true,
    this.actionsParTour = 1,
    this.pjGerentLeurPion = true,
    this.pjGerentPionsAllies = false,
    this.panneauxCarteVisibles = true,
    this.editeursNotes = const [],
  });

  /// Cartes (5/12/2026) : réglages (MJ) et pions à placer affichés par
  /// défaut à côté de la carte ; sinon cachés, un bouton les ouvre.
  final bool panneauxCarteVisibles;

  /// Joueurs (uid) autorisés par le MJ à modifier les notes de séances
  /// (3/12/2026), de toutes les séances ; le nom et la date restent au MJ.
  final List<String> editeursNotes;

  /// Le joueur [uid] peut-il modifier les notes de séances ?
  bool editeurNotes(String uid) => editeursNotes.contains(uid);

  /// Cartes (20/11/2026) : les PJ placent, déplacent et retirent le pion de
  /// leur personnage (et de leurs compagnons et invocations).
  final bool pjGerentLeurPion;

  /// Cartes (20/11/2026) : les PJ gèrent aussi les pions des alliés (autres
  /// PJ, leurs créatures, alliés joués par le MJ).
  final bool pjGerentPionsAllies;

  /// Le joueur [uid] peut-il gérer [pion] ? (Le MJ peut toujours.)
  bool pjGerePion(String uid, ({String proprietaire, bool allie}) pion) =>
      pion.proprietaire == uid
          ? pjGerentLeurPion
          : pion.allie && pjGerentPionsAllies;

  /// Inventaire des joueurs défini par le MJ (20/11/2026) : à l'acceptation,
  /// objets et argent de la fiche sont retirés, le MJ donne ce qu'il veut ;
  /// sinon, chaque personnage garde son inventaire de base.
  final bool inventaireParMj;

  /// Rejoindre avec un personnage existant (20/11/2026) ; sinon, seulement
  /// avec un personnage créé après la campagne.
  final bool personnageExistant;

  /// Actions par tour d'un PJ en combat (20/11/2026) : une attaque (toucher
  /// et dégâts), un sort ou une compétence ; 0 : sans limite.
  final int actionsParTour;
  static const int actionsParTourMax = 5;

  /// Pendant la séance, les PJ voient leurs fiches de personnage entre eux
  /// (19/11/2026), même si elles sont cachées en dehors.
  final bool pjVoientFichesEnSeance;

  /// Les PJ voient-ils les fiches des autres PJ ? Toujours avec
  /// [fichesVisiblesJoueurs], seulement pendant la séance avec
  /// [pjVoientFichesEnSeance].
  bool fichesEntrePj({required bool enSeance}) =>
      fichesVisiblesJoueurs || (enSeance && pjVoientFichesEnSeance);

  /// Les PJ peuvent monter de niveau en dehors d'une séance (19/11/2026) ;
  /// sinon, seulement pendant une séance, avec l'accord du MJ.
  final bool pjMonteeHorsSeance;

  /// Pendant la séance, les PJ voient les bonus et malus des autres PJ et
  /// de leurs alliés (19/11/2026).
  final bool pjVoientEffetsAllies;

  /// Pendant la séance, les PJ voient les bonus et malus des créatures
  /// rencontrées (19/11/2026).
  final bool pjVoientEffetsCreatures;

  /// Nombre maximum de joueurs (1 à 8), MJ non compris.
  final int joueursMax;

  /// Le MJ peut consulter la fiche du personnage de chaque joueur.
  final bool fichesVisiblesMj;

  /// Les joueurs voient aussi les fiches des autres membres.
  final bool fichesVisiblesJoueurs;

  /// Les PJ peuvent modifier leur inventaire en dehors d'une séance.
  final bool pjInventaireHorsSeance;

  /// Les PJ peuvent modifier leurs compétences en dehors d'une séance
  /// (dépenser leurs points, monter de niveau).
  final bool pjCompetencesHorsSeance;

  /// Les PJ voient les PV, PM et PE des autres PJ.
  final bool pjVoientRessources;

  /// Les PJ voient les PV des créatures.
  final bool pjVoientPvCreatures;

  /// Les PJ voient les fiches des créatures (sauf nom caché).
  final bool pjVoientFichesCreatures;

  static const int joueursMaxLimite = 8;

  ParametresCampagne copie({
    int? joueursMax,
    bool? fichesVisiblesMj,
    bool? fichesVisiblesJoueurs,
    bool? pjInventaireHorsSeance,
    bool? pjCompetencesHorsSeance,
    bool? pjVoientRessources,
    bool? pjVoientPvCreatures,
    bool? pjVoientFichesCreatures,
    bool? pjMonteeHorsSeance,
    bool? pjVoientEffetsAllies,
    bool? pjVoientEffetsCreatures,
    bool? pjVoientFichesEnSeance,
    bool? inventaireParMj,
    bool? personnageExistant,
    int? actionsParTour,
    bool? pjGerentLeurPion,
    bool? pjGerentPionsAllies,
    bool? panneauxCarteVisibles,
    List<String>? editeursNotes,
  }) =>
      ParametresCampagne(
        joueursMax: joueursMax ?? this.joueursMax,
        fichesVisiblesMj: fichesVisiblesMj ?? this.fichesVisiblesMj,
        fichesVisiblesJoueurs:
            fichesVisiblesJoueurs ?? this.fichesVisiblesJoueurs,
        pjInventaireHorsSeance:
            pjInventaireHorsSeance ?? this.pjInventaireHorsSeance,
        pjCompetencesHorsSeance:
            pjCompetencesHorsSeance ?? this.pjCompetencesHorsSeance,
        pjVoientRessources: pjVoientRessources ?? this.pjVoientRessources,
        pjVoientPvCreatures: pjVoientPvCreatures ?? this.pjVoientPvCreatures,
        pjVoientFichesCreatures:
            pjVoientFichesCreatures ?? this.pjVoientFichesCreatures,
        pjMonteeHorsSeance: pjMonteeHorsSeance ?? this.pjMonteeHorsSeance,
        pjVoientEffetsAllies: pjVoientEffetsAllies ?? this.pjVoientEffetsAllies,
        pjVoientEffetsCreatures:
            pjVoientEffetsCreatures ?? this.pjVoientEffetsCreatures,
        pjVoientFichesEnSeance:
            pjVoientFichesEnSeance ?? this.pjVoientFichesEnSeance,
        inventaireParMj: inventaireParMj ?? this.inventaireParMj,
        personnageExistant: personnageExistant ?? this.personnageExistant,
        actionsParTour: actionsParTour ?? this.actionsParTour,
        pjGerentLeurPion: pjGerentLeurPion ?? this.pjGerentLeurPion,
        pjGerentPionsAllies: pjGerentPionsAllies ?? this.pjGerentPionsAllies,
        panneauxCarteVisibles:
            panneauxCarteVisibles ?? this.panneauxCarteVisibles,
        editeursNotes: editeursNotes ?? this.editeursNotes,
      );

  Map<String, dynamic> versJson() => {
        'joueursMax': joueursMax,
        'fichesVisiblesMj': fichesVisiblesMj,
        'fichesVisiblesJoueurs': fichesVisiblesJoueurs,
        'pjInventaireHorsSeance': pjInventaireHorsSeance,
        'pjCompetencesHorsSeance': pjCompetencesHorsSeance,
        'pjVoientRessources': pjVoientRessources,
        'pjVoientPvCreatures': pjVoientPvCreatures,
        'pjVoientFichesCreatures': pjVoientFichesCreatures,
        'pjMonteeHorsSeance': pjMonteeHorsSeance,
        'pjVoientEffetsAllies': pjVoientEffetsAllies,
        'pjVoientEffetsCreatures': pjVoientEffetsCreatures,
        'pjVoientFichesEnSeance': pjVoientFichesEnSeance,
        'inventaireParMj': inventaireParMj,
        'personnageExistant': personnageExistant,
        'actionsParTour': actionsParTour,
        'pjGerentLeurPion': pjGerentLeurPion,
        'pjGerentPionsAllies': pjGerentPionsAllies,
        'panneauxCarteVisibles': panneauxCarteVisibles,
        if (editeursNotes.isNotEmpty) 'editeursNotes': editeursNotes,
      };

  factory ParametresCampagne.depuisJson(Object? j) {
    if (j is! Map) return const ParametresCampagne();
    return ParametresCampagne(
      joueursMax:
          ((j['joueursMax'] as num?)?.toInt() ?? 5).clamp(1, joueursMaxLimite),
      fichesVisiblesMj: j['fichesVisiblesMj'] as bool? ?? true,
      fichesVisiblesJoueurs: j['fichesVisiblesJoueurs'] as bool? ?? false,
      pjInventaireHorsSeance: j['pjInventaireHorsSeance'] as bool? ?? true,
      pjCompetencesHorsSeance: j['pjCompetencesHorsSeance'] as bool? ?? true,
      pjVoientRessources: j['pjVoientRessources'] as bool? ?? false,
      pjVoientPvCreatures: j['pjVoientPvCreatures'] as bool? ?? false,
      pjVoientFichesCreatures: j['pjVoientFichesCreatures'] as bool? ?? false,
      pjMonteeHorsSeance: j['pjMonteeHorsSeance'] as bool? ?? false,
      pjVoientEffetsAllies: j['pjVoientEffetsAllies'] as bool? ?? false,
      pjVoientEffetsCreatures: j['pjVoientEffetsCreatures'] as bool? ?? false,
      pjVoientFichesEnSeance: j['pjVoientFichesEnSeance'] as bool? ?? false,
      inventaireParMj: j['inventaireParMj'] as bool? ?? false,
      personnageExistant: j['personnageExistant'] as bool? ?? true,
      actionsParTour: ((j['actionsParTour'] as num?)?.toInt() ?? 1)
          .clamp(0, actionsParTourMax),
      pjGerentLeurPion: j['pjGerentLeurPion'] as bool? ?? true,
      pjGerentPionsAllies: j['pjGerentPionsAllies'] as bool? ?? false,
      panneauxCarteVisibles: j['panneauxCarteVisibles'] as bool? ?? true,
      editeursNotes: [
        for (final u in j['editeursNotes'] as List? ?? const []) '$u',
      ],
    );
  }
}

/// Séance de jeu : numéro, début ; en cours tant que le MJ ne l'a pas
/// terminée.
class Seance {
  const Seance(
      {required this.numero, required this.debut, this.enCours = true});

  final int numero;
  final DateTime debut;
  final bool enCours;

  Map<String, dynamic> versJson() => {
        'numero': numero,
        'debut': debut.toIso8601String(),
        'enCours': enCours,
      };

  static Seance? depuisJson(Object? j) {
    if (j is! Map || j['numero'] is! num) return null;
    return Seance(
      numero: (j['numero'] as num).toInt(),
      debut: DateTime.tryParse('${j['debut']}') ?? DateTime(2026),
      enCours: j['enCours'] as bool? ?? false,
    );
  }
}

/// Une campagne. Le script et les notes du MJ sont à part
/// ([PriveCampagne]) : les joueurs ne les voient pas.
class Campagne {
  const Campagne({
    required this.id,
    required this.nom,
    required this.mj,
    this.mjNom = '',
    this.description = '',
    this.code = '',
    this.joueurs = const [],
    this.demandes = const [],
    this.parametres = const ParametresCampagne(),
    this.seance,
    this.nomsSeances = const {},
    required this.creeLe,
    required this.modifieLe,
  });

  final String id;
  final String nom;

  /// uid du maître du jeu.
  final String mj;

  /// Nom affiché du MJ (pour les joueurs).
  final String mjNom;

  /// Présentation visible des joueurs (accroche, ambiance).
  final String description;

  /// Code d'invitation en cours (« LOUP-4827 »).
  final String code;

  /// uids des joueurs acceptés.
  final List<String> joueurs;

  /// uids des joueurs qui ont demandé à rejoindre (en attente du MJ).
  final List<String> demandes;
  final ParametresCampagne parametres;

  /// Dernière séance (en cours ou terminée), `null` : jamais jouée.
  final Seance? seance;

  /// Noms donnés aux séances par le MJ (numéro → nom).
  final Map<int, String> nomsSeances;
  final DateTime creeLe;
  final DateTime modifieLe;

  bool get seanceEnCours => seance?.enCours ?? false;
  bool get complete => joueurs.length >= parametres.joueursMax;
  bool estMj(String uid) => mj == uid;

  /// « Séance 3 », ou « Séance 3 - La tour noire » si elle a un nom.
  static String titre(int numero, String nom) =>
      nom.trim().isEmpty ? 'Séance $numero' : 'Séance $numero - ${nom.trim()}';

  String titreSeance(int numero) => titre(numero, nomsSeances[numero] ?? '');

  Campagne copie({
    String? nom,
    String? description,
    String? code,
    List<String>? joueurs,
    List<String>? demandes,
    ParametresCampagne? parametres,
    Seance? seance,
    Map<int, String>? nomsSeances,
    DateTime? modifieLe,
  }) =>
      Campagne(
        id: id,
        nom: nom ?? this.nom,
        mj: mj,
        mjNom: mjNom,
        description: description ?? this.description,
        code: code ?? this.code,
        joueurs: joueurs ?? this.joueurs,
        demandes: demandes ?? this.demandes,
        parametres: parametres ?? this.parametres,
        seance: seance ?? this.seance,
        nomsSeances: nomsSeances ?? this.nomsSeances,
        creeLe: creeLe,
        modifieLe: modifieLe ?? this.modifieLe,
      );

  Map<String, dynamic> versJson() => {
        'nom': nom,
        'mj': mj,
        'mjNom': mjNom,
        'description': description,
        'code': code,
        'joueurs': joueurs,
        'demandes': demandes,
        'joueursMax': parametres.joueursMax,
        'parametres': parametres.versJson(),
        if (seance != null) 'seance': seance!.versJson(),
        if (nomsSeances.isNotEmpty)
          'nomsSeances': {
            for (final e in nomsSeances.entries) '${e.key}': e.value,
          },
        'creeLe': creeLe.toIso8601String(),
        'modifieLe': modifieLe.toIso8601String(),
      };

  factory Campagne.depuisJson(String id, Map<String, dynamic> j) => Campagne(
        id: id,
        nom: j['nom'] as String? ?? 'Campagne',
        mj: j['mj'] as String? ?? '',
        mjNom: j['mjNom'] as String? ?? '',
        description: j['description'] as String? ?? '',
        code: j['code'] as String? ?? '',
        joueurs: [for (final u in j['joueurs'] as List? ?? const []) '$u'],
        demandes: [for (final u in j['demandes'] as List? ?? const []) '$u'],
        parametres: ParametresCampagne.depuisJson(j['parametres']),
        seance: Seance.depuisJson(j['seance']),
        nomsSeances: {
          if (j['nomsSeances'] case final Map<dynamic, dynamic> m)
            for (final e in m.entries)
              if (int.tryParse('${e.key}') case final n?) n: '${e.value}',
        },
        creeLe: DateTime.tryParse('${j['creeLe']}') ?? DateTime(2026),
        modifieLe: DateTime.tryParse('${j['modifieLe']}') ?? DateTime(2026),
      );
}

/// Partie réservée au MJ : script de la campagne et notes générales.
class PriveCampagne {
  const PriveCampagne({this.script = '', this.notes = ''});

  final String script;
  final String notes;

  Map<String, dynamic> versJson() => {'script': script, 'notes': notes};

  factory PriveCampagne.depuisJson(Object? j) => j is Map
      ? PriveCampagne(
          script: j['script'] as String? ?? '',
          notes: j['notes'] as String? ?? '',
        )
      : const PriveCampagne();
}

/// Demande en attente ou joueur accepté.
enum StatutMembre {
  demande('En attente du MJ'),
  accepte('Membre');

  const StatutMembre(this.libelle);
  final String libelle;

  static StatutMembre depuisCode(Object? c) =>
      c == 'accepte' ? StatutMembre.accepte : StatutMembre.demande;
}

/// Un joueur d'une campagne et le personnage qu'il y joue.
class MembreCampagne {
  const MembreCampagne({
    required this.uid,
    required this.nom,
    required this.personnageId,
    required this.personnageNom,
    this.personnageResume = '',
    this.statut = StatutMembre.demande,
    required this.date,
    this.initiative = 0,
    this.ca,
    this.sante = '',
  });

  final String uid;

  /// Nom affiché du joueur.
  final String nom;
  final String personnageId;
  final String personnageNom;

  /// « Nain · Guerrier · niveau 3 ».
  final String personnageResume;
  final StatutMembre statut;

  /// Date de la demande.
  final DateTime date;

  /// Initiative du personnage (ordre des tours en combat).
  final int initiative;

  /// CA du personnage, visible de tous : les attaques y sont comparées.
  final int? ca;

  /// État de santé publié par le joueur (`SantePj` : indemne, blesse,
  /// grave, inconscient), lu par les PJ qui ne voient pas ses PV
  /// (20/11/2026) ; vide : pas encore publié.
  final String sante;

  MembreCampagne copie({StatutMembre? statut}) => MembreCampagne(
        uid: uid,
        nom: nom,
        personnageId: personnageId,
        personnageNom: personnageNom,
        personnageResume: personnageResume,
        statut: statut ?? this.statut,
        date: date,
        initiative: initiative,
        ca: ca,
        sante: sante,
      );

  Map<String, dynamic> versJson() => {
        'uid': uid,
        'nom': nom,
        'personnageId': personnageId,
        'personnageNom': personnageNom,
        'personnageResume': personnageResume,
        'statut': statut.name,
        'date': date.toIso8601String(),
        'initiative': initiative,
        if (ca != null) 'ca': ca,
        if (sante.isNotEmpty) 'sante': sante,
      };

  factory MembreCampagne.depuisJson(Map<String, dynamic> j) => MembreCampagne(
        uid: j['uid'] as String? ?? '',
        nom: j['nom'] as String? ?? 'Joueur',
        personnageId: j['personnageId'] as String? ?? '',
        personnageNom: j['personnageNom'] as String? ?? '',
        personnageResume: j['personnageResume'] as String? ?? '',
        statut: StatutMembre.depuisCode(j['statut']),
        date: DateTime.tryParse('${j['date']}') ?? DateTime(2026),
        initiative: (j['initiative'] as num?)?.toInt() ?? 0,
        ca: (j['ca'] as num?)?.toInt(),
        sante: j['sante'] as String? ?? '',
      );
}

/// Codes d'invitation : un mot facile à dicter et 4 chiffres
/// (« LOUP-4827 »), sans lettres accentuées ni caractères ambigus.
abstract final class CodeInvitation {
  static const List<String> mots = [
    'LOUP',
    'OURS',
    'CERF',
    'AIGLE',
    'CORBEAU',
    'DRAGON',
    'GRIFFON',
    'LICORNE',
    'HIBOU',
    'RENARD',
    'FAUCON',
    'SANGLIER',
    'LYNX',
    'CHOUETTE',
    'TAVERNE',
    'DONJON',
    'RUNE',
    'GEMME',
    'LAME',
    'BOUCLIER',
    'TORCHE',
    'GRIMOIRE',
    'COURONNE',
    'BALADE',
    'FORGE',
    'ECHO',
    'BRUME',
    'ORAGE',
  ];

  static String generer([Random? aleatoire]) {
    final r = aleatoire ?? Random.secure();
    final mot = mots[r.nextInt(mots.length)];
    final nombre = 1000 + r.nextInt(9000);
    return '$mot-$nombre';
  }

  /// Saisie du joueur : majuscules, sans espaces ; « loup 4827 » ou
  /// « loup4827 » → « LOUP-4827 ».
  static String normaliser(String saisie) {
    final s = saisie.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final m = RegExp(r'^([A-Z]+)(\d{4})$').firstMatch(s);
    return m == null ? s : '${m.group(1)}-${m.group(2)}';
  }

  static bool valide(String code) => RegExp(r'^[A-Z]+-\d{4}$').hasMatch(code);
}

/// Erreur d'une action de campagne, avec un message en français.
class ErreurCampagne implements Exception {
  const ErreurCampagne(this.message);

  final String message;

  @override
  String toString() => message;
}
