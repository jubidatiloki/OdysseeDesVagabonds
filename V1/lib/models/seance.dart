import 'campagne.dart';

/// Interface de jeu d'une séance : mode (exploration ou combat), tours,
/// créatures ajoutées par le MJ, jets de dés et leur visibilité, ressources
/// des personnages.

/// Mode de jeu, choisi par le MJ.
enum ModeJeu {
  exploration('Exploration'),
  combat('Combat');

  const ModeJeu(this.libelle);
  final String libelle;

  static ModeJeu depuisCode(Object? c) =>
      c == 'combat' ? ModeJeu.combat : ModeJeu.exploration;
}

/// État partagé de la partie. En combat, [ordre] liste les participants par
/// initiative (uid d'un joueur ou id d'une créature). Pas de tours en
/// exploration (règle du 03/11/2026).
class EtatJeu {
  const EtatJeu({
    this.mode = ModeJeu.exploration,
    this.ordre = const [],
    this.index = 0,
    this.manche = 1,
    this.lieu = '',
    this.montees = const {},
    this.embusques = const [],
  });

  /// Embuscade (21/11/2026) : participants qui ont tendu l'embuscade ;
  /// pendant la manche 1, ils jouent en premier (entre eux par
  /// initiative), puis les autres ; ensuite, ordre normal.
  final List<String> embusques;

  /// Ordre des tours de la manche en cours : [ordre] (initiative), avec les
  /// embusqués en tête pendant la manche 1.
  List<String> get ordreTour => embuscadeEnCours
      ? [
          for (final id in ordre)
            if (embusques.contains(id)) id,
          for (final id in ordre)
            if (!embusques.contains(id)) id,
        ]
      : ordre;

  /// Manche 1 d'un combat avec embuscade.
  bool get embuscadeEnCours =>
      enCombat && manche == 1 && embusques.any(ordre.contains);

  /// Lieu de la scène, choisi par le MJ.
  final String lieu;

  /// Montées de niveau autorisées par le MJ : « uid:personnage » (voir
  /// [cleMontee]) → niveau atteignable.
  final Map<String, int> montees;

  /// Clé d'une montée : le joueur **et** son personnage (12/11/2026) ; s'il
  /// change de personnage, l'autorisation ne passe pas au nouveau.
  static String cleMontee(String joueur, String personnage) =>
      personnage.isEmpty ? joueur : '$joueur:$personnage';

  /// Le MJ autorise ce joueur, avec ce [personnage], à quitter le [niveau]
  /// actuel.
  bool peutMonter(String joueur, int niveau, {String personnage = ''}) =>
      (montees[cleMontee(joueur, personnage)] ?? 0) > niveau;

  /// Début d'un combat : le lieu et les autorisations restent ;
  /// [embusques] jouent en tête de la première manche.
  EtatJeu commencerCombat(
    List<String> ordre, {
    List<String> embusques = const [],
  }) =>
      EtatJeu(
        mode: ModeJeu.combat,
        ordre: ordre,
        lieu: lieu,
        montees: montees,
        embusques: embusques,
      );

  /// Nouvelle séance : exploration, seul le lieu reste (la partie reprend où
  /// elle s'était arrêtée).
  EtatJeu nouvelleSeance() => EtatJeu(lieu: lieu);

  /// Retour à l'exploration : le lieu et les autorisations restent.
  EtatJeu enExploration() => EtatJeu(lieu: lieu, montees: montees);

  EtatJeu avecInfos({String? lieu, Map<String, int>? montees}) => EtatJeu(
        mode: mode,
        ordre: ordre,
        index: index,
        manche: manche,
        lieu: lieu ?? this.lieu,
        montees: montees ?? this.montees,
        embusques: embusques,
      );

  final ModeJeu mode;
  final List<String> ordre;

  /// Position du participant dont c'est le tour.
  final int index;

  /// Numéro du tour de table (1 au début du combat).
  final int manche;

  bool get enCombat => mode == ModeJeu.combat;

  /// Participant dont c'est le tour, `null` hors combat.
  String? get actif =>
      enCombat && index >= 0 && index < ordre.length ? ordreTour[index] : null;

  /// Tour suivant : après le dernier, nouvelle manche.
  EtatJeu suivant() {
    if (ordre.isEmpty) return this;
    final fin = index + 1 >= ordre.length;
    return EtatJeu(
      mode: mode,
      ordre: ordre,
      index: fin ? 0 : index + 1,
      manche: fin ? manche + 1 : manche,
      lieu: lieu,
      montees: montees,
      embusques: embusques,
    );
  }

  /// Tour précédent (rien avant le tout premier tour du combat).
  EtatJeu precedent() {
    if (ordre.isEmpty || (index == 0 && manche == 1)) return this;
    final debut = index == 0;
    return EtatJeu(
      mode: mode,
      ordre: ordre,
      index: debut ? ordre.length - 1 : index - 1,
      manche: debut ? manche - 1 : manche,
      lieu: lieu,
      montees: montees,
      embusques: embusques,
    );
  }

