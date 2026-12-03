import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/seance.dart';
import '../../state/preferences_controller.dart';
import '../../state/seance_controller.dart';
import '../../theme.dart';
import '../../widgets/animation_lancer.dart';
import '../../widgets/consultation.dart';
import '../glossaire_screen.dart';
import '../regles_screen.dart';
import 'campagnes_screen.dart';
import 'cartes_campagne.dart';
import 'creation_campagne_screen.dart';
import 'seance_cartes.dart';
import 'seance_creatures.dart';
import 'seance_esquive.dart';
import 'seance_des.dart';
import 'seance_recaps.dart';
import '../../widgets/dialogue_texte.dart';

/// Interface de jeu d'une séance. Les cartes (à gauche) et les dés (à droite)
/// restent visibles ; la navigation du haut change le centre : Tableau de
/// bord, Créatures (MJ seulement), Règles système, Paramètres. Sur téléphone,
/// trois vues : Cartes, Détail, Dés.
class SeanceScreen extends StatefulWidget {
  const SeanceScreen({
    super.key,
    required this.contexte,
    required this.campagneId,
    this.aleatoire,
  });

  final ContexteCampagnes contexte;
  final String campagneId;

  /// Dés (tests).
  final Random? aleatoire;

  /// Largeur à partir de laquelle les trois portions tiennent côte à côte.
  static const double largeurTroisPortions = 900;

  @override
  State<SeanceScreen> createState() => _SeanceScreenState();
}

