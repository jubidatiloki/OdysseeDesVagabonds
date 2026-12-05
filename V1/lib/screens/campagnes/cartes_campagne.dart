import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../data/campagnes.dart';
import '../../data/image_carte.dart';
import '../../models/bonus_seance.dart';
import '../../models/campagne.dart';
import '../../models/carte_campagne.dart';
import '../../models/creature.dart';
import '../../models/seance.dart';
import '../../state/seance_controller.dart';
import '../../theme.dart';
import '../../widgets/cadre_classe.dart';
import '../../widgets/infos_creature.dart';
import '../../widgets/consultation.dart';
import '../bestiaire_screen.dart';
import 'campagnes_screen.dart';

/// Fichier choisi par le MJ : nom et contenu.
typedef FichierImage = ({String nom, List<int> octets});

/// Ouvre le sélecteur de fichiers (PNG ou JPEG).
Future<FichierImage?> choisirImage() async {
  final r = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['png', 'jpg', 'jpeg'],
    withData: true,
  );
  final f = r?.files.singleOrNull;
  final octets = f?.bytes;
  if (f == null || octets == null) return null;
  return (nom: f.name, octets: octets);
}

/// Cartes d'une campagne, côté MJ (16/11/2026) : consulter, ajouter,
/// renommer, supprimer ; pendant une séance, diffuser aux PJ.
class GestionCartes extends StatefulWidget {
  const GestionCartes({
    super.key,
    required this.contexte,
    required this.campagne,
    this.enSeance = false,
    this.choisirFichier = choisirImage,
  });

  final ContexteCampagnes contexte;
  final Campagne campagne;

  /// Pendant une séance : interrupteur « Diffuser aux PJ ».
  final bool enSeance;

  /// Sélecteur de fichier (remplacé dans les tests).
  final Future<FichierImage?> Function() choisirFichier;

  @override
  State<GestionCartes> createState() => _GestionCartesState();
}

class _GestionCartesState extends State<GestionCartes> {
  /// Un seul abonnement (les informations des cartes, pas les images).
  late final Stream<List<CarteCampagne>>? _cartes =
      widget.contexte.campagnes.serviceActuel?.ecouterCartes(widget.campagne);

  /// Ajout en cours : étape affichée (réduction, envoi) ; `null` : aucun.
  String? _etape;
  bool get _occupe => _etape != null;

  static String _poids(int octets) => octets >= 1024 * 1024
      ? '${(octets / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo'
      : '${(octets / 1024).round()} Ko';