  /// Ordre recalculé (créature ajoutée ou retirée) : le tour reste à celui
  /// qui jouait ; s'il a disparu, au suivant à la même place.
  EtatJeu avecOrdre(List<String> nouveau) {
    final tour = EtatJeu(
      mode: mode,
      ordre: nouveau,
      manche: manche,
      embusques: embusques,
    ).ordreTour;
    final i = tour.indexOf(actif ?? '');
    return EtatJeu(
      mode: mode,
      ordre: nouveau,
      embusques: embusques,
      index: i >= 0
          ? i
          : nouveau.isEmpty
              ? 0
              : index.clamp(0, nouveau.length - 1),
      manche: manche,
      lieu: lieu,
      montees: montees,
    );
  }

  Map<String, dynamic> versJson() => {
        'mode': mode.name,
        'ordre': ordre,
        'index': index,
        'manche': manche,
        if (lieu.isNotEmpty) 'lieu': lieu,
        if (montees.isNotEmpty) 'montees': montees,
        if (embusques.isNotEmpty) 'embusques': embusques,
      };

  factory EtatJeu.depuisJson(Object? j) {
    if (j is! Map) return const EtatJeu();
    return EtatJeu(
      mode: ModeJeu.depuisCode(j['mode']),
      ordre: [for (final o in j['ordre'] as List? ?? const []) '$o'],
      index: (j['index'] as num?)?.toInt() ?? 0,
      manche: (j['manche'] as num?)?.toInt() ?? 1,
      lieu: j['lieu'] as String? ?? '',
      montees: {
        if (j['montees'] case final Map m)
          for (final e in m.entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
      },
      embusques: [for (final o in j['embusques'] as List? ?? const []) '$o'],
    );
  }
}

/// Ordre de combat : initiative décroissante ; à égalité, les PJ avant les
/// créatures (règle du 03/11/2026), puis par nom. Les compagnons et familiers
/// n'y sont pas : ils agissent au tour de leur maître (décision du 11/11/2026).
List<String> ordreCombat(
  List<MembreCampagne> joueurs,
  List<CreatureSeance> creatures, {
  Map<String, int> bonusInitiative = const {},
}) {
  final liste = [
    for (final m in joueurs)
      (
        id: m.uid,
        // Bonus d'initiative de séance (embuscade…), 18/11/2026.
        init: m.initiative + (bonusInitiative[m.uid] ?? 0),
        pj: 0,
        nom: m.nom,
      ),
    for (final c in creatures)
      // Préparée sur une carte et encore cachée (4/12/2026) : pas encore
      // dans le combat.
      if (!c.estCompagnon && !c.preparee)
        (id: c.id, init: c.initiative, pj: 1, nom: c.nom),
  ]..sort((a, b) {
      final i = b.init.compareTo(a.init);
      if (i != 0) return i;
      final p = a.pj.compareTo(b.pj);
      return p != 0 ? p : a.nom.compareTo(b.nom);
    });
  return [for (final e in liste) e.id];
}

/// État approximatif d'une créature, seule indication donnée aux PJ.
enum EtatCreature {
  indemne('Indemne'),
  // Au masculin (20/11/2026) : « un ennemi blessé ».
  blessee('Blessé'),
  gravement('Gravement blessé'),
  vaincue('Vaincu');

  const EtatCreature(this.libelle);
  final String libelle;

  static EtatCreature depuisCode(Object? c) {
    for (final e in values) {
      if (e.name == c) return e;
    }
    return indemne;
  }

  /// Gravement blessée : 25 % des PV ou moins ; vaincue : 0 PV ou moins.
  static EtatCreature depuisPv(int? pv, int? pvMax) {
    if (pv == null || pvMax == null || pvMax <= 0) return indemne;
    if (pv <= 0) return vaincue;
    if (pv >= pvMax) return indemne;
    return pv * 4 <= pvMax ? gravement : blessee;
  }
}

/// État de santé d'un PJ, montré aux autres PJ qui ne voient pas ses PV
/// (20/11/2026) : mêmes seuils que les créatures.
enum SantePj {
  indemne('Indemne'),
  blesse('Blessé'),
  grave('Gravement blessé'),
  inconscient('Inconscient');

  const SantePj(this.libelle);
  final String libelle;

  static SantePj? depuisCode(String c) {
    for (final e in values) {
      if (e.name == c) return e;
    }
    return null;
  }

