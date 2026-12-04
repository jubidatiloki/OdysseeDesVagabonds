/// Carte (plan, région, donjon…) d'une campagne, importée par le MJ
/// (16/11/2026). L'image (JPEG réduit) est rangée à part, en un ou
/// plusieurs morceaux, et n'est lue qu'à l'ouverture de la carte : la liste
/// des cartes reste légère.
class CarteCampagne {
  const CarteCampagne({
    required this.id,
    required this.nom,
    required this.largeur,
    required this.hauteur,
    required this.octets,
    this.morceaux = 1,
    this.diffusee = false,
    required this.ajouteeLe,
    this.grille = false,
    this.colonnes = colonnesParDefaut,
    this.epaisseur = 1,
    this.decalageX = 0,
    this.decalageY = 0,
    this.brouillard = const {},
    this.visiblePour = const [],
  });

  /// Montrée seulement à certains PJ (4/12/2026) : leurs comptes, quand la
  /// carte n'est pas [diffusee] à tous.
  final List<String> visiblePour;

  /// Montrée à quelques PJ seulement.
  bool get restreinte => !diffusee && visiblePour.isNotEmpty;

  /// Visible de ce PJ : diffusée à tous, ou montrée à lui.
  bool visiblePar(String uid) => diffusee || visiblePour.contains(uid);

  /// Nombre maximum de PJ à qui la montrer.
  static const int visiblePourMax = 12;

  /// Brouillard de guerre (4/12/2026) : cases de la grille ([GrilleCarte])
  /// cachées aux PJ. Effacé quand le nombre de cases change.
  final Set<int> brouillard;

  /// Décalage de la grille (26/11/2026), en pourcentage d'une case
  /// (0 à [decalageMax]) : horizontal et vertical.
  final int decalageX;
  final int decalageY;
  static const int decalageMax = 99;

  /// Épaisseur des traits de la grille (22/11/2026), de 1 à [epaisseurMax].
  final int epaisseur;
  static const int epaisseurMax = 8;

  /// Grille d'échelle (22/11/2026) : affichée sur la carte, pour tous.
  final bool grille;

  /// Nombre de cases sur la largeur de l'image (cases carrées).
  final int colonnes;
  static const int colonnesMin = 2;
  static const int colonnesMax = 80;
  static const int colonnesParDefaut = 20;

  /// Nombre maximum de cartes par campagne.
  static const int maxParCampagne = 30;

  /// Longueur maximum d'un nom.
  static const int longueurNomMax = 80;

  final String id;
  final String nom;

  /// Taille de l'image, en pixels.
  final int largeur;
  final int hauteur;

  /// Poids de l'image, en octets.
  final int octets;

  /// Nombre de morceaux où l'image est rangée.
  final int morceaux;

  /// Montrée aux PJ pendant la séance.
  final bool diffusee;
  final DateTime ajouteeLe;

  /// « 1600 × 1200 · 420 Ko ».
  String get resume => '$largeur × $hauteur · ${(octets / 1024).round()} Ko';

  CarteCampagne copie({
    String? nom,
    bool? diffusee,
    bool? grille,
    int? colonnes,
    int? epaisseur,
    int? decalageX,
    int? decalageY,
    Set<int>? brouillard,
    List<String>? visiblePour,
  }) {
    final cols = (colonnes ?? this.colonnes).clamp(colonnesMin, colonnesMax);
    return CarteCampagne(
      id: id,
      nom: nom ?? this.nom,
      largeur: largeur,
      hauteur: hauteur,
      octets: octets,
      morceaux: morceaux,
      diffusee: diffusee ?? this.diffusee,
      ajouteeLe: ajouteeLe,
      grille: grille ?? this.grille,
      colonnes: cols,
      epaisseur: (epaisseur ?? this.epaisseur).clamp(1, epaisseurMax),
      decalageX: (decalageX ?? this.decalageX).clamp(0, decalageMax),
      decalageY: (decalageY ?? this.decalageY).clamp(0, decalageMax),
      // Autre nombre de cases : les anciennes ne correspondent plus.
      brouillard:
          brouillard ?? (cols != this.colonnes ? const {} : this.brouillard),
      visiblePour: visiblePour ?? this.visiblePour,
    );
  }

  Map<String, dynamic> versJson() => {
        'nom': nom,
        'largeur': largeur,
        'hauteur': hauteur,
        'octets': octets,
        'morceaux': morceaux,
        'diffusee': diffusee,
        'ajouteeLe': ajouteeLe.toIso8601String(),
        'grille': grille,
        'colonnes': colonnes,
        'epaisseur': epaisseur,
        'decalageX': decalageX,
        'decalageY': decalageY,
        if (brouillard.isNotEmpty) 'brouillard': (brouillard.toList()..sort()),
        if (visiblePour.isNotEmpty) 'visiblePour': visiblePour,
      };

