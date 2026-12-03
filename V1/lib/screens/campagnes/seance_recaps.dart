import 'package:flutter/material.dart';

import '../../models/campagne.dart';
import '../../widgets/cadre_repliable.dart';
import '../../widgets/consultation.dart';
import '../../widgets/dialogue_texte.dart';
import '../fiche/onglet_historique.dart' show formaterDate;
import 'campagnes_screen.dart';

/// Notes de séances : un récapitulatif par séance, de la plus récente à la
/// plus ancienne, avec sa date. Le MJ les écrit, pendant ou après la séance ;
/// les joueurs les lisent.
class OngletRecaps extends StatefulWidget {
  const OngletRecaps({
    super.key,
    required this.contexte,
    required this.campagne,
    this.lecture = false,
    this.editeur = false,
  });

  /// Joueur autorisé par le MJ (3/12/2026) : modifie les textes, pas le nom
  /// ni la date.
  final bool editeur;

  final ContexteCampagnes contexte;
  final Campagne campagne;

  /// Joueur : récapitulatifs du MJ, sans les modifier.
  final bool lecture;

  @override
  State<OngletRecaps> createState() => _OngletRecapsState();
}

class _OngletRecapsState extends State<OngletRecaps>
    with AutomaticKeepAliveClientMixin {
  final Map<int, TextEditingController> _textes = {};

  /// Textes tels qu'ils sont enregistrés : le bouton sait s'il y a du neuf.
  final Map<int, String> _enregistres = {};
  Map<int, DateTime> _dates = {};

  /// Noms changés ici : affichés sans attendre la campagne à jour.
  final Map<int, String> _noms = {};
  var _charge = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    var recaps = <int, String>{};
    var dates = <int, DateTime>{};
    await widget.contexte.campagnes.agir((s) async {
      recaps = await s.lireRecaps(widget.campagne.id);
      dates = await s.lireDatesRecaps(widget.campagne.id);
    });
    if (!mounted) return;
    setState(() {
      _charge = true;
      _dates = dates;
      for (final e in recaps.entries) {
        _texte(e.key).text = e.value;
        _enregistres[e.key] = e.value;
      }
    });
  }

  /// Relit les notes ; un texte en cours de modification est gardé.
  Future<void> _recharger() async {
    final modifies = {
      for (final e in _textes.entries)
        if (e.value.text != (_enregistres[e.key] ?? '')) e.key,
    };
    var recaps = <int, String>{};
    final erreur = await widget.contexte.campagnes.agir((s) async {
      recaps = await s.lireRecaps(widget.campagne.id);
    });
    if (!mounted || erreur != null) return;
    setState(() {
      for (final e in recaps.entries) {
        if (modifies.contains(e.key)) continue;
        _texte(e.key).text = e.value;
        _enregistres[e.key] = e.value;
      }
    });
  }

  TextEditingController _texte(int n) => _textes[n] ??= TextEditingController()
    ..addListener(() => setState(() {}));

  /// Date d'une séance : notée, sinon le début de la dernière séance.
  DateTime? _date(int n) {
    final s = widget.campagne.seance;
    return _dates[n] ?? (s?.numero == n ? s?.debut : null);
  }

  String _nom(int n) => _noms[n] ?? widget.campagne.nomsSeances[n] ?? '';

  Future<void> _nommer(int n) async {
    final messager = ScaffoldMessenger.of(context);
    final nom = await showDialog<String>(
      context: context,
      builder: (_) => DialogueTexte(
        titre: 'Nom de la séance $n',
        valeur: _nom(n),
        exemple: 'Ex. : La tour noire',
        cleChamp: 'champ-nom-seance',
        cleValider: 'valider-nom-seance',
      ),
    );
    if (nom == null) return;
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.nommerSeance(widget.campagne, n, nom));
    if (erreur != null) {
      messager.showSnackBar(SnackBar(content: Text(erreur)));
    } else if (mounted) {
      setState(() => _noms[n] = nom.trim());
    }
  }

  String _sousTitre(int n) {
    final d = _date(n);
    final enCours =
        widget.campagne.seance?.numero == n && widget.campagne.seance!.enCours;
    return [
      if (d != null)
        formaterDate(d)
      else if (!widget.lecture)
        'Date à préciser',
      if (enCours) 'en cours',
    ].join(' · ');
  }

  /// Enregistre le texte (3/12/2026) : si les notes ont changé entre-temps
  /// (lignes ajoutées par le MJ, un autre joueur…), les lignes ajoutées à la
  /// fin sont gardées ; sinon, on demande avant de remplacer.
  Future<void> _enregistrer(int n) async {
    final messager = ScaffoldMessenger.of(context);
    var texte = _texte(n).text;
    final base = (_enregistres[n] ?? '').trimRight();
    var actuel = base;
    final lecture = await widget.contexte.campagnes.agir((s) async {
      actuel = (await s.lireRecaps(widget.campagne.id))[n] ?? '';
    });
    if (!mounted) return;
    var fusion = false;
    if (lecture == null && actuel.trimRight() != base) {
      if (actuel.startsWith(base) && texte.startsWith(base)) {
        final ajout = actuel.substring(base.length).trim();
        if (ajout.isNotEmpty) texte = '${texte.trimRight()}\n$ajout';
        fusion = true;
      } else {
        final choix = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            key: const Key('conflit-recap'),
            title: const Text('Notes modifiées entre-temps'),
            content: const Text(
                'Quelqu\'un d\'autre a modifié ces notes depuis que tu les as '
                'ouvertes. Remplacer par ton texte, ou reprendre le leur ?'),
            actions: [
              TextButton(
                key: const Key('reprendre-recap'),
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Reprendre le leur'),
              ),
              FilledButton(
                key: const Key('remplacer-recap'),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Remplacer'),
              ),
            ],
          ),
        );
        if (!mounted || choix == null) return;
        if (!choix) {
          setState(() {
            _texte(n).text = actuel;
            _enregistres[n] = actuel;
          });
          return;
        }
      }
    }
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.ecrireRecap(widget.campagne.id, n, texte));
    if (erreur == null && mounted) {
      setState(() {
        if (fusion) _texte(n).text = texte;
        _enregistres[n] = texte;
      });
    }
    messager.showSnackBar(SnackBar(
      content: Text(erreur ??
          (fusion
              ? 'Enregistré, avec les lignes ajoutées entre-temps.'
              : 'Enregistré.')),
    ));
  }

  Future<void> _choisirDate(int n) async {
    final messager = ScaffoldMessenger.of(context);
    final date = await showDatePicker(
      context: context,
      initialDate: _date(n) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Date de la séance $n',
    );
    if (date == null) return;
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.ecrireDateRecap(widget.campagne.id, n, date));
    if (erreur != null) {
      messager.showSnackBar(SnackBar(content: Text(erreur)));
    } else if (mounted) {
      setState(() => _dates = {..._dates, n: date});
    }
  }

  @override
  void dispose() {
    for (final t in _textes.values) {
      t.dispose();
    }
    super.dispose();
  }

  Widget _liste(String resume, List<Widget> cadres) {
    final theme = Theme.of(context);
    return LargeurLimitee(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child:
                    Text('Notes de séances', style: theme.textTheme.titleLarge),
              ),
              // Notes relues (3/12/2026) : celles du MJ ou d'un autre joueur.
              IconButton(
                key: const Key('recharger-recaps'),
                tooltip: 'Recharger',
                onPressed: _recharger,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Text(
            resume,
            key: const Key('resume-recaps'),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          for (final c in cadres) ...[const SizedBox(height: 12), c],
        ],
      ),
    );
  }

  Widget _lecture() {
    final ecrits = [
      for (final e in _textes.entries)
        if (e.value.text.trim().isNotEmpty) e,
    ]..sort((a, b) => b.key.compareTo(a.key));
    if (ecrits.isEmpty) {
      return const Center(
        child: TexteAVenir('Le MJ n\'a pas encore écrit de récapitulatif.'),
      );
    }
    return _liste(
      '${ecrits.length} récapitulatif${ecrits.length > 1 ? 's' : ''} du MJ',
      [
        for (final e in ecrits)
          KeyedSubtree(
            key: Key('recap-lecture-${e.key}'),
            child: CadreRepliable(
              key: PageStorageKey('recap-${e.key}'),
              cle: 'recap-${e.key}',
              icone: Icons.event_note_outlined,
              titre: Campagne.titre(e.key, _nom(e.key)),
              sousTitre: _sousTitre(e.key),
              enfants: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SelectableText(e.value.text),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cadreMj(int n, int derniere) {
    final modifie = _texte(n).text != (_enregistres[n] ?? '');
    final sauve = !modifie && _texte(n).text.isNotEmpty;
    return CadreRepliable(
      key: PageStorageKey('recap-$n'),
      cle: 'recap-$n',
      icone: Icons.event_note_outlined,
      titre: Campagne.titre(n, _nom(n)),
      sousTitre: _sousTitre(n),
      // Les séances passées sont réduites : la dernière reste sous la main.
      ouvertAuDepart: n == derniere,
      droite: widget.editeur
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: Key('nom-recap-$n'),
                  tooltip: 'Nommer la séance',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _nommer(n),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: Key('date-recap-$n'),
                  tooltip: 'Choisir la date',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _choisirDate(n),
                  icon: const Icon(Icons.calendar_month_outlined),
                ),
              ],
            ),
      enfants: [
        const SizedBox(height: 8),
        TextField(
          key: Key('recap-$n'),
          controller: _texte(n),
          minLines: 4,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Ce qui s\'est passé, ce qu\'il faut retenir…',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.tonalIcon(
            key: Key('enregistrer-recap-$n'),
            onPressed: modifie ? () => _enregistrer(n) : null,
            icon: Icon(sauve ? Icons.check : Icons.save_outlined),
            label: Text(sauve ? 'Enregistré' : 'Enregistrer'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_charge) return const Center(child: CircularProgressIndicator());
    if (widget.lecture) return _lecture();
    final derniere = widget.campagne.seance?.numero ?? 0;
    if (derniere == 0) {
      return const Center(
        child: TexteAVenir('Aucune séance pour l\'instant.'),
      );
    }
    final ecrits = _enregistres.values.where((t) => t.trim().isNotEmpty).length;
    return _liste(
      '$derniere séance${derniere > 1 ? 's' : ''} · '
      '$ecrits récapitulatif${ecrits > 1 ? 's' : ''} écrit${ecrits > 1 ? 's' : ''}',
      [for (var n = derniere; n >= 1; n--) _cadreMj(n, derniere)],
    );
  }
}