  /// Gravement blessé : 25 % des PV ou moins ; inconscient : 0 PV ou moins.
  static SantePj depuisPv(int pv, int pvMax) {
    if (pv <= 0) return inconscient;
    if (pvMax <= 0 || pv >= pvMax) return indemne;
    return pv * 4 <= pvMax ? grave : blesse;
  }
}

/// Créature ajoutée à la partie. Côté PJ, [nom] est le nom affiché et ni
/// [creatureId], ni [pv], ni [pvMax] ne sont connus.
class CreatureSeance {
  const CreatureSeance({
    required this.id,
    required this.nom,
    this.creatureId = '',
    this.famille = '',
    this.description = '',
    this.initiative = 0,
    this.pv,
    this.pvMax,
    this.ca,
    this.etat = EtatCreature.indemne,
    this.cachee = false,
    this.nomCache = false,
    this.proprietaire = '',
    this.toursRestants,
    this.allie = false,
    this.neutre = false,
    this.carte = '',
  });

  /// Carte de la campagne où le MJ l'a préparée (4/12/2026) ; vide : aucune.
  /// Connue du MJ seul.
  final String carte;

  /// Préparée par le MJ et encore cachée aux PJ : groupe « Préparées ».
  bool get preparee => carte.isNotEmpty && cachee;

  /// Nom montré aux PJ quand le MJ cache le vrai nom.
  static const String nomInconnu = 'Créature inconnue';

  final String id;
  final String nom;

  /// Fiche du bestiaire.
  final String creatureId;

  /// Famille du bestiaire : donne l'icône de la carte.
  final String famille;
  final String description;
  final int initiative;
  final int? pv;
  final int? pvMax;

  /// Classe d'armure, comparée aux attaques (visible de tous).
  final int? ca;
  final EtatCreature etat;

  /// Carte invisible des PJ.
  final bool cachee;

  /// Carte visible, mais sous le nom « Créature inconnue ».
  final bool nomCache;

  /// Compagnon ou familier d'un joueur (son uid) : affiché sous lui, PV
  /// visibles de tous ; vide : créature du MJ.
  final String proprietaire;

  /// Invocation temporaire : tours restants avant qu'elle disparaisse
  /// (un de moins à chaque manche de combat) ; `null` : pas de limite.
  final int? toursRestants;

  /// Compagnon ou familier qui reste (pas une invocation temporaire).
  bool get estCompagnon => proprietaire.isNotEmpty && toursRestants == null;

  /// Créature d'un joueur (compagnon ou invocation) : PV visibles de tous.
  bool get estAUnJoueur => proprietaire.isNotEmpty;

  /// Allié des PJ contrôlé par le MJ (escorte d'un marchand…, 12/11/2026) :
  /// carte avec les personnages, PV visibles de tous, son propre tour.
  final bool allie;

  /// Du côté des PJ : créature d'un joueur ou allié.
  bool get duCotePj => estAUnJoueur || allie;

  /// Neutre (21/11/2026) : ni allié ni ennemi (un marchand, un passant),
  /// joué par le MJ ; pas en rouge, à part des créatures rencontrées.
  final bool neutre;

  /// Créature rencontrée hostile : ni du côté des PJ, ni neutre.
  bool get ennemie => !duCotePj && !neutre;

  /// Morte (20/11/2026) : 0 PV ou moins (ou « vaincu » vu d'un PJ).
  bool get morte => (pv != null && pv! <= 0) || etat == EtatCreature.vaincue;

  String get nomPublic => nomCache ? nomInconnu : nom;

  CreatureSeance copie({
    int? pv,
    int? ca,
    bool? cachee,
    bool? nomCache,
    int? toursRestants,
    bool? allie,
    bool? neutre,
  }) {
    final v = pv ?? this.pv;
    // Allié ou neutre : l'un exclut l'autre.
    final a = allie ?? (neutre == true ? false : this.allie);
    final n = neutre ?? (allie == true ? false : this.neutre);
    return CreatureSeance(
      id: id,
      nom: nom,
      creatureId: creatureId,
      famille: famille,
      description: description,
      initiative: initiative,
      pv: v,
      pvMax: pvMax,
      ca: ca ?? this.ca,
      etat: EtatCreature.depuisPv(v, pvMax),
      cachee: cachee ?? this.cachee,
      nomCache: nomCache ?? this.nomCache,
      proprietaire: proprietaire,
      toursRestants: toursRestants ?? this.toursRestants,
      allie: a,
      neutre: n,
      carte: carte,
    );
  }

  /// La même, sans ses PV (vue d'un PJ qui n'a pas le droit de les voir).
  CreatureSeance sansPv() => CreatureSeance(
        id: id,
        nom: nom,
        creatureId: creatureId,
        famille: famille,
        description: description,
        initiative: initiative,
        ca: ca,
        etat: etat,
        cachee: cachee,
        nomCache: nomCache,
        proprietaire: proprietaire,
        toursRestants: toursRestants,
        allie: allie,
        neutre: neutre,
      );