  factory CarteCampagne.depuisJson(String id, Map<String, dynamic> j) =>
      CarteCampagne(
        id: id,
        nom: j['nom'] as String? ?? 'Carte',
        largeur: (j['largeur'] as num?)?.toInt() ?? 0,
        hauteur: (j['hauteur'] as num?)?.toInt() ?? 0,
        octets: (j['octets'] as num?)?.toInt() ?? 0,
        morceaux: (j['morceaux'] as num?)?.toInt() ?? 1,
        diffusee: j['diffusee'] as bool? ?? false,
        visiblePour: [
          for (final u in j['visiblePour'] as List? ?? const [])
            if (u is String) u,
        ],
        ajouteeLe: DateTime.tryParse(j['ajouteeLe'] as String? ?? '') ??
            DateTime(2026),
        grille: j['grille'] as bool? ?? false,
        colonnes: ((j['colonnes'] as num?)?.toInt() ?? colonnesParDefaut)
            .clamp(colonnesMin, colonnesMax),
        epaisseur:
            ((j['epaisseur'] as num?)?.toInt() ?? 1).clamp(1, epaisseurMax),
        decalageX:
            ((j['decalageX'] as num?)?.toInt() ?? 0).clamp(0, decalageMax),
        decalageY:
            ((j['decalageY'] as num?)?.toInt() ?? 0).clamp(0, decalageMax),
        brouillard: {
          for (final e in j['brouillard'] as List<dynamic>? ?? const [])
            if (e is num) e.toInt(),
        },
      );

  /// Nom propre : sans espaces en trop, sans extension de fichier, pas
  /// vide, et pas trop long.
  static String nomPropre(String nom) {
    var n = nom.trim().replaceFirst(
          RegExp(r'\.(png|jpe?g)$', caseSensitive: false),
          '',
        );
    if (n.isEmpty) n = 'Carte';
    return n.length > longueurNomMax ? n.substring(0, longueurNomMax) : n;
  }
}

/// Pion posé sur une carte (20/11/2026) : l'icône d'un personnage ou d'une
/// créature, avec son nom au-dessus. Un pion par personnage ou créature et
/// par carte : son id est celui du personnage (uid du joueur) ou de la
/// créature de la partie. Position relative à l'image (0 à 1), pour qu'elle
/// tienne quelle que soit la taille de l'écran.
class PionCarte {
  const PionCarte({
    required this.id,
    required this.nom,
    required this.personnage,
    this.proprietaire = '',
    this.allie = false,
    this.neutre = false,
    this.classeId = '',
    this.raceId = '',
    this.element = '',
    this.famille = '',
    this.x = 0.5,
    this.y = 0.5,
    this.preparee = false,
  });

  final String id;
  final String nom;

  /// Créature préparée par le MJ (4/12/2026) : cachée aux PJ hors séance ;
  /// en séance, elle suit la créature de la partie.
  final bool preparee;

  /// Personnage d'un joueur ; sinon, créature.
  final bool personnage;

  /// Joueur à qui il appartient (son personnage, ses compagnons et
  /// invocations) ; vide : créature du MJ.
  final String proprietaire;

  /// Du côté des PJ (personnage, compagnon, allié joué par le MJ).
  final bool allie;

  /// Créature neutre (21/11/2026) : contour gris.
  final bool neutre;

  /// Icône d'un personnage : classe, race, élément du draconien.
  final String classeId;
  final String raceId;
  final String element;

  /// Icône d'une créature : sa famille du bestiaire.
  final String famille;

  /// Position, de 0 (gauche, haut) à 1 (droite, bas).
  final double x;
  final double y;

  PionCarte deplace(double x, double y) => PionCarte(
        id: id,
        nom: nom,
        personnage: personnage,
        proprietaire: proprietaire,
        allie: allie,
        neutre: neutre,
        classeId: classeId,
        raceId: raceId,
        element: element,
        famille: famille,
        x: x.clamp(0.0, 1.0),
        y: y.clamp(0.0, 1.0),
        preparee: preparee,
      );

  Map<String, dynamic> versJson() => {
        'nom': nom,
        'personnage': personnage,
        'proprietaire': proprietaire,
        'allie': allie,
        if (neutre) 'neutre': true,
        if (classeId.isNotEmpty) 'classeId': classeId,
        if (raceId.isNotEmpty) 'raceId': raceId,
        if (element.isNotEmpty) 'element': element,
        if (famille.isNotEmpty) 'famille': famille,
        if (preparee) 'preparee': true,
        'x': x,
        'y': y,
      };