class _SeanceScreenState extends State<SeanceScreen>
    with SingleTickerProviderStateMixin {
  late final SeanceController _seance;
  late final TabController _vues;

  /// Taille des portions : préférences de l'appareil.
  late final PreferencesController _preferences =
      widget.contexte.preferences ?? PreferencesController();

  @override
  void initState() {
    super.initState();
    _vues = TabController(length: 3, vsync: this);
    _seance = SeanceController(
      campagnes: widget.contexte.campagnes,
      personnages: widget.contexte.personnages,
      referentiel: widget.contexte.referentiel,
      campagneId: widget.campagneId,
    );
    _seance.annonce.addListener(_annoncer);
    _seance.addListener(_verifierEsquives);
    _seance.addListener(_verifierReactions);
    _seance.addListener(_verifierTourAuSol);
    // Sauvegarde en manuel (1/12/2026) : prévenir que la fiche part toute
    // seule pendant la séance.
    if (!_seance.estMj && !widget.contexte.campagnes.compte.envoiImmediat) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            key: const Key('info-synchro-seance'),
            icon: const Icon(Icons.cloud_sync_outlined),
            title: const Text('Sauvegarde automatique pendant la séance'),
            content: const Text(
              'Ta sauvegarde est réglée en manuel. Pendant la séance, ta '
              'fiche est envoyée automatiquement, pour que le MJ la voie à '
              'jour (PV, équipement, niveau). Le réglage manuel reprend '
              'quand tu quittes la séance.',
            ),
            actions: [
              FilledButton(
                key: const Key('ok-info-synchro'),
                onPressed: () => Navigator.pop(context),
                child: const Text('Compris'),
              ),
            ],
          ),
        );
      });
    }
  }

  /// Tours déjà confirmés (« manche:actif ») : une question par tour.
  final Set<String> _toursConfirmes = {};

  /// MJ : le tour arrive à un personnage ou une créature à terre (0 PV ou
  /// moins, 20/11/2026) : joue-t-il son tour ?
  void _verifierTourAuSol() {
    final cle = _seance.tourAConfirmer;
    if (cle == null || !mounted || !_toursConfirmes.add(cle)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final nom = _seance.nomActif;
      final jouer = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          key: const Key('fenetre-tour-au-sol'),
          title: Text('$nom est à terre'),
          content:
              Text('$nom n\'a plus de PV. Joue-t-il son tour quand même ?'),
          actions: [
            TextButton(
              key: const Key('jouer-tour-au-sol'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Jouer son tour'),
            ),
            FilledButton(
              key: const Key('passer-tour-au-sol'),
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Passer son tour'),
            ),
          ],
        ),
      );
      if (jouer == false && mounted) await _seance.passerTour();
    });
  }

  /// Réaction possible après une attaque ratée (27/11/2026) : une fenêtre
  /// la propose ; acceptée, le panneau de dés s'ouvre en réaction.
  var _fenetreReaction = false;

  void _verifierReactions() {
    if (_fenetreReaction || _fenetreEsquive || !mounted) return;
    final liste = _seance.reactionsProposees;
    if (liste.isEmpty) return;
    final r = liste.first;
    _fenetreReaction = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reagir(r));
  }

  Future<void> _reagir(ReactionProposee r) async {
    try {
      if (!mounted) return;
      final oui = await showDialog<bool>(
        context: context,
        builder: (_) => FenetreReaction(reaction: r, mj: _seance.estMj),
      );
      if (!mounted) return;
      if (oui == true) {
        _seance.demanderReaction(r);
        // Écran étroit : l'onglet des dés.
        _vues.animateTo(2);
      } else {
        _seance.reactionVue(r);
      }
    } finally {
      _fenetreReaction = false;
      if (mounted) _verifierReactions();
    }
  }

  /// Attaques sans jet déjà présentées au joueur (une fenêtre chacune).
  final Set<String> _esquivesMontrees = {};
  var _fenetreEsquive = false;

  /// Attaque sans jet qui vise le joueur : une fenêtre lui demande
  /// d'esquiver ou de subir (12/11/2026, à la place du bandeau).
  void _verifierEsquives() {
    if (_fenetreEsquive || !mounted) return;
    for (final d in _seance.esquivesEnAttente) {
      if (_esquivesMontrees.add(d.id)) {
        _fenetreEsquive = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _esquiver(d));
        return;
      }
    }
  }

  Future<void> _esquiver(DegatsSeance d) async {
    try {
      if (!mounted) return;
      final esquiver = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => FenetreEsquive(
          degats: d,
          dejaUtilisee: _seance.esquiveUtilisee,
        ),
      );
      if (!mounted || esquiver == null) return;
      final r = await _seance.repondreEsquive(
        d,
        esquiver: esquiver,
        aleatoire: widget.aleatoire,
      );
      if (!mounted) return;
      final jet = r.jet;
      if (jet != null) {
        // Le dé roule, puis le résultat détaillé s'affiche.
        AnimationLancer.montrer(
          context,
          total: jet.total,
          libelle: "Jet d'esquive",
          critique: jet.reussiteCritique,
          echec: jet.echecCritique,
        );
        if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
          await Future<void>.delayed(AnimationLancer.duree);
        }
        if (!mounted) return;
      }
      await showDialog<void>(
        context: context,
        builder: (_) => FenetreResultatEsquive(
          degats: d,
          jet: jet,
          subis: r.subis,
          rd: r.rd,
          perdus: r.perdus,
        ),
      );
    } finally {
      _fenetreEsquive = false;
      // Une autre attaque est peut-être arrivée entre-temps.
      if (mounted) _verifierEsquives();
    }
  }

  /// Objet reçu d'un autre PJ.
  void _annoncer() {
    final texte = _seance.annonce.value;
    if (texte == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  @override
  void dispose() {
    _seance.annonce.removeListener(_annoncer);
    _seance.removeListener(_verifierEsquives);
    _seance.removeListener(_verifierReactions);
    _seance.removeListener(_verifierTourAuSol);
    _vues.dispose();
    _seance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_seance, _preferences]),
      builder: (context, _) {
        final s = _seance;
        final c = s.campagne;
        if (c == null || !c.seanceEnCours) {
          return Scaffold(
            appBar: AppBar(title: const Text('Séance')),
            body: const Center(
              child: TexteAVenir('Le MJ a terminé la séance.'),
            ),
          );
        }
        // Téléphone, joueur : en-tête et onglets réduits (le tableau de bord
        // garde le plus de place) ; le bouton retour suffit pour quitter.
        final compact = !s.estMj && MediaQuery.sizeOf(context).width < 700;
        Tab onglet(String cle, IconData icone, String texte) => compact
            ? Tab(
                key: Key(cle),
                height: 38,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icone, size: 18),
                    const SizedBox(width: 6),
                    Text(texte),
                  ],
                ),
              )
            : Tab(
                key: Key(cle),
                height: 76,
                icon: Icon(icone, size: 28),
                text: texte,
              );
        final styleOnglet = TextStyle(
          fontSize: compact ? 13 : 15,
          fontWeight: FontWeight.w600,
        );
        return DefaultTabController(
          length: s.estMj ? 7 : 4,
          child: Scaffold(
            appBar: AppBar(
              toolbarHeight: compact ? 58 : 76,
              // Combat : tout l'en-tête passe au rouge.
              backgroundColor: s.etat.enCombat
                  ? Color.alphaBlend(
                      OdvCouleurs.red.withValues(alpha: 0.35),
                      Theme.of(context).appBarTheme.backgroundColor ??
                          Theme.of(context).colorScheme.surface,
                    )
                  : null,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${c.titreSeance(s.numero)} · ${c.nom}',
                          overflow: TextOverflow.ellipsis,
                          style: compact
                              ? Theme.of(context).textTheme.titleMedium
                              : null,
                        ),
                      ),
                      if (s.estMj)
                        InkWell(
                          key: const Key('nommer-seance'),
                          onTap: () => _nommer(context),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Tooltip(
                              message: 'Nommer la séance',
                              child: Icon(Icons.edit_outlined, size: 16),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: compact ? 2 : 4),
                  _EnTeteMode(seance: s),
                ],
              ),
              actions: [
                if (!compact)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: MediaQuery.sizeOf(context).width < 700
                        ? IconButton(
                            key: Key(
                              s.estMj ? 'terminer-seance' : 'quitter-seance',
                            ),
                            tooltip: s.estMj
                                ? 'Clôturer la séance'
                                : 'Quitter la séance',
                            onPressed: s.estMj
                                ? () => _terminer(context)
                                : () => Navigator.of(context).pop(),
                            icon: Icon(
                              s.estMj
                                  ? Icons.stop_circle_outlined
                                  : Icons.logout,
                            ),
                          )
                        : s.estMj
                            ? FilledButton.icon(
                                key: const Key('terminer-seance'),
                                onPressed: () => _terminer(context),
                                icon: const Icon(Icons.stop_circle_outlined),
                                label: const Text('Clôturer la séance'),
                              )
                            : OutlinedButton.icon(
                                key: const Key('quitter-seance'),
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.logout),
                                label: const Text('Quitter la séance'),
                              ),
                  ),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: styleOnglet,
                unselectedLabelStyle: styleOnglet,
                labelPadding:
                    EdgeInsets.symmetric(horizontal: compact ? 12 : 20),
                // Téléphone : le contenu de l'onglet est dans la vue Détail.
                onTap: (_) => _vues.animateTo(1),
                tabs: [
                  onglet('seance-tableau', Icons.dashboard_outlined,
                      'Tableau de bord'),
                  if (s.estMj)
                    onglet(
                        'seance-creatures', Icons.pets_outlined, 'Créatures'),
                  if (s.estMj)
                    onglet('seance-cartes', Icons.map_outlined, 'Cartes'),
                  if (s.estMj)
                    onglet('seance-glossaire', Icons.auto_stories_outlined,
                        'Glossaire'),
                  onglet('seance-recaps', Icons.event_note_outlined,
                      'Séances précédentes'),
                  onglet('seance-regles', Icons.menu_book_outlined,
                      'Règles système'),
                  onglet('seance-parametres', Icons.tune, 'Paramètres'),
                ],
              ),
            ),
            body: Builder(builder: _corps),
          ),
        );
      },
    );
  }

  /// MJ : nom de la séance, gardé après le numéro.
  Future<void> _nommer(BuildContext context) async {
    final c = _seance.campagne;
    if (c == null) return;
    final numero = _seance.numero;
    final nom = await showDialog<String>(
      context: context,
      builder: (_) => DialogueTexte(
        titre: 'Nom de la séance $numero',
        valeur: c.nomsSeances[numero] ?? '',
        exemple: 'Ex. : La tour noire',
        cleChamp: 'champ-nom-seance',
        cleValider: 'valider-nom-seance',
      ),
    );
    if (nom == null || !context.mounted) return;
    await _suivre(
      context,
      widget.contexte.campagnes.agir((x) => x.nommerSeance(c, numero, nom)),
    );
  }

  /// MJ : clôture la séance, après confirmation.
  Future<void> _terminer(BuildContext context) async {
    final c = _seance.campagne;
    if (c == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clôturer : ${c.titreSeance(_seance.numero)} ?'),
        content: const Text('La séance se termine pour tous les joueurs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuer'),
          ),
          FilledButton(
            key: const Key('confirmer-cloture'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clôturer'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    // Notes de séance : heure de fin et durée.
    await _seance.noterFinSeance();
    final erreur =
        await widget.contexte.campagnes.agir((x) => x.terminerSeance(c));
    if (erreur == null) {
      navigator.pop();
    } else if (context.mounted) {
      _erreur(context, erreur);
    }
  }

  Widget _corps(BuildContext context) {
    final s = _seance;
    final onglets = DefaultTabController.of(context);
    // Une carte choisie ramène au tableau de bord, qui affiche son détail.
    void carteChoisie() {
      onglets.animateTo(0);
      _vues.animateTo(1);
    }

    final cartes = ListeCartes(seance: s, onChoisie: carteChoisie);
    final centre = TabBarView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        DetailCarte(seance: s, contexte: widget.contexte),
        if (s.estMj) OngletCreatures(seance: s),
        if (s.estMj)
          s.campagne == null
              ? const SizedBox.shrink()
              : GestionCartes(
                  contexte: widget.contexte,
                  campagne: s.campagne!,
                  enSeance: true,
                ),
        if (s.estMj)
          GlossaireScreen(
            referentiel: widget.contexte.referentiel,
            dansSeance: true,
          ),
        if (s.campagne != null)
          OngletRecaps(
            contexte: widget.contexte,
            campagne: s.campagne!,
            lecture: !s.estMj && !s.campagne!.parametres.editeurNotes(s.uid),
            editeur: !s.estMj,
          ),
        ReglesScreen(
          referentiel: widget.contexte.referentiel,
          avecBarre: false,
        ),
        _OngletParametres(
          seance: s,
          contexte: widget.contexte,
          preferences: _preferences,
        ),
      ],
    );
    final des = PanneauDes(seance: s, aleatoire: widget.aleatoire);
    return LayoutBuilder(
      builder: (context, contraintes) {
        final large = contraintes.maxWidth >= SeanceScreen.largeurTroisPortions;
        final g = _preferences.portionGauche;
        final d = _preferences.portionDroite;
        int flex(double v) => (v * 1000).round();
        return DecoratedBox(
          key: Key('cadre-${s.etat.mode.name}'),
          position: DecorationPosition.foreground,
          // Liseré léger : rouge en combat, vert en exploration.
          decoration: BoxDecoration(
            border: Border.all(
              color: s.etat.enCombat
                  ? OdvCouleurs.red.withValues(alpha: 0.8)
                  : OdvCouleurs.green.withValues(alpha: 0.6),
              width: 3,
            ),
          ),
          child: Column(
            children: [
              if (s.estMj || s.etat.enCombat) ...[
                _BarreTours(seance: s),
                const Divider(height: 1),
              ],
              Expanded(
                child: large
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: flex(g), child: cartes),
                          const VerticalDivider(width: 1),
                          Expanded(flex: flex(1 - g - d), child: centre),
                          const VerticalDivider(width: 1),
                          Expanded(flex: flex(d), child: des),
                        ],
                      )
                    : Column(
                        children: [
                          TabBar(
                            controller: _vues,
                            tabs: [
                              const Tab(
                                key: Key('vue-cartes'),
                                height: 36,
                                text: 'Cartes',
                              ),
                              const Tab(
                                key: Key('vue-detail'),
                                height: 36,
                                text: 'Détail',
                              ),
                              // Écran étroit : les messages sont derrière
                              // « Dés », la pastille doit se voir d'ici.
                              Tab(
                                key: const Key('vue-des'),
                                height: 36,
                                child: Badge(
                                  key: const Key('vue-des-non-lus'),
                                  isLabelVisible: s.nonLus > 0,
                                  label: Text('${s.nonLus}'),
                                  child: const Text('Dés'),
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: TabBarView(
                              controller: _vues,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [cartes, centre, des],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

void _erreur(BuildContext context, String? erreur) {
  if (erreur == null || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erreur)));
}

/// Attend une action et affiche son erreur éventuelle.
Future<void> _suivre(BuildContext context, Future<String?> action) async {
  final erreur = await action;
  if (context.mounted) _erreur(context, erreur);
}

/// Embuscade (21/11/2026) : le MJ coche ceux qui l'ont tendue (créatures
/// ou PJ) ; ils jouent en premier pendant la manche 1. Renvoie leurs ids.
class DialogueEmbuscade extends StatefulWidget {
  const DialogueEmbuscade({super.key, required this.participants});

  final List<({String id, String nom, bool joueur})> participants;

  @override
  State<DialogueEmbuscade> createState() => _DialogueEmbuscadeState();
}

class _DialogueEmbuscadeState extends State<DialogueEmbuscade> {
  final Set<String> _choisis = {};

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Combat avec embuscade'),
        content: SizedBox(
          width: 380,
          child: ListView(
            shrinkWrap: true,
            children: [
              const Text('Qui a tendu l\'embuscade ? Ils jouent en premier '
                  'pendant la première manche, puis l\'ordre redevient '
                  'normal (initiative).'),
              const SizedBox(height: 8),
              for (final p in widget.participants)
                CheckboxListTile(
                  key: Key('embusque-${p.id}'),
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    p.joueur ? Icons.person_outline : Icons.pets_outlined,
                  ),
                  title: Text(p.nom, overflow: TextOverflow.ellipsis),
                  value: _choisis.contains(p.id),
                  onChanged: (v) => setState(() =>
                      v == true ? _choisis.add(p.id) : _choisis.remove(p.id)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('demarrer-embuscade'),
            onPressed: _choisis.isEmpty
                ? null
                : () => Navigator.pop(context, [
                      for (final p in widget.participants)
                        if (_choisis.contains(p.id)) p.id,
                    ]),
            child: const Text('Démarrer le combat'),
          ),
        ],
      );
}

/// En-tête : pastille du mode, bien visible, et lieu de la scène.
class _EnTeteMode extends StatelessWidget {
  const _EnTeteMode({required this.seance});

  final SeanceController seance;

  Future<void> _modifierLieu(BuildContext context) async {
    final lieu = await showDialog<String>(
      context: context,
      builder: (_) => DialogueTexte(
        titre: 'Lieu de la scène',
        valeur: seance.etat.lieu,
        exemple: 'Ex. : Taverne du Sanglier',
        cleChamp: 'champ-lieu',
        cleValider: 'valider-lieu',
      ),
    );
    if (lieu != null && context.mounted) {
      await _suivre(context, seance.changerLieu(lieu));
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = seance.etat;
    final theme = Theme.of(context);
    final couleur = e.enCombat ? OdvCouleurs.red : OdvCouleurs.darkGreen;
    final texteLieu = e.lieu.isEmpty ? 'Lieu à définir' : e.lieu;
    final lieu = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.place_outlined, size: 18),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            texteLieu,
            key: const Key('lieu-seance'),
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        if (seance.estMj) ...[
          const SizedBox(width: 4),
          const Icon(Icons.edit_outlined, size: 14),
        ],
      ],
    );
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: couleur,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  e.enCombat ? Icons.sports_martial_arts : Icons.explore,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    e.mode.libelle,
                    key: const Key('mode-jeu'),
                    overflow: TextOverflow.ellipsis,
                    style: styleAmbiance(theme.textTheme.titleSmall).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (seance.estMj || e.lieu.isNotEmpty) ...[
          const SizedBox(width: 10),
          Flexible(
            child: seance.estMj
                ? InkWell(
                    key: const Key('modifier-lieu'),
                    onTap: () => _modifierLieu(context),
                    child: lieu,
                  )
                : lieu,
          ),
        ],
      ],
    );
  }
}

/// Mode de jeu et tours : au-dessus des trois portions.
class _BarreTours extends StatelessWidget {
  const _BarreTours({required this.seance});

  final SeanceController seance;

  @override
  Widget build(BuildContext context) {
    final s = seance;
    final e = s.etat;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (e.enCombat)
              Text(
                'Manche ${e.manche} · '
                '${s.monTour ? 'À toi de jouer' : 'Tour : ${s.nomActif}'}',
                key: const Key('tour-actuel'),
                style: s.monTour
                    ? theme.textTheme.titleSmall
                        ?.copyWith(color: theme.colorScheme.primary)
                    : theme.textTheme.bodyMedium,
              ),
            if (e.enCombat)
              FilledButton.icon(
                key: const Key('passer-tour'),
                onPressed: s.peutPasser
                    ? () => _suivre(context, s.passerTour())
                    : null,
                icon: const Icon(Icons.skip_next),
                label: const Text('Passer son tour'),
              ),
            if (e.enCombat && s.estMj)
              OutlinedButton.icon(
                key: const Key('tour-precedent'),
                onPressed: e.index == 0 && e.manche == 1
                    ? null
                    : () => _suivre(context, s.tourPrecedent()),
                icon: const Icon(Icons.skip_previous),
                label: const Text('Tour précédent'),
              ),
            if (s.estMj)
              OutlinedButton.icon(
                key: const Key('basculer-mode'),
                onPressed: () => _suivre(context, s.basculerMode()),
                icon: Icon(
                  e.enCombat ? Icons.explore : Icons.sports_martial_arts,
                ),
                label: Text(
                  e.enCombat ? 'Passer en exploration' : 'Passer en combat',
                ),
              ),
            // Embuscade (21/11/2026) : combat où les embusqués jouent en
            // premier à la manche 1.
            if (s.estMj && !e.enCombat)
              OutlinedButton.icon(
                key: const Key('combat-embuscade'),
                onPressed: () async {
                  final embusques = await showDialog<List<String>>(
                    context: context,
                    builder: (_) =>
                        DialogueEmbuscade(participants: s.participantsCombat),
                  );
                  if (embusques == null || !context.mounted) return;
                  await _suivre(context, s.basculerMode(embusques: embusques));
                },
                icon: const Icon(Icons.visibility_off_outlined),
                label: const Text('Embuscade'),
              ),
            if (e.embuscadeEnCours)
              Chip(
                key: const Key('embuscade-en-cours'),
                avatar: const Icon(Icons.visibility_off_outlined, size: 16),
                label: Text('Embuscade : ${[
                  for (final id in e.embusques)
                    if (e.ordre.contains(id)) s.nomParticipant(id),
                ].join(', ')}'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Permissions (MJ) et graphismes.
class _OngletParametres extends StatefulWidget {
  const _OngletParametres({
    required this.seance,
    required this.contexte,
    required this.preferences,
  });

  final SeanceController seance;
  final ContexteCampagnes contexte;
  final PreferencesController preferences;

  @override
  State<_OngletParametres> createState() => _OngletParametresState();
}

class _OngletParametresState extends State<_OngletParametres> {
  static String _heure(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:'
      '${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = widget.seance;
    final c = s.campagne;
    if (c == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return LargeurLimitee(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(c.nom, style: styleAmbiance(theme.textTheme.headlineSmall)),
          const SizedBox(height: 8),
          Text(
            '${c.titreSeance(s.numero)} en cours depuis '
            '${_heure(c.seance!.debut)}.',
            key: const Key('etat-seance'),
          ),
          Text('Mode : ${s.etat.mode.libelle.toLowerCase()}.'),
          const SizedBox(height: 16),
          if (s.estMj)
            BlocConsultation(
              titre: 'Permissions',
              icone: Icons.lock_open_outlined,
              children: [
                FormulairePermissions(
                  valeur: c.parametres,
                  onChange: (p) => _suivre(context, s.enregistrerParametres(p)),
                ),
              ],
            ),
          if (!s.estMj)
            BlocConsultation(
              titre: 'Paramètres de la campagne',
              icone: Icons.tune,
              children: [ResumeParametres(c.parametres)],
            ),
          BlocConsultation(
            titre: 'Graphismes',
            icone: Icons.view_column_outlined,
            children: [
              const Text(
                  'Largeur des menus, sur grand écran ; le corps central '
                  'prend le reste.'),
              _Portions(preferences: widget.preferences),
            ],
          ),
          // Notes de séances (3/12/2026) : PJ autorisés à les modifier.
          if (s.estMj && s.joueurs.isNotEmpty)
            BlocConsultation(
              titre: 'Notes de séances',
              icone: Icons.event_note_outlined,
              children: [
                const Text('PJ autorisés à modifier les notes de toutes les '
                    'séances (le nom et la date restent au MJ) :'),
                for (final m in s.joueurs)
                  CheckboxListTile(
                    key: Key('editeur-notes-${m.uid}'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: c.parametres.editeurNotes(m.uid),
                    title: Text(
                      m.personnageNom.isEmpty ? m.nom : m.personnageNom,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onChanged: (v) => _suivre(
                      context,
                      s.enregistrerParametres(c.parametres.copie(
                        editeursNotes: [
                          for (final u in c.parametres.editeursNotes)
                            if (u != m.uid) u,
                          if (v == true) m.uid,
                        ],
                      )),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Largeur des menus : trois tailles chacun, le corps central prend le reste.
/// Rien ne bouge tant qu'on n'a pas choisi.
class _Portions extends StatelessWidget {
  const _Portions({required this.preferences});

  final PreferencesController preferences;

  static const _gauche = [0.18, 0.22, 0.30];
  static const _droite = [0.22, 0.26, 0.34];
  static const _libelles = ['Étroit', 'Normal', 'Large'];

  @override
  Widget build(BuildContext context) {
    final p = preferences;
    int proche(List<double> tailles, double v) {
      var meilleur = 0;
      for (var i = 1; i < tailles.length; i++) {
        if ((tailles[i] - v).abs() < (tailles[meilleur] - v).abs()) {
          meilleur = i;
        }
      }
      return meilleur;
    }

    Widget choix(
      String cle,
      String titre,
      List<double> tailles,
      double valeur,
      void Function(double) change,
    ) =>
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre),
              const SizedBox(height: 4),
              SegmentedButton<int>(
                key: Key(cle),
                showSelectedIcon: false,
                segments: [
                  for (final (i, l) in _libelles.indexed)
                    ButtonSegment(value: i, label: Text(l)),
                ],
                selected: {proche(tailles, valeur)},
                onSelectionChanged: (s) => change(tailles[s.first]),
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        choix('portion-gauche', 'Menu gauche', _gauche, p.portionGauche,
            (v) => p.changerPortions(v, p.portionDroite)),
        choix('portion-droite', 'Menu droite', _droite, p.portionDroite,
            (v) => p.changerPortions(p.portionGauche, v)),
      ],
    );
  }
}