  /// Ce qu'un PJ a le droit de savoir, selon les permissions : la fiche
  /// révélerait le nom, elle reste cachée avec lui.
  CreatureSeance pourJoueur(ParametresCampagne p) => CreatureSeance(
        id: id,
        nom: nomPublic,
        creatureId: (p.pjVoientFichesCreatures || estAUnJoueur) && !nomCache
            ? creatureId
            : '',
        famille: nomCache ? '' : famille,
        description: description,
        initiative: initiative,
        pv: p.pjVoientPvCreatures || duCotePj ? pv : null,
        pvMax: p.pjVoientPvCreatures || duCotePj ? pvMax : null,
        ca: ca,
        etat: etat,
        nomCache: nomCache,
        proprietaire: proprietaire,
        toursRestants: toursRestants,
        allie: allie,
        neutre: neutre,
      );

  /// Partie lisible par les PJ (si la carte n'est pas cachée).
  Map<String, dynamic> versPublic(ParametresCampagne p) => {
        'nom': nomPublic,
        if ((p.pjVoientFichesCreatures || estAUnJoueur) && !nomCache)
          'creatureId': creatureId,
        if (!nomCache && famille.isNotEmpty) 'famille': famille,
        if ((p.pjVoientPvCreatures || duCotePj) && pv != null) 'pv': pv,
        if ((p.pjVoientPvCreatures || duCotePj) && pvMax != null)
          'pvMax': pvMax,
        if (estAUnJoueur) 'proprietaire': proprietaire,
        if (toursRestants != null) 'toursRestants': toursRestants,
        if (allie) 'allie': true,
        if (neutre) 'neutre': true,
        if (ca != null) 'ca': ca,
        'description': description,
        'initiative': initiative,
        'etat': etat.name,
        'cachee': cachee,
        'nomCache': nomCache,
      };

  /// Partie réservée au MJ.
  Map<String, dynamic> versMj() => {
        if (carte.isNotEmpty) 'carte': carte,
        'nom': nom,
        'creatureId': creatureId,
        if (famille.isNotEmpty) 'famille': famille,
        if (pv != null) 'pv': pv,
        if (pvMax != null) 'pvMax': pvMax,
      };

  /// Créature lue en ligne ; [mj] : partie du MJ, absente côté PJ.
  factory CreatureSeance.depuisDocuments(
    String id,
    Map<String, dynamic> public, [
    Map<String, dynamic>? mj,
  ]) =>
      CreatureSeance(
        id: id,
        nom: (mj?['nom'] ?? public['nom']) as String? ?? nomInconnu,
        creatureId: (mj ?? public)['creatureId'] as String? ?? '',
        famille: (mj ?? public)['famille'] as String? ?? '',
        description: public['description'] as String? ?? '',
        initiative: (public['initiative'] as num?)?.toInt() ?? 0,
        pv: ((mj ?? public)['pv'] as num?)?.toInt(),
        pvMax: ((mj ?? public)['pvMax'] as num?)?.toInt(),
        ca: (public['ca'] as num?)?.toInt(),
        etat: EtatCreature.depuisCode(public['etat']),
        cachee: public['cachee'] as bool? ?? false,
        nomCache: public['nomCache'] as bool? ?? false,
        proprietaire: public['proprietaire'] as String? ?? '',
        toursRestants: (public['toursRestants'] as num?)?.toInt(),
        allie: public['allie'] as bool? ?? false,
        neutre: public['neutre'] as bool? ?? false,
        carte: mj?['carte'] as String? ?? '',
      );
}

/// Nom d'une nouvelle créature : numérotée si elle est déjà dans la partie
/// (Loup, Loup 2, Loup 3).
String nomNumerote(String nom, Iterable<String> existants) {
  final noms = existants.toSet();
  if (!noms.contains(nom)) return nom;
  var n = 2;
  while (noms.contains('$nom $n')) {
    n++;
  }
  return '$nom $n';
}

/// Adversaires regroupés pour les notes de séance (12/11/2026) : « Aigle »
/// et « Aigle 2 » donnent « 2 Aigles » ; dans l'ordre d'arrivée.
String resumeAdversaires(Iterable<String> noms) {
  final compte = <String, int>{};
  for (final n in noms) {
    final base = n.replaceFirst(RegExp(r' \d+$'), '').trim();
    if (base.isEmpty) continue;
    compte[base] = (compte[base] ?? 0) + 1;
  }
  return [
    for (final MapEntry(key: nom, value: n) in compte.entries)
      n == 1 ? nom : '$n ${pluriel(nom)}',
  ].join(', ');
}

/// Pluriel simple d'un nom de créature : chaque mot jusqu'au premier mot
/// de liaison (« Loup géant » → « Loups géants », « Serviteur des ombres »
/// → « Serviteurs des ombres »).
String pluriel(String nom) {
  const liaisons = {'de', 'du', 'des', 'à', 'au', 'aux', 'en', 'et', 'la'};
  final mots = nom.split(' ');
  final sortie = <String>[];
  var fini = false;
  for (final m in mots) {
    final bas = m.toLowerCase();
    if (fini || liaisons.contains(bas) || bas.startsWith("d'")) {
      fini = true;
      sortie.add(m);
    } else if (RegExp(r'[sxz]$').hasMatch(bas)) {
      sortie.add(m);
    } else if (bas.endsWith('al') && bas.length > 3) {
      sortie.add('${m.substring(0, m.length - 2)}aux');
    } else if (bas.endsWith('eau') || bas.endsWith('eu')) {
      sortie.add('${m}x');
    } else {
      sortie.add('${m}s');
    }
  }
  return sortie.join(' ');
}

/// PV, PM et PE d'un personnage, publiés par son joueur pendant la séance.
class RessourcesPj {
  const RessourcesPj({
    required this.pv,
    required this.pvMax,
    this.pm = 0,
    this.pmMax = 0,
    this.pe = 0,
    this.peMax = 0,
  });