  factory PionCarte.depuisJson(String id, Map<String, dynamic> j) => PionCarte(
        id: id,
        nom: j['nom'] as String? ?? '',
        personnage: j['personnage'] as bool? ?? false,
        proprietaire: j['proprietaire'] as String? ?? '',
        allie: j['allie'] as bool? ?? false,
        neutre: j['neutre'] as bool? ?? false,
        classeId: j['classeId'] as String? ?? '',
        raceId: j['raceId'] as String? ?? '',
        element: j['element'] as String? ?? '',
        famille: j['famille'] as String? ?? '',
        x: ((j['x'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
        y: ((j['y'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
        preparee: j['preparee'] as bool? ?? false,
      );
}

/// Cases de la grille d'une carte (4/12/2026), pour le brouillard de
/// guerre : mêmes traits que la grille affichée (décalage compris). Les
/// bords coupés par le décalage forment des cases à part entière.
class GrilleCarte {
  factory GrilleCarte(CarteCampagne carte) {
    final pasX = 1 / carte.colonnes;
    final pasY = carte.largeur > 0 && carte.hauteur > 0
        ? carte.largeur / carte.hauteur / carte.colonnes
        : pasX;
    final x0 = pasX * carte.decalageX / 100;
    final y0 = pasY * carte.decalageY / 100;
    return GrilleCarte._(
      pasX,
      pasY,
      x0,
      y0,
      carte.colonnes + 1,
      ((1 - y0) / pasY).ceil() + 1,
    );
  }

  const GrilleCarte._(
    this._pasX,
    this._pasY,
    this._x0,
    this._y0,
    this.colonnes,
    this.lignes,
  );

  /// Taille d'une case et décalage, en part de la largeur et de la hauteur
  /// de l'image.
  final double _pasX;
  final double _pasY;
  final double _x0;
  final double _y0;

  /// Cases sur la largeur et sur la hauteur (bords compris).
  final int colonnes;
  final int lignes;

  /// Nombre de cases.
  int get total => colonnes * lignes;

  /// Case sous un point de l'image (0 à 1).
  int caseDe(double x, double y) {
    final c = ((x - _x0) / _pasX).floor() + 1;
    final l = ((y - _y0) / _pasY).floor() + 1;
    return l.clamp(0, lignes - 1) * colonnes + c.clamp(0, colonnes - 1);
  }

  /// Rectangle d'une case, en part de l'image (0 à 1), coupé aux bords.
  ({double gauche, double haut, double droite, double bas}) rectDe(int i) {
    final c = i % colonnes;
    final l = i ~/ colonnes;
    double borne(double v) => v.clamp(0.0, 1.0);
    return (
      gauche: borne(_x0 + (c - 1) * _pasX),
      haut: borne(_y0 + (l - 1) * _pasY),
      droite: borne(_x0 + c * _pasX),
      bas: borne(_y0 + l * _pasY),
    );
  }
}

/// Marqueur posé par le MJ sur une carte (4/12/2026) : nuage de fumée,
/// feu, piège… visible de tous, sur une ou plusieurs cases.
enum TypeMarqueur {
  fumee('Nuage de fumée'),
  feu('Feu'),
  glace('Glace'),
  eau('Eau'),
  tenebres('Ténèbres'),
  lumiere('Lumière'),
  poison('Poison'),
  magie('Zone magique'),
  piege('Piège'),
  objectif('Objectif');

  const TypeMarqueur(this.libelle);
  final String libelle;

  static TypeMarqueur depuisCode(Object? code) {
    for (final t in values) {
      if (t.name == code) return t;
    }
    return fumee;
  }
}

class MarqueurCarte {
  const MarqueurCarte({
    required this.id,
    required this.type,
    this.x = 0.5,
    this.y = 0.5,
    this.taille = 2,
  });

  final String id;
  final TypeMarqueur type;

  /// Centre, de 0 à 1 (comme les pions).
  final double x;
  final double y;

  /// Diamètre, en cases de la grille (1 à [tailleMax]).
  final int taille;
  static const int tailleMax = 8;

  MarqueurCarte copie({double? x, double? y, int? taille}) => MarqueurCarte(
        id: id,
        type: type,
        x: (x ?? this.x).clamp(0.0, 1.0),
        y: (y ?? this.y).clamp(0.0, 1.0),
        taille: (taille ?? this.taille).clamp(1, tailleMax),
      );

  Map<String, dynamic> versJson() => {
        'type': type.name,
        'x': x,
        'y': y,
        'taille': taille,
      };

  factory MarqueurCarte.depuisJson(String id, Map<String, dynamic> j) =>
      MarqueurCarte(
        id: id,
        type: TypeMarqueur.depuisCode(j['type']),
        x: ((j['x'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
        y: ((j['y'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
        taille: ((j['taille'] as num?)?.toInt() ?? 2).clamp(1, tailleMax),
      );
}

/// Endroit pointé sur une carte (4/12/2026) : un signal montré à tous
/// pendant [duree], avec le nom de qui l'a fait. Un par compte (son uid).
class SignalCarte {
  const SignalCarte({
    required this.id,
    required this.nom,
    required this.x,
    required this.y,
    required this.date,
  });

  static const Duration duree = Duration(seconds: 5);

  final String id;
  final String nom;
  final double x;
  final double y;
  final DateTime date;

  Map<String, dynamic> versJson() => {
        'nom': nom,
        'x': x,
        'y': y,
        'date': date.toIso8601String(),
      };

  factory SignalCarte.depuisJson(String id, Map<String, dynamic> j) =>
      SignalCarte(
        id: id,
        nom: j['nom'] as String? ?? '',
        x: ((j['x'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
        y: ((j['y'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime(2026),
      );
}