  void _message(String texte) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texte)));

  Future<String?> _demanderNom(String titre, String initial) =>
      showDialog<String>(
        context: context,
        builder: (context) => _DialogueNom(titre: titre, initial: initial),
      );

  Future<void> _ajouter() async {
    final f = await widget.choisirFichier();
    if (f == null || !mounted) return;
    final nom = await _demanderNom(
      'Nom de la carte',
      CarteCampagne.nomPropre(f.nom),
    );
    if (nom == null || !mounted) return;
    final propre = CarteCampagne.nomPropre(nom);
    setState(() => _etape =
        '« $propre » : réduction de l\'image (${_poids(f.octets.length)})…');
    String? erreur;
    try {
      final image = await ImageCarte.preparer(
        f.octets is Uint8List
            ? f.octets as Uint8List
            : Uint8List.fromList(f.octets),
      );
      if (!mounted) return;
      setState(() => _etape =
          '« $propre » : envoi en ligne (${_poids(image.jpeg.length)})…');
      erreur = await widget.contexte.campagnes.agir(
        (s) => s.ajouterCarte(
          widget.campagne,
          nom: nom,
          image: image.jpeg,
          largeur: image.largeur,
          hauteur: image.hauteur,
        ),
      );
    } on ErreurCampagne catch (e) {
      erreur = e.message;
    }
    if (!mounted) return;
    setState(() => _etape = null);
    _message(erreur ?? 'Carte « $propre » ajoutée.');
  }

  Future<void> _renommer(CarteCampagne c) async {
    final nom = await _demanderNom('Renommer la carte', c.nom);
    if (nom == null || nom.trim() == c.nom) return;
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.modifierCarte(widget.campagne, c.copie(nom: nom)));
    if (erreur != null && mounted) _message(erreur);
  }

  Future<void> _supprimer(CarteCampagne c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer « ${c.nom} » ?'),
        content: Text(c.diffusee
            ? 'Elle est diffusée : les PJ ne la verront plus. '
                'C\'est définitif.'
            : 'C\'est définitif.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('confirmer-suppression-carte'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.supprimerCarte(widget.campagne, c));
    if (mounted) _message(erreur ?? 'Carte supprimée.');
  }

  Future<void> _diffuser(CarteCampagne c, bool oui) async {
    final erreur = await widget.contexte.campagnes.agir((s) => s.modifierCarte(
        widget.campagne, c.copie(diffusee: oui, visiblePour: const [])));
    if (erreur != null && mounted) _message(erreur);
  }

  @override
  Widget build(BuildContext context) {
    final flux = _cartes;
    if (flux == null) {
      return const Center(
          child: TexteAVenir('Connecte-toi pour gérer '
              'les cartes.'));
    }
    final theme = Theme.of(context);
    return StreamBuilder<List<CarteCampagne>>(
      stream: flux,
      builder: (context, instantane) {
        final cartes = instantane.data ?? const <CarteCampagne>[];
        final plein = cartes.length >= CarteCampagne.maxParCampagne;
        return LargeurLimitee(
          child: ListView(
            key: const Key('gestion-cartes'),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.enSeance
                    ? 'Diffuse une carte : elle apparaît dans la liste des PJ.'
                    : 'Plans, régions, donjons : importe tes cartes (PNG ou '
                        'JPEG). Elles se diffusent aux PJ pendant la séance.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cartes (${cartes.length}/'
                      '${CarteCampagne.maxParCampagne})',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('ajouter-carte'),
                    onPressed: _occupe || plein ? null : _ajouter,
                    icon: _occupe
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(_occupe ? 'En cours…' : 'Ajouter'),
                  ),
                ],
              ),
              // Ajout en cours : étape et barre d'attente (16/11/2026).
              if (_etape case final etape?)
                Card(
                  key: const Key('envoi-carte'),
                  margin: const EdgeInsets.only(top: 8),
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.cloud_upload_outlined,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                etape,
                                key: const Key('etape-envoi-carte'),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const LinearProgressIndicator(),
                        const SizedBox(height: 4),
                        Text(
                          'Reste sur cette page jusqu\'à la fin.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              if (plein)
                Text(
                  'Nombre maximum atteint : supprime une carte pour en '
                  'ajouter une.',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              const SizedBox(height: 8),
              if (cartes.isEmpty)
                const TexteAVenir('Aucune carte pour l\'instant.'),
              for (final c in cartes)
                Card(
                  key: Key('ligne-carte-${c.id}'),
                  child: ListTile(
                    leading: Icon(
                      Icons.map_outlined,
                      color: c.diffusee && widget.enSeance
                          ? theme.colorScheme.primary
                          : null,
                    ),
                    title: Text(c.nom, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      widget.enSeance && c.diffusee
                          ? '${c.resume} · diffusée'
                          : c.resume,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => ouvrirCarte(
                      context,
                      widget.contexte,
                      widget.campagne,
                      c,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.enSeance)
                          Tooltip(
                            message: c.diffusee
                                ? 'Retirer aux PJ'
                                : 'Diffuser aux PJ',
                            child: Switch(
                              key: Key('diffuser-${c.id}'),
                              value: c.diffusee,
                              onChanged: (v) => _diffuser(c, v),
                            ),
                          ),
                        PopupMenuButton<String>(
                          key: Key('menu-carte-${c.id}'),
                          tooltip: 'Plus',
                          onSelected: (v) =>
                              v == 'renommer' ? _renommer(c) : _supprimer(c),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              key: Key('renommer-carte'),
                              value: 'renommer',
                              child: Text('Renommer'),
                            ),
                            PopupMenuItem(
                              key: Key('supprimer-carte'),
                              value: 'supprimer',
                              child: Text('Supprimer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Nom d'une carte (ajout, renommage).
class _DialogueNom extends StatefulWidget {
  const _DialogueNom({required this.titre, required this.initial});

  final String titre;
  final String initial;

  @override
  State<_DialogueNom> createState() => _DialogueNomState();
}

class _DialogueNomState extends State<_DialogueNom> {
  late final _champ = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _champ.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.titre),
        content: TextField(
          key: const Key('nom-carte'),
          controller: _champ,
          autofocus: true,
          maxLength: CarteCampagne.longueurNomMax,
          decoration: const InputDecoration(labelText: 'Nom'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('valider-nom-carte'),
            onPressed: () => Navigator.pop(context, _champ.text),
            child: const Text('Valider'),
          ),
        ],
      );
}

/// Ouvre une carte en grand (zoom avec deux doigts ou la molette).
void ouvrirCarte(
  BuildContext context,
  ContexteCampagnes contexte,
  Campagne campagne,
  CarteCampagne carte,
) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(carte.nom)),
          body: VueCarte(
            contexte: contexte,
            campagne: campagne,
            carte: carte,
          ),
        ),
      ),
    );

/// Image d'une carte, lue une seule fois puis gardée en mémoire (la relire
/// ne coûte rien) ; zoomable. Pions des personnages et des créatures posés
/// dessus (20/11/2026) : [seance] donnée, on peut en ajouter ; on déplace
/// (glisser) et retire (toucher) ceux qu'on a le droit de gérer.
class VueCarte extends StatefulWidget {
  const VueCarte({
    super.key,
    required this.contexte,
    required this.campagne,
    required this.carte,
    this.seance,
  });

  final ContexteCampagnes contexte;
  final Campagne campagne;
  final CarteCampagne carte;

  /// Séance en cours : personnages et créatures qu'on peut poser.
  final SeanceController? seance;

  @override
  State<VueCarte> createState() => _VueCarteState();
}

class _VueCarteState extends State<VueCarte> {
  late Future<Uint8List> _image = _lire();
  late Stream<List<PionCarte>>? _pions = _ecouterPions();

  /// Marqueurs, signaux et créatures préparées (4/12/2026), suivis en
  /// direct.
  final List<StreamSubscription<void>> _abonnements = [];
  List<MarqueurCarte> _marqueurs = const [];
  List<SignalCarte> _signaux = const [];
  List<CreatureSeance> _preparees = const [];

  /// Signaux : date du dernier vu de chacun, et fin de son affichage.
  final Map<String, DateTime> _signauxVus = {};
  final Map<String, Timer> _signauxAffiches = {};
  var _premiersSignaux = true;

  /// Zone de l'image : sert à convertir la position du doigt (zoom compris).
  final _zone = GlobalKey();

  /// Pion en cours de déplacement : sa position provisoire.
  String? _deplace;
  Offset _position = Offset.zero;

  /// MJ : marqueur en cours de déplacement.
  String? _marqueurDeplace;
  Offset _positionMarqueur = Offset.zero;

  /// Grille d'échelle (22/11/2026) : réglage en cours, montré tout de suite
  /// (enregistré en fin de glissement du curseur).
  late bool _grille = widget.carte.grille;
  late int _colonnes = widget.carte.colonnes;
  late int _epaisseur = widget.carte.epaisseur;
  late int _decalageX = widget.carte.decalageX;
  late int _decalageY = widget.carte.decalageY;

  /// Brouillard de guerre (4/12/2026) : cases cachées aux PJ ; MJ : pinceau
  /// actif, et ce que fait le glissement en cours (cacher ou montrer).
  late Set<int> _brouillard = {...widget.carte.brouillard};

  /// Brouillard modifié par le MJ, enregistré après [_delaiBrouillard] sans
  /// autre modification (6/12/2026) : un seul envoi pour tout un coup de
  /// pinceau, pas un par case.
  Timer? _sauvegardeBrouillard;
  var _brouillardEnAttente = false;
  static const _delaiBrouillard = Duration(seconds: 3);
  var _pinceau = false;
  bool? _pinceauCache;

  /// MJ, écran étroit : panneau des réglages ouvert par-dessus la carte.
  var _reglages = false;

  /// MJ (4/12/2026) : à partir de [_largeurFixe], les réglages sont à
  /// droite de la carte ; en dessous, ils s'ouvrent par-dessus.
  var _panneauFixe = false;
  static const double _largeurFixe = 560;

  /// Écran large (5/12/2026) : réglages (MJ) et pions à placer affichés à
  /// côté de la carte, au départ selon le paramètre de la campagne.
  late bool _reglagesLarge = _campagne.parametres.panneauxCarteVisibles;
  late bool _pionsLarge = _campagne.parametres.panneauxCarteVisibles;

  /// Place pour les pions à placer, à gauche de la carte (5/12/2026).
  var _pionsPlace = false;
  static const double _largeurPions = 200;

  /// Largeur du panneau des réglages (plus étroit sous [_largeurCote]).
  static const double _largeurPanneau = 300;
  static const double _largeurPanneauEtroit = 240;
  static const double _largeurCote = 760;

  bool get _reglagesVisibles =>
      _estMj && (_panneauFixe ? _reglagesLarge : _reglages);

  /// Pions que ce compte peut encore poser (en séance).
  List<PionCarte> _libres(List<PionCarte> poses) {
    final deja = {for (final p in poses) p.id};
    return [
      for (final p in widget.seance?.pionsPossibles ?? const <PionCarte>[])
        if (!deja.contains(p.id)) p,
    ];
  }

  /// Pose un pion à un endroit de l'image (glissé depuis la liste), ou au
  /// centre.
  Future<void> _poser(PionCarte p, [Offset? global]) async {
    final s = widget.contexte.campagnes.serviceActuel;
    if (s == null) return;
    final r = global == null ? null : _relative(global);
    final pion = r == null ? p : p.deplace(r.dx, r.dy);
    await _agir(() => s.placerPion(widget.campagne, widget.carte, pion));
  }

  /// Pions à placer (5/12/2026), à gauche de la carte : toucher pour poser
  /// au centre, ou glisser sur la carte.
  Widget _panneauPions(BuildContext context, List<PionCarte> poses) {
    final libres = _libres(poses);
    final theme = Theme.of(context);
    return Material(
      key: const Key('panneau-pions'),
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 0, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Pions à placer',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  key: const Key('fermer-pions'),
                  tooltip: 'Cacher les pions à placer',
                  onPressed: () => setState(() => _pionsLarge = false),
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              libres.isEmpty
                  ? 'Tous tes pions sont sur la carte.'
                  : 'Touche pour poser au centre, ou glisse sur la carte.',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: [
                for (final p in libres)
                  Draggable<PionCarte>(
                    data: p,
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    feedback: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      child: IconePion(
                          pion: p,
                          rayon: 18,
                          moi: widget.contexte.campagnes.uid),
                    ),
                    child: ListTile(
                      key: Key('pion-a-placer-${p.id}'),
                      dense: true,
                      leading: IconePion(
                          pion: p,
                          rayon: 14,
                          moi: widget.contexte.campagnes.uid),
                      title: Text(p.nom, overflow: TextOverflow.ellipsis),
                      onTap: () => _poser(p),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool get _estMj => _campagne.estMj(widget.contexte.campagnes.uid ?? '');

  ServiceCampagnes? get _service => widget.contexte.campagnes.serviceActuel;

  @override
  void initState() {
    super.initState();
    _suivre();
  }

  @override
  void dispose() {
    for (final t in _signauxAffiches.values) {
      t.cancel();
    }
    for (final a in _abonnements) {
      a.cancel();
    }
    // Brouillard pas encore enregistré : enregistré en quittant la carte.
    _sauvegardeBrouillard?.cancel();
    final s = _service;
    if (_brouillardEnAttente && s != null) {
      unawaited(s
          .modifierCarte(widget.campagne, _carteReglee)
          .then((_) {}, onError: (Object _) {}));
    }
    super.dispose();
  }

  void _suivre() {
    for (final a in _abonnements) {
      a.cancel();
    }
    _abonnements.clear();
    final s = _service;
    if (s == null) return;
    _abonnements
      ..add(s.ecouterMarqueurs(widget.campagne, widget.carte).listen((v) {
        if (mounted) setState(() => _marqueurs = v);
      }, onError: (Object _) {}))
      ..add(s
          .ecouterSignaux(widget.campagne, widget.carte)
          .listen(_recevoirSignaux, onError: (Object _) {}));
    if (_estMj) {
      _abonnements.add(s.ecouterPreparees(widget.campagne).listen((v) {
        if (mounted) setState(() => _preparees = v);
      }, onError: (Object _) {}));
    }
  }

  /// Un signal nouveau (ou déplacé) s'affiche [SignalCarte.duree] ; à
  /// l'ouverture de la carte, seuls les signaux tout récents.
  void _recevoirSignaux(List<SignalCarte> liste) {
    if (!mounted) return;
    final maintenant = DateTime.now();
    for (final s in liste) {
      final avant = _signauxVus[s.id];
      _signauxVus[s.id] = s.date;
      if (avant == s.date) continue;
      if (avant == null &&
          _premiersSignaux &&
          maintenant.difference(s.date).abs() > SignalCarte.duree) {
        continue;
      }
      _signauxAffiches[s.id]?.cancel();
      _signauxAffiches[s.id] = Timer(SignalCarte.duree, () {
        if (mounted) setState(() => _signauxAffiches.remove(s.id));
      });
    }
    _premiersSignaux = false;
    setState(() => _signaux = liste);
  }

  /// Nom montré avec un signal : le personnage du joueur, ou « MJ ».
  String get _monNom {
    if (_estMj) return 'MJ';
    final uid = widget.contexte.campagnes.uid ?? '';
    for (final m in widget.seance?.joueurs ?? const <MembreCampagne>[]) {
      if (m.uid == uid) return m.personnageNom;
    }
    final u = widget.contexte.campagnes.compte.utilisateur;
    return u?.nom ?? u?.email?.split('@').first ?? 'Joueur';
  }

  /// Pointe un endroit de la carte (appui long, ou clic droit).
  Future<void> _pointer(Offset global) async {
    final r = _relative(global);
    final s = _service;
    if (r == null || s == null) return;
    await _agir(() => s.pointer(
          widget.campagne,
          widget.carte,
          SignalCarte(
            id: widget.contexte.campagnes.uid ?? '',
            nom: _monNom,
            x: r.dx,
            y: r.dy,
            date: DateTime.now(),
          ),
        ));
  }

  /// Carte telle que réglée en ce moment (grille, brouillard).
  CarteCampagne get _carteReglee => widget.carte.copie(
        grille: _grille,
        colonnes: _colonnes,
        epaisseur: _epaisseur,
        decalageX: _decalageX,
        decalageY: _decalageY,
        brouillard: _brouillard,
      );

  GrilleCarte get _cases => GrilleCarte(_carteReglee);

  Future<void> _enregistrerGrille() async {
    final s = _service;
    if (s == null) return;
    // Autre nombre de cases : le brouillard ne correspond plus.
    if (_colonnes != widget.carte.colonnes) setState(() => _brouillard = {});
    await _agir(() => s.modifierCarte(widget.campagne, _carteReglee));
  }

  Future<Uint8List> _lire() {
    final s = _service;
    if (s == null) {
      return Future.error(const ErreurCampagne('Connecte-toi.'));
    }
    return s.lireImageCarte(widget.campagne, widget.carte);
  }

  Stream<List<PionCarte>>? _ecouterPions() =>
      _service?.ecouterPions(widget.campagne, widget.carte);

  @override
  void didUpdateWidget(VueCarte ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.carte.id != widget.carte.id ||
        ancien.carte.octets != widget.carte.octets) {
      _image = _lire();
    }
    if (ancien.carte.id != widget.carte.id) {
      _pions = _ecouterPions();
      _signauxVus.clear();
      for (final t in _signauxAffiches.values) {
        t.cancel();
      }
      _signauxAffiches.clear();
      _premiersSignaux = true;
      _suivre();
    }
    // Grille changée ailleurs (autre appareil, autre carte).
    if (ancien.carte.id != widget.carte.id ||
        ancien.carte.grille != widget.carte.grille ||
        ancien.carte.colonnes != widget.carte.colonnes ||
        ancien.carte.epaisseur != widget.carte.epaisseur ||
        ancien.carte.decalageX != widget.carte.decalageX ||
        ancien.carte.decalageY != widget.carte.decalageY) {
      _grille = widget.carte.grille;
      _colonnes = widget.carte.colonnes;
      _epaisseur = widget.carte.epaisseur;
      _decalageX = widget.carte.decalageX;
      _decalageY = widget.carte.decalageY;
    }
    // Brouillard changé ailleurs (pas pendant un coup de pinceau, ni avant
    // l'enregistrement de celui du MJ).
    if (_pinceauCache == null &&
        !_brouillardEnAttente &&
        (ancien.carte.id != widget.carte.id ||
            !_memesCases(ancien.carte.brouillard, widget.carte.brouillard))) {
      _brouillard = {...widget.carte.brouillard};
    }
  }

  static bool _memesCases(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);

  /// Campagne à jour (permissions changées pendant la séance).
  Campagne get _campagne =>
      widget.contexte.campagnes.parId(widget.campagne.id) ?? widget.campagne;

  bool _peutGerer(PionCarte p) {
    final s = widget.seance;
    if (s != null) return s.peutGererPion(p);
    final uid = widget.contexte.campagnes.uid ?? '';
    return _campagne.estMj(uid) ||
        _campagne.parametres
            .pjGerePion(uid, (proprietaire: p.proprietaire, allie: p.allie));
  }

  Future<void> _agir(Future<void> Function() action) async {
    final erreur = await widget.contexte.campagnes.agir((_) => action());
    if (erreur != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(erreur)));
    }
  }

  Future<void> _ajouter(List<PionCarte> poses) async {
    final libres = _libres(poses);
    final choisi = await showDialog<PionCarte>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Poser un pion'),
        children: [
          if (libres.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tous les pions que tu peux gérer sont déjà sur '
                  'la carte.'),
            ),
          for (final p in libres)
            SimpleDialogOption(
              key: Key('poser-pion-${p.id}'),
              onPressed: () => Navigator.pop(context, p),
              child: Row(
                children: [
                  IconePion(
                      pion: p, rayon: 14, moi: widget.contexte.campagnes.uid),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(p.nom, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (choisi == null) return;
    // Au centre de la carte ; on le glisse ensuite à sa place.
    await _poser(choisi);
  }

  Future<void> _menu(PionCarte p, Offset global) async {
    final choix = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(global.dx, global.dy, global.dx, 0),
      items: [
        PopupMenuItem(
          key: Key('retirer-pion-${p.id}'),
          value: 'retirer',
          child: Text('Retirer « ${p.nom} » de la carte'),
        ),
      ],
    );
    if (choix != 'retirer') return;
    final s = widget.contexte.campagnes.serviceActuel;
    if (s == null) return;
    await _agir(() => s.retirerPion(widget.campagne, widget.carte, p));
  }

  /// MJ (22/11/2026) : grille d'échelle de la carte (affichée ou non,
  /// nombre de cases sur la largeur).
  Widget _panneauGrille(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.carte;
    final lignes = c.largeur > 0 && c.hauteur > 0
        ? (_colonnes * c.hauteur / c.largeur).round()
        : _colonnes;
    return Card(
      key: const Key('panneau-grille'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Grille', style: theme.textTheme.titleSmall),
                  ),
                ),
              ],
            ),
            // Réglable même cachée aux PJ (22/11/2026) : le MJ la voit tant
            // que ce panneau est ouvert.
            SwitchListTile(
              key: const Key('grille-affichee'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Grille visible des PJ'),
              subtitle: Text(_grille
                  ? 'Affichée pour tous, pour donner l\'échelle'
                  : 'Cachée aux PJ (tu la vois pendant le réglage)'),
              value: _grille,
              onChanged: (v) {
                setState(() => _grille = v);
                _enregistrerGrille();
              },
            ),
            Text(
              '$_colonnes cases sur la largeur · $lignes sur la hauteur',
              key: const Key('grille-cases'),
              style: theme.textTheme.bodySmall,
            ),
            Slider(
              key: const Key('grille-curseur'),
              value: _colonnes.toDouble(),
              min: CarteCampagne.colonnesMin.toDouble(),
              max: CarteCampagne.colonnesMax.toDouble(),
              divisions: CarteCampagne.colonnesMax - CarteCampagne.colonnesMin,
              label: '$_colonnes',
              onChanged: (v) => setState(() => _colonnes = v.round()),
              onChangeEnd: (_) => _enregistrerGrille(),
            ),
            // Épaisseur des traits (22/11/2026).
            Text(
              'Épaisseur des traits : $_epaisseur',
              key: const Key('grille-epaisseur-texte'),
              style: theme.textTheme.bodySmall,
            ),
            Slider(
              key: const Key('grille-epaisseur'),
              value: _epaisseur.toDouble(),
              min: 1,
              max: CarteCampagne.epaisseurMax.toDouble(),
              divisions: CarteCampagne.epaisseurMax - 1,
              label: '$_epaisseur',
              onChanged: (v) => setState(() => _epaisseur = v.round()),
              onChangeEnd: (_) => _enregistrerGrille(),
            ),
            // Décalage horizontal et vertical (26/11/2026), en pourcentage
            // d'une case : pour caler la grille sur celle de l'image.
            Text(
              'Décalage horizontal : $_decalageX % d\'une case',
              key: const Key('grille-decalage-x-texte'),
              style: theme.textTheme.bodySmall,
            ),
            Slider(
              key: const Key('grille-decalage-x'),
              value: _decalageX.toDouble(),
              max: CarteCampagne.decalageMax.toDouble(),
              divisions: CarteCampagne.decalageMax,
              label: '$_decalageX %',
              onChanged: (v) => setState(() => _decalageX = v.round()),
              onChangeEnd: (_) => _enregistrerGrille(),
            ),
            Text(
              'Décalage vertical : $_decalageY % d\'une case',
              key: const Key('grille-decalage-y-texte'),
              style: theme.textTheme.bodySmall,
            ),
            Slider(
              key: const Key('grille-decalage-y'),
              value: _decalageY.toDouble(),
              max: CarteCampagne.decalageMax.toDouble(),
              divisions: CarteCampagne.decalageMax,
              label: '$_decalageY %',
              onChanged: (v) => setState(() => _decalageY = v.round()),
              onChangeEnd: (_) => _enregistrerGrille(),
            ),
          ],
        ),
      ),
    );
  }

  /// Position relative (0 à 1) du doigt sur l'image.
  Offset? _relative(Offset global) {
    final box = _zone.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final l = box.globalToLocal(global);
    return Offset(
      (l.dx / box.size.width).clamp(0.0, 1.0),
      (l.dy / box.size.height).clamp(0.0, 1.0),
    );
  }

  /// Nom affiché : celui de la séance, à jour (créatures numérotées « 2 »,
  /// personnage renommé) ; sinon, celui enregistré à la pose.
  /// Pion lié à son personnage ou sa créature (21/11/2026) : en séance, son
  /// nom, son camp et son icône viennent de la partie, à jour ; une
  /// créature retirée de la partie, ou cachée aux PJ, n'a plus de pion
  /// visible (`null`). Hors séance : le pion tel qu'il a été posé.
  PionCarte? _aJour(PionCarte p) {
    final s = widget.seance;
    if (s == null) return p;
    if (p.personnage) {
      for (final m in s.joueurs) {
        if (m.uid == p.id) return s.pionDe(m).deplace(p.x, p.y);
      }
      return p;
    }
    for (final c in s.creatures) {
      if (c.id != p.id) continue;
      final q = s.pionCreature(c).deplace(p.x, p.y);
      // Le MJ voit le vrai nom.
      return s.estMj && q.nom != c.nom
          ? PionCarte.depuisJson(q.id, q.versJson()..['nom'] = c.nom)
          : q;
    }
    return null;
  }

  /// MJ : créature dont la carte est cachée aux PJ (pion estompé).
  bool _cacheeAuxPj(PionCarte p) =>
      (widget.seance?.estMj ?? false) &&
      (widget.seance?.creatures.any((c) => c.id == p.id && c.cachee) ?? false);

  /// Bonus, malus et afflictions visibles du personnage ou de la créature
  /// du pion (en séance).
  List<BonusSeance> _effets(PionCarte p) =>
      widget.seance?.bonusVisibles(p.id) ?? const [];

  /// Créature de la partie morte (0 PV, ou « vaincu » vu d'un PJ).
  bool _morte(PionCarte p) =>
      widget.seance?.creatures.any((c) => c.id == p.id && c.morte) ?? false;

  Widget _pion(PionCarte p) {
    final gere = _peutGerer(p);
    final enCours = _deplace == p.id;
    // Seul le cercle se saisit (6/12/2026) : le nom et les effets ne
    // déplacent pas le pion.
    return Opacity(
      opacity: _cacheeAuxPj(p) ? 0.45 : 1,
      child: _contenuPion(p, enCours,
          poignee: gere ? (cercle) => _deplacable(p, cercle) : null),
    );
  }

  Widget _contenuPion(PionCarte p, bool enCours,
      {Widget Function(Widget cercle)? poignee}) {
    final cercle = Stack(
      key: Key('cercle-pion-${p.id}'),
      clipBehavior: Clip.none,
      children: [
        IconePion(
            pion: p,
            rayon: 16,
            souligne: enCours,
            moi: widget.contexte.campagnes.uid),
        if (_morte(p))
          Positioned.fill(
            child: Icon(
              Icons.close,
              key: Key('pion-mort-${p.id}'),
              size: 34,
              color: OdvCouleurs.red,
            ),
          ),
      ],
    );
    return Column(
      key: Key('pion-${p.id}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        // Nom en entier, sur plusieurs lignes si besoin (20/11/2026) ; il
        // laisse passer les gestes vers la carte (6/12/2026).
        IgnorePointer(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 120),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              p.nom,
              key: Key('nom-pion-${p.id}'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ),
        const SizedBox(height: 2),
        // Effets actifs à côté (21/11/2026) ; croix rouge si la créature
        // est morte.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            poignee?.call(cercle) ?? cercle,
            if (_effets(p) case final effets when effets.isNotEmpty) ...[
              const SizedBox(width: 2),
              Container(
                key: Key('effets-pion-${p.id}'),
                padding: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final b in effets.take(4))
                      Tooltip(
                        message: '${b.nom} ${b.effet} · ${b.dureeTexte}',
                        child: Icon(
                          b.estEtat
                              ? Icons.warning_amber_rounded
                              : b.valeur >= 0
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                          key: Key('effet-pion-${b.id}'),
                          size: 13,
                          color: b.estEtat || b.valeur < 0
                              ? OdvCouleurs.lightRed
                              : OdvCouleurs.lightGreen,
                        ),
                      ),
                    if (effets.length > 4)
                      Text(
                        '+${effets.length - 4}',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 9),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Pion qu'on a le droit de gérer : glisser son cercle pour le déplacer,
  /// le toucher pour le retirer.
  Widget _deplacable(PionCarte p, Widget widgetPion) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _menu(p, d.globalPosition),
      onPanStart: (d) {
        final r = _relative(d.globalPosition);
        if (r != null) {
          setState(() {
            _deplace = p.id;
            _position = r;
          });
        }
      },
      onPanUpdate: (d) {
        final r = _relative(d.globalPosition);
        if (r != null) setState(() => _position = r);
      },
      onPanEnd: (_) async {
        final pos = _position;
        final s = widget.contexte.campagnes.serviceActuel;
        if (s != null) {
          await _agir(() => s.placerPion(
              widget.campagne, widget.carte, p.deplace(pos.dx, pos.dy)));
        }
        if (mounted) setState(() => _deplace = null);
      },
      child: widgetPion,
    );
  }

  /// MJ (4/12/2026) : brouillard de guerre, peint case par case.
  Widget _panneauBrouillard(BuildContext context) {
    final theme = Theme.of(context);
    final total = _cases.total;
    return Card(
      key: const Key('panneau-brouillard'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Brouillard de guerre', style: theme.textTheme.titleSmall),
            SwitchListTile(
              key: const Key('brouillard-pinceau'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Pinceau'),
              subtitle: const Text('Touche ou glisse sur les cases pour les '
                  'cacher aux PJ (ou les montrer)'),
              value: _pinceau,
              onChanged: (v) => setState(() => _pinceau = v),
            ),
            Text(
              '${_brouillard.length} case${_brouillard.length > 1 ? 's' : ''}'
              ' cachée${_brouillard.length > 1 ? 's' : ''} aux PJ',
              key: const Key('brouillard-nombre'),
              style: theme.textTheme.bodySmall,
            ),
            if (_brouillardEnAttente)
              Text(
                'Enregistré 3 s après la dernière modification…',
                key: const Key('brouillard-en-attente'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(fontStyle: FontStyle.italic),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  key: const Key('brouillard-tout'),
                  onPressed: () =>
                      _changerBrouillard({for (var i = 0; i < total; i++) i}),
                  child: const Text('Tout couvrir'),
                ),
                OutlinedButton(
                  key: const Key('brouillard-rien'),
                  onPressed: () => _changerBrouillard({}),
                  child: const Text('Tout découvrir'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changerBrouillard(Set<int> cases) async {
    setState(() => _brouillard = cases);
    _planifierBrouillard();
  }

  /// Enregistrement du brouillard dans [_delaiBrouillard], repoussé à
  /// chaque modification.
  void _planifierBrouillard() {
    _sauvegardeBrouillard?.cancel();
    setState(() => _brouillardEnAttente = true);
    _sauvegardeBrouillard = Timer(_delaiBrouillard, _enregistrerBrouillard);
  }

  Future<void> _enregistrerBrouillard() async {
    _sauvegardeBrouillard?.cancel();
    final s = _service;
    if (s == null || !mounted) return;
    await _agir(() => s.modifierCarte(widget.campagne, _carteReglee));
    if (mounted) setState(() => _brouillardEnAttente = false);
  }

  /// Coup de pinceau sur une case : la première décide (cacher ou montrer).
  void _peindre(Offset global, {bool debut = false}) {
    final r = _relative(global);
    if (r == null) return;
    final i = _cases.caseDe(r.dx, r.dy);
    if (debut || _pinceauCache == null) {
      _pinceauCache = !_brouillard.contains(i);
    }
    final cacher = _pinceauCache!;
    if (cacher == _brouillard.contains(i)) return;
    setState(() => cacher ? _brouillard.add(i) : _brouillard.remove(i));
  }

  Future<void> _finPinceau() async {
    _pinceauCache = null;
    _planifierBrouillard();
  }

  /// MJ (4/12/2026) : marqueurs à poser (fumée, feu…).
  Widget _panneauMarqueurs(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('panneau-marqueurs'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Marqueurs', style: theme.textTheme.titleSmall),
            Text(
              'Posé au centre ; glisse-le à sa place, touche-le pour changer '
              'sa taille ou le retirer.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in TypeMarqueur.values)
                  ActionChip(
                    key: Key('ajouter-marqueur-${t.name}'),
                    avatar: Icon(styleMarqueur(t).icone,
                        size: 18, color: styleMarqueur(t).couleur),
                    label: Text(t.libelle),
                    onPressed: () => _poserMarqueur(t),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _poserMarqueur(TypeMarqueur t) async {
    final s = _service;
    if (s == null) return;
    await _agir(() => s.placerMarqueur(
        widget.campagne, widget.carte, MarqueurCarte(id: '', type: t)));
  }

  Future<void> _menuMarqueur(MarqueurCarte m, Offset global) async {
    final choix = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(global.dx, global.dy, global.dx, 0),
      items: [
        if (m.taille < MarqueurCarte.tailleMax)
          PopupMenuItem(
            key: const Key('agrandir-marqueur'),
            value: 'plus',
            child: Text('Agrandir (${m.taille + 1} cases)'),
          ),
        if (m.taille > 1)
          PopupMenuItem(
            key: const Key('reduire-marqueur'),
            value: 'moins',
            child: Text('Réduire (${m.taille - 1} case'
                '${m.taille - 1 > 1 ? 's' : ''})'),
          ),
        PopupMenuItem(
          key: const Key('retirer-marqueur'),
          value: 'retirer',
          child: Text('Retirer « ${m.type.libelle} »'),
        ),
      ],
    );
    final s = _service;
    if (choix == null || s == null) return;
    await _agir(() => switch (choix) {
          'retirer' => s.retirerMarqueur(widget.campagne, widget.carte, m.id),
          _ => s.placerMarqueur(
              widget.campagne,
              widget.carte,
              m.copie(taille: m.taille + (choix == 'plus' ? 1 : -1)),
            ),
        });
  }

  Widget _marqueur(MarqueurCarte m, double diametre) {
    final style = styleMarqueur(m.type);
    final disque = Tooltip(
      message: m.type.libelle,
      child: Container(
        key: Key('marqueur-${m.id}'),
        width: diametre,
        height: diametre,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: style.couleur.withValues(alpha: 0.4),
          border: Border.all(
            color: style.couleur.withValues(alpha: 0.9),
            width: 2,
          ),
        ),
        child: Icon(
          style.icone,
          size: (diametre * 0.45).clamp(10.0, 32.0),
          color: Colors.white,
          shadows: const [Shadow(blurRadius: 3)],
        ),
      ),
    );
    if (!_estMj) return IgnorePointer(child: disque);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _menuMarqueur(m, d.globalPosition),
      onPanStart: (d) {
        final r = _relative(d.globalPosition);
        if (r != null) {
          setState(() {
            _marqueurDeplace = m.id;
            _positionMarqueur = r;
          });
        }
      },
      onPanUpdate: (d) {
        final r = _relative(d.globalPosition);
        if (r != null) setState(() => _positionMarqueur = r);
      },
      onPanEnd: (_) async {
        final pos = _positionMarqueur;
        final s = _service;
        if (s != null) {
          await _agir(() => s.placerMarqueur(
              widget.campagne, widget.carte, m.copie(x: pos.dx, y: pos.dy)));
        }
        if (mounted) setState(() => _marqueurDeplace = null);
      },
      child: disque,
    );
  }

  /// Endroit pointé : un cercle qui apparaît, avec le nom.
  Widget _signal(SignalCarte s) => IgnorePointer(
        child: Column(
          key: Key('signal-${s.id}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                s.nom,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
            const SizedBox(height: 2),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.3, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              builder: (context, v, _) => Transform.scale(
                scale: v,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: OdvCouleurs.or.withValues(alpha: 0.25),
                    border: Border.all(color: OdvCouleurs.or, width: 3),
                  ),
                  child: const Icon(Icons.adjust, color: OdvCouleurs.or),
                ),
              ),
            ),
          ],
        ),
      );

  /// MJ (4/12/2026) : créatures préparées sur cette carte, en attente
  /// d'une séance.
  Widget _panneauPreparees(BuildContext context) {
    final theme = Theme.of(context);
    final ici = [
      for (final c in _preparees)
        if (c.carte == widget.carte.id) c,
    ];
    return Card(
      key: const Key('panneau-preparees'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Créatures préparées', style: theme.textTheme.titleSmall),
            Text(
              'Monstres et PNJ placés à l\'avance : pendant la séance, ils '
              'sont cachés aux PJ, dans le groupe « Préparées ».',
              style: theme.textTheme.bodySmall,
            ),
            for (final c in ici)
              ListTile(
                key: Key('preparee-${c.id}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(c.nom, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  key: Key('retirer-preparee-${c.id}'),
                  tooltip: 'Retirer',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _retirerPreparee(c),
                ),
              ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('preparer-creature'),
                onPressed: _preparer,
                icon: const Icon(Icons.add),
                label: const Text('Préparer une créature'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Choisit une créature du bestiaire, la prépare sur cette carte et pose
  /// son pion au centre.
  Future<void> _preparer() async {
    final creature = await Navigator.of(context).push<Creature>(
      MaterialPageRoute(
        builder: (contexte) => Scaffold(
          appBar: AppBar(title: const Text('Préparer une créature')),
          body: BestiaireScreen(
            referentiel: widget.contexte.referentiel,
            dansSeance: true,
            action: (c) => Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                key: Key('preparer-${c.id}'),
                onPressed: () => Navigator.of(contexte).pop(c),
                icon: const Icon(Icons.add),
                label: const Text('Préparer sur cette carte'),
              ),
            ),
          ),
        ),
      ),
    );
    final s = _service;
    if (creature == null || s == null || !mounted) return;
    final nom = nomNumerote(creature.nom, [
      ..._preparees.map((c) => c.nom),
      ...?widget.seance?.creatures.map((c) => c.nom),
    ]);
    await _agir(() async {
      final id = await s.preparerCreature(
        widget.campagne,
        CreatureSeance(
          id: '',
          nom: nom,
          creatureId: creature.id,
          famille: creature.famille,
          description: creature.description,
          initiative: creature.initiative ?? 0,
          pv: creature.pv,
          pvMax: creature.pv,
          ca: creature.ca,
          cachee: true,
          carte: widget.carte.id,
        ),
      );
      await s.placerPion(
        widget.campagne,
        widget.carte,
        PionCarte(
          id: id,
          nom: nom,
          personnage: false,
          famille: creature.famille,
          preparee: true,
        ),
      );
    });
  }

  Future<void> _retirerPreparee(CreatureSeance c) async {
    final s = _service;
    if (s == null) return;
    await _agir(() async {
      await s.retirerPreparee(widget.campagne, c.id);
      await s.retirerPion(
        widget.campagne,
        widget.carte,
        PionCarte(id: c.id, nom: c.nom, personnage: false),
      );
    });
  }

  /// MJ : tous les réglages de la carte, sur le côté (4/12/2026).
  Widget _panneauReglages(BuildContext context) => Material(
        key: const Key('panneau-reglages'),
        color: Theme.of(context).colorScheme.surface,
        child: ListView(
          padding: const EdgeInsets.all(8),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Réglages de la carte',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: const Key('fermer-reglages'),
                  // Repli vers la droite (5/12/2026), comme les pions.
                  tooltip: 'Cacher les réglages',
                  onPressed: () => setState(() {
                    if (_panneauFixe) {
                      _reglagesLarge = false;
                    } else {
                      _reglages = false;
                    }
                    _pinceau = false;
                  }),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            _panneauGrille(context),
            _panneauBrouillard(context),
            _panneauMarqueurs(context),
            _panneauPreparees(context),
          ],
        ),
      );

  /// Pion visible de ce compte : un PJ ne voit pas les créatures sous le
  /// brouillard, ni hors séance celles que le MJ a préparées.
  bool _visible(PionCarte p, GrilleCarte cases) {
    if (_estMj) return true;
    if (p.preparee && widget.seance == null) return false;
    if (p.personnage || p.allie) return true;
    return !_brouillard.contains(cases.caseDe(p.x, p.y));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: _image,
        builder: (context, instantane) {
          if (instantane.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Carte indisponible : ${instantane.error}',
                  key: const Key('erreur-carte'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final octets = instantane.data;
          if (octets == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<List<PionCarte>>(
            stream: _pions,
            builder: (context, flux) => LayoutBuilder(
              builder: (context, contraintes) {
                final poses = flux.data ?? const <PionCarte>[];
                final largeur = contraintes.maxWidth;
                _panneauFixe = largeur >= _largeurFixe;
                final largeurReglages = !_panneauFixe || !_reglagesVisibles
                    ? 0.0
                    : largeur >= _largeurCote
                        ? _largeurPanneau
                        : _largeurPanneauEtroit;
                // Pions à placer à gauche (5/12/2026), s'il reste assez de
                // place pour la carte ; sinon, au bouton « Pion ».
                _pionsPlace = _panneauFixe &&
                    (widget.seance?.pionsPossibles.isNotEmpty ?? false) &&
                    largeur - largeurReglages - _largeurPions >= 300;
                final vue = _vue(octets, poses);
                if (_panneauFixe) {
                  if (!_reglagesVisibles && !(_pionsPlace && _pionsLarge)) {
                    return vue;
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_pionsPlace && _pionsLarge) ...[
                        SizedBox(
                          width: _largeurPions,
                          child: _panneauPions(context, poses),
                        ),
                        const VerticalDivider(width: 1),
                      ],
                      Expanded(child: vue),
                      if (_reglagesVisibles) ...[
                        const VerticalDivider(width: 1),
                        SizedBox(
                          width: largeurReglages,
                          child: _panneauReglages(context),
                        ),
                      ],
                    ],
                  );
                }
                if (!_reglagesVisibles) return vue;
                return Stack(
                  children: [
                    Positioned.fill(child: vue),
                    Positioned(
                      top: 0,
                      right: 0,
                      bottom: 0,
                      width: _largeurPanneau.clamp(
                          0.0, contraintes.maxWidth * 0.9),
                      child: Material(
                        elevation: 6,
                        child: _panneauReglages(context),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      );

  Widget _vue(Uint8List octets, List<PionCarte> poses) {
    final c = widget.carte;
    final ratio =
        c.largeur > 0 && c.hauteur > 0 ? c.largeur / c.hauteur : 4 / 3;
    final cases = _cases;
    final pions = [
      for (final p in poses)
        if (_aJour(p) case final q? when _visible(q, cases)) q,
    ];
    final peutAjouter = widget.seance?.pionsPossibles.isNotEmpty ?? false;
    final signaux = [
      for (final s in _signaux)
        if (_signauxAffiches.containsKey(s.id)) s,
    ];
    return Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            key: Key('vue-carte-${widget.carte.id}'),
            maxScale: 6,
            // Pinceau du brouillard : le doigt peint au lieu de déplacer.
            panEnabled: !_pinceau,
            scaleEnabled: !_pinceau,
            child: Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: LayoutBuilder(
                  builder: (context, taille) => GestureDetector(
                    key: const Key('zone-carte'),
                    behavior: HitTestBehavior.opaque,
                    // Pointer un endroit (4/12/2026) : appui long, clic
                    // droit.
                    onLongPressStart:
                        _pinceau ? null : (d) => _pointer(d.globalPosition),
                    onSecondaryTapUp:
                        _pinceau ? null : (d) => _pointer(d.globalPosition),
                    onTapUp: _pinceau
                        ? (d) {
                            _peindre(d.globalPosition, debut: true);
                            _finPinceau();
                          }
                        : null,
                    onPanStart: _pinceau
                        ? (d) => _peindre(d.globalPosition, debut: true)
                        : null,
                    onPanUpdate:
                        _pinceau ? (d) => _peindre(d.globalPosition) : null,
                    onPanEnd: _pinceau ? (_) => _finPinceau() : null,
                    child: DragTarget<PionCarte>(
                      onAcceptWithDetails: (d) => _poser(d.data, d.offset),
                      builder: (context, _, __) => Stack(
                        key: _zone,
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: Image.memory(
                              octets,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                              errorBuilder: (_, __, ___) =>
                                  const Center(child: Text('Image illisible.')),
                            ),
                          ),
                          // Marqueurs, sous la grille et le brouillard.
                          for (final m in _marqueurs)
                            if (taille.maxWidth / _colonnes * m.taille
                                case final d)
                              Positioned(
                                left: (_marqueurDeplace == m.id
                                            ? _positionMarqueur.dx
                                            : m.x) *
                                        taille.maxWidth -
                                    d / 2,
                                top: (_marqueurDeplace == m.id
                                            ? _positionMarqueur.dy
                                            : m.y) *
                                        taille.maxHeight -
                                    d / 2,
                                child: _marqueur(m, d),
                              ),
                          // Grille d'échelle, sous les pions.
                          if (_grille || _reglagesVisibles)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  key: const Key('grille-carte'),
                                  painter: PeintreGrille(
                                    _colonnes,
                                    epaisseur: _epaisseur,
                                    decalageX: _decalageX,
                                    decalageY: _decalageY,
                                  ),
                                ),
                              ),
                            ),
                          // Brouillard : opaque pour les PJ, voilé pour le MJ.
                          if (_brouillard.isNotEmpty)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  key: const Key('brouillard-carte'),
                                  painter: PeintreBrouillard(
                                    {..._brouillard},
                                    cases,
                                    opaque: !_estMj,
                                  ),
                                ),
                              ),
                            ),
                          for (final p in pions)
                            Positioned(
                              left: (_deplace == p.id ? _position.dx : p.x) *
                                  taille.maxWidth,
                              top: (_deplace == p.id ? _position.dy : p.y) *
                                  taille.maxHeight,
                              child: FractionalTranslation(
                                translation: const Offset(-0.5, -0.7),
                                child: _pion(p),
                              ),
                            ),
                          for (final s in signaux)
                            Positioned(
                              left: s.x * taille.maxWidth,
                              top: s.y * taille.maxHeight,
                              child: FractionalTranslation(
                                translation: const Offset(-0.5, -0.75),
                                child: _signal(s),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Pions à placer repliés (5/12/2026) : le bouton qui les rouvre
        // est à gauche de la carte, là où ils s'affichent.
        if (peutAjouter && _pionsPlace && !_pionsLarge)
          Positioned(
            top: 8,
            left: 8,
            child: FilledButton.tonalIcon(
              key: const Key('ajouter-pion'),
              onPressed: () => setState(() => _pionsLarge = true),
              icon: const Icon(Icons.chevron_right),
              label: const Text('Pions'),
            ),
          ),
        // Boutons en haut à droite : pions (écran étroit), réglages du MJ.
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Écran étroit : la fenêtre des pions, à droite.
              if (peutAjouter && !_pionsPlace)
                FilledButton.tonalIcon(
                  key: const Key('ajouter-pion'),
                  onPressed: () => _ajouter(poses),
                  icon: const Icon(Icons.person_pin_circle_outlined),
                  label: const Text('Pion'),
                ),
              if (_estMj && !_reglagesVisibles) ...[
                const SizedBox(width: 6),
                // Même style que le bouton des pions (5/12/2026).
                FilledButton.tonalIcon(
                  key: const Key('reglages-carte'),
                  onPressed: () => setState(() {
                    if (_panneauFixe) {
                      _reglagesLarge = true;
                    } else {
                      _reglages = true;
                    }
                  }),
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('Réglages'),
                ),
              ],
            ],
          ),
        ),
        // Aide : pointer un endroit.
        Positioned(
          left: 8,
          bottom: 8,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _pinceau
                    ? 'Pinceau : touche ou glisse sur les cases'
                    : 'Appui long ou clic droit : montrer un endroit',
                key: const Key('aide-carte'),
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Icône et couleur d'un marqueur de carte (4/12/2026).
({IconData icone, Color couleur}) styleMarqueur(TypeMarqueur t) => switch (t) {
      TypeMarqueur.fumee => (
          icone: Icons.cloud,
          couleur: const Color(0xFF9EA7AD)
        ),
      TypeMarqueur.feu => (
          icone: Icons.local_fire_department,
          couleur: const Color(0xFFE8642C)
        ),
      TypeMarqueur.glace => (
          icone: Icons.ac_unit,
          couleur: const Color(0xFF9AD8F0)
        ),
      TypeMarqueur.eau => (
          icone: Icons.water_drop,
          couleur: const Color(0xFF3A7BD5)
        ),
      TypeMarqueur.tenebres => (
          icone: Icons.dark_mode,
          couleur: const Color(0xFF1B1B24)
        ),
      TypeMarqueur.lumiere => (
          icone: Icons.light_mode,
          couleur: const Color(0xFFF5D76E)
        ),
      TypeMarqueur.poison => (
          icone: Icons.science,
          couleur: const Color(0xFF6BBF59)
        ),
      TypeMarqueur.magie => (
          icone: Icons.auto_awesome,
          couleur: const Color(0xFFB36BE0)
        ),
      TypeMarqueur.piege => (
          icone: Icons.warning_amber_rounded,
          couleur: OdvCouleurs.red
        ),
      TypeMarqueur.objectif => (icone: Icons.flag, couleur: OdvCouleurs.or),
    };

/// Brouillard de guerre (4/12/2026) : cases grises, pleines pour les PJ,
/// voilées pour le MJ (il voit dessous).
class PeintreBrouillard extends CustomPainter {
  const PeintreBrouillard(this.cases, this.grille, {required this.opaque});

  final Set<int> cases;
  final GrilleCarte grille;
  final bool opaque;

  @override
  void paint(Canvas canvas, Size size) {
    final peinture = Paint()
      ..color = opaque
          ? const Color(0xFF2E2E33)
          : Colors.black.withValues(alpha: 0.45);
    for (final i in cases) {
      if (i < 0 || i >= grille.total) continue;
      final r = grille.rectDe(i);
      final rect = Rect.fromLTRB(
        r.gauche * size.width,
        r.haut * size.height,
        r.droite * size.width,
        r.bas * size.height,
      );
      // Cases pleines : un peu plus grandes, sans liseré entre elles.
      canvas.drawRect(opaque ? rect.inflate(0.6) : rect, peinture);
    }
  }

  @override
  bool shouldRepaint(PeintreBrouillard ancien) => true;
}

/// Icône d'un pion (20/11/2026) : celle du personnage comme sur l'écran
/// principal, ou celle de la famille de la créature (contour vert : allié,
/// rouge : ennemi).
/// Grille d'échelle d'une carte (22/11/2026) : cases carrées, [colonnes]
/// sur la largeur ; traits fins, clairs et soulignés de sombre pour se voir
/// sur toutes les images.
class PeintreGrille extends CustomPainter {
  const PeintreGrille(
    this.colonnes, {
    this.epaisseur = 1,
    this.decalageX = 0,
    this.decalageY = 0,
  });

  final int colonnes;

  /// Décalage des traits, en pourcentage d'une case (26/11/2026).
  final int decalageX;
  final int decalageY;

  /// Épaisseur des traits (1 : fins).
  final int epaisseur;

  @override
  void paint(Canvas canvas, Size size) {
    if (colonnes <= 0 || size.width <= 0) return;
    final pas = size.width / colonnes;
    final sombre = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..strokeWidth = 1.2 + 0.8 * epaisseur;
    final clair = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 0.8 * epaisseur;
    final x0 = pas * decalageX / 100;
    final y0 = pas * decalageY / 100;
    for (final p in [sombre, clair]) {
      for (var x = x0; x < size.width - 0.5; x += pas) {
        if (x < 0.5) continue;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
      for (var y = y0; y < size.height - 0.5; y += pas) {
        if (y < 0.5) continue;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    }
  }

  @override
  bool shouldRepaint(PeintreGrille ancien) =>
      ancien.colonnes != colonnes ||
      ancien.epaisseur != epaisseur ||
      ancien.decalageX != decalageX ||
      ancien.decalageY != decalageY;
}

/// Couleur du contour d'un pion selon son camp (21/11/2026) : vert pour
/// les PJ et leurs alliés, gris pour les neutres, rouge pour les ennemis.
Color couleurCampPion(PionCarte pion) => pion.personnage || pion.allie
    ? OdvCouleurs.green
    : pion.neutre
        ? OdvCouleurs.grey
        : OdvCouleurs.red;

class IconePion extends StatelessWidget {
  const IconePion({
    super.key,
    required this.pion,
    this.rayon = 16,
    this.souligne = false,
    this.moi,
  });

  final PionCarte pion;
  final double rayon;

  /// Compte qui regarde : le pion de son personnage est cerclé d'orange
  /// (6/12/2026), ceux des autres PJ de vert.
  final String? moi;

  /// Couleur des cercles d'un personnage : orange (le sien), sinon celle
  /// du camp.
  static Color couleurPersonnage(PionCarte pion, String? moi) =>
      moi != null && pion.proprietaire == moi
          ? OdvCouleurs.accent
          : couleurCampPion(pion);

  /// En cours de déplacement : halo doré.
  final bool souligne;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget icone;
    final camp = couleurCampPion(pion);
    if (pion.personnage) {
      // Personnage (6/12/2026) : plus d'anneau autour de tout ; l'icône de
      // race et le médaillon de classe sont cerclés de vert (orange pour
      // son propre personnage).
      icone = AvatarClasse(
        key: Key('contour-pion-${pion.id}'),
        nom: pion.nom,
        classeId: pion.classeId.isEmpty ? null : pion.classeId,
        raceId: pion.raceId.isEmpty ? null : pion.raceId,
        element: pion.element.isEmpty ? null : pion.element,
        rayon: rayon,
        contour: couleurPersonnage(pion, moi),
      );
    } else {
      final style = pion.famille.isEmpty
          ? null
          : styleFamille(pion.famille, theme.brightness);
      icone = Container(
        key: Key('contour-pion-${pion.id}'),
        width: rayon * 2,
        height: rayon * 2,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.surface,
          border: Border.all(color: camp, width: 2.5),
        ),
        child: Icon(
          style?.icone ?? Icons.pets_outlined,
          size: rayon * 1.1,
          color: style?.couleur ?? theme.colorScheme.primary,
        ),
      );
    }
    if (!souligne) return icone;
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: OdvCouleurs.or, blurRadius: 10)],
      ),
      child: icone,
    );
  }
}