  final int pv;
  final int pvMax;
  final int pm;
  final int pmMax;
  final int pe;
  final int peMax;

  @override
  bool operator ==(Object other) =>
      other is RessourcesPj &&
      pv == other.pv &&
      pvMax == other.pvMax &&
      pm == other.pm &&
      pmMax == other.pmMax &&
      pe == other.pe &&
      peMax == other.peMax;

  @override
  int get hashCode => Object.hash(pv, pvMax, pm, pmMax, pe, peMax);

  Map<String, dynamic> versJson() => {
        'pv': pv,
        'pvMax': pvMax,
        'pm': pm,
        'pmMax': pmMax,
        'pe': pe,
        'peMax': peMax,
      };

  factory RessourcesPj.depuisJson(Map<String, dynamic> j) {
    int v(String c) => (j[c] as num?)?.toInt() ?? 0;
    return RessourcesPj(
      pv: v('pv'),
      pvMax: v('pvMax'),
      pm: v('pm'),
      pmMax: v('pmMax'),
      pe: v('pe'),
      peMax: v('peMax'),
    );
  }
}

/// Qui voit le résultat d'un jet.
enum VisibiliteJet {
  tous('Visible de tous'),

  /// PJ : le MJ et lui. Caché aux autres joueurs.
  mjEtAuteur('Caché aux autres joueurs'),

  /// PJ : le MJ seul, le joueur ne voit pas son propre résultat. MJ : secret.
  mjSeul('Visible du MJ seulement'),

  /// MJ : un seul PJ (et le MJ).
  unJoueur('Visible par un seul joueur');

  const VisibiliteJet(this.libelle);
  final String libelle;

  static VisibiliteJet depuisCode(Object? c) {
    for (final v in values) {
      if (v.name == c) return v;
    }
    return tous;
  }
}

/// Comptes qui peuvent lire un jet ; le MJ en fait toujours partie.
List<String> lecteursDuJet(
  Campagne c,
  VisibiliteJet visibilite, {
  required String auteur,
  String? cible,
}) =>
    switch (visibilite) {
      VisibiliteJet.tous => [c.mj, ...c.joueurs],
      VisibiliteJet.mjEtAuteur => {c.mj, auteur}.toList(),
      VisibiliteJet.mjSeul => [c.mj],
      VisibiliteJet.unJoueur => {c.mj, if (cible != null) cible}.toList(),
    };

/// Un jet de dés d'une séance.
/// Nature d'un jet : donne son icône dans les logs de la séance.
enum GenreJet {
  libre('Jet de dés'),
  attaque('Attaque'),
  degats('Dégâts'),
  sort('Sort'),
  test('Test de caractéristique'),
  // Changement de lieu par le MJ (21/11/2026) : ligne sans dés.
  lieu('Changement de lieu');

  const GenreJet(this.libelle);

  final String libelle;

  static GenreJet depuisCode(Object? code) {
    for (final g in values) {
      if (g.name == code) return g;
    }
    return libre;
  }
}

class JetSeance {
  const JetSeance({
    this.id = '',
    required this.auteur,
    required this.auteurNom,
    required this.libelle,
    required this.detail,
    required this.total,
    required this.date,
    required this.seance,
    required this.lecteurs,
    this.visibilite = VisibiliteJet.tous,
    this.cible = '',
    this.genre = GenreJet.libre,
    this.mode = ModeJeu.exploration,
    this.manche = 1,
    this.attaquant = '',
    this.caCible,
    this.touche,
    this.sansComparaison = '',
    this.serveur,
    this.invocation = '',
    this.nombre = 1,
    this.tours,
    this.renvoi = '',
    this.action = false,
    this.critique = '',
    this.ciblesIds = const [],
    this.contact = false,
  });

  /// Cibles visées (uid ou id de créature, 27/11/2026) et attaque au
  /// contact : pour proposer une réaction (Contre-attaque, Riposte).
  final List<String> ciblesIds;
  final bool contact;

  /// Critique d'un jet de d20 (26/11/2026) : « reussite », « echec » ou
  /// vide. Noté dans les notes de séance par le MJ.
  final String critique;
  static const critiqueReussite = 'reussite';
  static const critiqueEchec = 'echec';

  /// Jet qui commence une action du tour (attaque, sort, compétence),
  /// compté dans la limite d'actions par tour (20/11/2026).
  final bool action;

  final String id;
  final String auteur;
  final String auteurNom;

  /// « 2d6 », « Test de FOR ».
  final String libelle;

  /// « 3 + 5 + 2 ».
  final String detail;
  final int total;
  final DateTime date;

  /// Numéro de la séance.
  final int seance;
  final List<String> lecteurs;
  final VisibiliteJet visibilite;

  /// Cible d'une attaque ou d'un sort (nom affiché) ; vide : aucune.
  final String cible;
  final GenreJet genre;

  /// Mode de jeu et manche au moment du jet : sections des logs.
  final ModeJeu mode;
  final int manche;

  /// Qui attaque (uid ou id de créature) ; vide : jet sans attaquant.
  final String attaquant;

  /// Attaque comparée à la CA de la cible ; `null` : pas de comparaison.
  final int? caCible;
  final bool? touche;

  /// Attaque qui n'a pas pu être comparée : la raison (« CA inconnue »).
  final String sansComparaison;

  /// Invocation temporaire demandée au MJ (fiche du bestiaire), [nombre]
  /// créatures pendant [tours] tours ; vide : pas d'invocation.
  final String invocation;
  final int nombre;
  final int? tours;

  /// Invocation que son lanceur renvoie avant la fin (id de la créature de
  /// la partie) ; vide : rien à renvoyer.
  final String renvoi;

  /// « Touché », « Raté » (la CA de la cible reste toujours cachée), ou pourquoi l'attaque
  /// n'a pas été comparée ; vide : ce jet n'est pas une attaque.
  String get resultatCible => switch (touche) {
        null => sansComparaison,
        true => 'Touché',
        false => 'Raté',
      };

  /// Dés et bonus ou malus séparés : « 3 + 5 +2 » → (« 3 + 5 », « +2 »).
  /// Le modificateur est vide quand il n'y en a pas.
  ({String des, String modificateur}) get decomposition {
    final m = RegExp(r'^(.*\S)\s([+−-]\d+)$').firstMatch(detail);
    return m == null
        ? (des: detail, modificateur: '')
        : (des: m[1]!, modificateur: m[2]!);
  }

  Map<String, dynamic> versJson() => {
        'auteur': auteur,
        'auteurNom': auteurNom,
        'libelle': libelle,
        'detail': detail,
        'total': total,
        'date': date.toIso8601String(),
        'seance': seance,
        'lecteurs': lecteurs,
        'visibilite': visibilite.name,
        if (cible.isNotEmpty) 'cible': cible,
        'genre': genre.name,
        'mode': mode.name,
        'manche': manche,
        if (attaquant.isNotEmpty) 'attaquant': attaquant,
        if (caCible != null) 'caCible': caCible,
        if (touche != null) 'touche': touche,
        if (sansComparaison.isNotEmpty) 'sansComparaison': sansComparaison,
        if (invocation.isNotEmpty) 'invocation': invocation,
        if (invocation.isNotEmpty) 'nombre': nombre,
        if (tours != null) 'tours': tours,
        if (renvoi.isNotEmpty) 'renvoi': renvoi,
        if (action) 'action': true,
        if (critique.isNotEmpty) 'critique': critique,
        if (ciblesIds.isNotEmpty) 'ciblesIds': ciblesIds,
        if (contact) 'contact': true,
      };

  /// Heure du serveur (20/11/2026), pour classer les logs de tous les
  /// appareils dans le même ordre ; `null` tant que le serveur n'a pas
  /// répondu (jet qu'on vient d'écrire) ou pour un ancien jet.
  final DateTime? serveur;

  /// Heure retenue pour classer et afficher : celle du serveur, sinon celle
  /// de l'appareil qui a lancé.
  DateTime get heure => serveur ?? date;

  factory JetSeance.depuisJson(String id, Map<String, dynamic> j) => JetSeance(
        id: id,
        serveur: DateTime.tryParse('${j['serveur'] ?? ''}'),
        auteur: j['auteur'] as String? ?? '',
        auteurNom: j['auteurNom'] as String? ?? '',
        libelle: j['libelle'] as String? ?? '',
        detail: j['detail'] as String? ?? '',
        total: (j['total'] as num?)?.toInt() ?? 0,
        date: DateTime.tryParse('${j['date']}') ?? DateTime(2026),
        seance: (j['seance'] as num?)?.toInt() ?? 0,
        lecteurs: [for (final u in j['lecteurs'] as List? ?? const []) '$u'],
        visibilite: VisibiliteJet.depuisCode(j['visibilite']),
        cible: j['cible'] as String? ?? '',
        genre: GenreJet.depuisCode(j['genre']),
        mode: ModeJeu.depuisCode(j['mode']),
        manche: (j['manche'] as num?)?.toInt() ?? 1,
        attaquant: j['attaquant'] as String? ?? '',
        caCible: (j['caCible'] as num?)?.toInt(),
        touche: j['touche'] as bool?,
        sansComparaison: j['sansComparaison'] as String? ?? '',
        invocation: j['invocation'] as String? ?? '',
        nombre: (j['nombre'] as num?)?.toInt() ?? 1,
        tours: (j['tours'] as num?)?.toInt(),
        renvoi: j['renvoi'] as String? ?? '',
        action: j['action'] as bool? ?? false,
        critique: j['critique'] as String? ?? '',
        ciblesIds: [for (final x in j['ciblesIds'] as List? ?? const []) '$x'],
        contact: j['contact'] as bool? ?? false,
      );

  /// Ligne des notes de séance d'un critique (26/11/2026) : « Réussite
  /// critique : Brom · Toucher CaC · Hache → Chef des bandits (Touché) ».
  String get ligneCritique => [
        critique == critiqueEchec ? 'Échec critique' : 'Réussite critique',
        ' : $auteurNom · $libelle',
        if (cible.isNotEmpty) ' → $cible',
        if (resultatCible.isNotEmpty) ' ($resultatCible)',
      ].join();
}

/// Réaction proposée après une attaque ratée (27/11/2026) : [reagit] (uid
/// du PJ ou id de la créature) peut utiliser [competence] contre
/// [attaquant] ; [ecart] : de combien l'attaque a raté sa CA.
class ReactionProposee {
  const ReactionProposee({
    required this.competence,
    required this.reagit,
    required this.nomReagit,
    required this.attaquant,
    required this.nomAttaquant,
    required this.attaque,
    this.ecart,
    this.condition = '',
  });

  /// Condition de la réaction (1/12/2026), rappelée dans la fenêtre.
  final String condition;

  final String competence;
  final String reagit;
  final String nomReagit;
  final String attaquant;
  final String nomAttaquant;
  final String attaque;
  final int? ecart;
}

/// Camp d'une cible vu de celui qui agit (fenêtre de cibles, 19/11/2026).
enum CampCible { soi, allie, neutre, ennemi }

/// Une cible proposée : id (uid d'un joueur ou id de créature), nom, camp.
typedef CibleSeance = ({String id, String nom, CampCible camp});

/// Type des « dégâts » qui rendent des PV (sorts de soin, 19/11/2026).
const kTypeSoin = 'soin';

/// Attaque contre la CA (règle du 07/11/2026) : total ≥ CA ; un 20 naturel
/// touche toujours, un 1 naturel rate toujours.
bool attaqueTouche({
  required int naturel,
  required int total,
  required int ca,
}) =>
    naturel == 20 || (naturel != 1 && total >= ca);

/// Dégâts à appliquer, en attente chez celui qui peut les écrire : le joueur
/// pour sa propre fiche, le MJ pour une créature.
class DegatsSeance {
  const DegatsSeance({
    this.id = '',
    required this.cible,
    required this.destinataire,
    required this.auteur,
    required this.montant,
    required this.source,
    this.type = 'physique',
    this.difficulteEsquive,
    this.moitieSiEsquive = false,
  });

  final String id;

  /// Attaque sans jet d'attaque (souffle, bond…) : le joueur visé fait
  /// d'abord un jet d'esquive contre cette difficulté, donnée par le MJ.
  final int? difficulteEsquive;

  /// Esquive réussie : moitié des dégâts (cas par défaut) ; sinon, aucun
  /// dégât (attaque dont la note le précise, voir [esquiveDonneMoitie]).
  final bool moitieSiEsquive;

  DegatsSeance copie({String? id, int? montant}) => DegatsSeance(
        id: id ?? this.id,
        cible: cible,
        destinataire: destinataire,
        auteur: auteur,
        montant: montant ?? this.montant,
        source: source,
        type: type,
        difficulteEsquive: difficulteEsquive,
        moitieSiEsquive: moitieSiEsquive,
      );

  /// uid du joueur, ou id de la créature.
  final String cible;

  /// Compte qui applique les dégâts.
  final String destinataire;
  final String auteur;
  final int montant;

  /// « Loup · Morsure · dégâts ».
  final String source;

  /// Type de dégâts, comparé à la RD de la cible.
  final String type;

  Map<String, dynamic> versJson() => {
        'cible': cible,
        'destinataire': destinataire,
        'auteur': auteur,
        'montant': montant,
        'source': source,
        'type': type,
        if (difficulteEsquive != null) 'esquive': difficulteEsquive,
        if (moitieSiEsquive) 'moitie': true,
      };

  factory DegatsSeance.depuisJson(String id, Map<String, dynamic> j) =>
      DegatsSeance(
        id: id,
        cible: j['cible'] as String? ?? '',
        destinataire: j['destinataire'] as String? ?? '',
        auteur: j['auteur'] as String? ?? '',
        montant: (j['montant'] as num?)?.toInt() ?? 0,
        source: j['source'] as String? ?? '',
        type: j['type'] as String? ?? 'physique',
        difficulteEsquive: (j['esquive'] as num?)?.toInt(),
        moitieSiEsquive: j['moitie'] as bool? ?? false,
      );
}

/// Présence d'un joueur dans la séance : son application le signale en
/// entrant, en sortant et toutes les 3 minutes. Sans nouvelle depuis
/// [delaiAbsence] (app fermée, plus de connexion) : absent. Un jet de dés
/// récent compte aussi comme signe de vie.
class PresenceSeance {
  const PresenceSeance({required this.vu, this.present = true});

  /// Intervalle entre deux signaux (moins d'écritures Firebase).
  static const Duration intervalle = Duration(minutes: 3);

  /// Deux signaux manqués, avec une marge.
  static const Duration delaiAbsence = Duration(minutes: 7);

  final DateTime vu;

  /// `false` : le joueur a quitté la séance.
  final bool present;

  bool estLa(DateTime maintenant) =>
      present && maintenant.difference(vu) < delaiAbsence;

  Map<String, dynamic> versJson() => {
        'vu': vu.toIso8601String(),
        'present': present,
      };

  factory PresenceSeance.depuisJson(Map<String, dynamic> j) => PresenceSeance(
        vu: DateTime.tryParse('${j['vu']}') ?? DateTime(2026),
        present: j['present'] as bool? ?? false,
      );
}

/// Message privé entre le MJ et un joueur.
class MessageSeance {
  const MessageSeance({
    this.id = '',
    required this.de,
    required this.joueur,
    required this.mj,
    required this.texte,
    required this.date,
    this.seance = 0,
    this.conversation = '',
  });

  final String id;

  /// Conversation (20/11/2026) : vide = MJ ↔ [joueur] ; [general] = toute
  /// la table ; « pj:a|b » = deux joueurs entre eux ([entrePj]).
  final String conversation;

  static const general = 'general';

  /// Conversation privée entre deux joueurs (ordre des uid sans importance).
  static String entrePj(String a, String b) {
    final l = [a, b]..sort();
    return 'pj:${l[0]}|${l[1]}';
  }

  /// Clé de la conversation : uid du joueur (avec le MJ), [general] ou
  /// « pj:a|b ».
  String get cle => conversation.isEmpty ? joueur : conversation;

  /// Comptes qui lisent le message ; vide pour la conversation générale
  /// (toute la table).
  List<String> get participants => conversation == general
      ? const []
      : conversation.startsWith('pj:')
          ? conversation.substring(3).split('|')
          : [mj, joueur];

  /// Numéro de la séance où le message a été écrit (0 : ancien message,
  /// d'avant le 08/11/2026).
  final int seance;

  /// Compte qui écrit.
  final String de;

  /// Joueur de la conversation.
  final String joueur;

  /// MJ de la campagne.
  final String mj;
  final String texte;
  final DateTime date;

  Map<String, dynamic> versJson() => {
        'de': de,
        'joueur': joueur,
        'mj': mj,
        'participants': participants,
        'texte': texte,
        'date': date.toIso8601String(),
        if (seance > 0) 'seance': seance,
        if (conversation.isNotEmpty) 'conversation': conversation,
      };

  factory MessageSeance.depuisJson(String id, Map<String, dynamic> j) =>
      MessageSeance(
        id: id,
        de: j['de'] as String? ?? '',
        joueur: j['joueur'] as String? ?? '',
        mj: j['mj'] as String? ?? '',
        texte: j['texte'] as String? ?? '',
        date: DateTime.tryParse('${j['date']}') ?? DateTime(2026),
        seance: (j['seance'] as num?)?.toInt() ?? 0,
        conversation: j['conversation'] as String? ?? '',
      );
}

/// Esquive réussie contre une attaque sans jet d'attaque : moitié des dégâts
/// par défaut (décision du 10/11/2026), sauf si la note de l'attaque dit
/// qu'elle ne fait alors rien (« esquive réussie = rien », « aucun dégât »).
bool esquiveDonneMoitie(String note) {
  final n = note.toLowerCase();
  return !(RegExp(r'esquive réussie\s*[=:]\s*rien').hasMatch(n) ||
      n.contains('aucun dégât') ||
      n.contains('annule'));
}
