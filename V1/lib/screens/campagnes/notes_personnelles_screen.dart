import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/seance.dart';
import '../../models/campagne.dart';
import '../../widgets/consultation.dart';
import 'campagnes_screen.dart';

/// Notes personnelles du joueur dans la campagne (5/12/2026), consultables
/// et modifiables hors séance (par exemple si le MJ n'en a pas relancé
/// une) : les mêmes qu'en bas du menu de gauche de la séance. Suivies en
/// direct et enregistrées automatiquement (6/12/2026).
class NotesPersonnellesScreen extends StatefulWidget {
  const NotesPersonnellesScreen({
    super.key,
    required this.contexte,
    required this.campagne,
  });

  final ContexteCampagnes contexte;
  final Campagne campagne;

  @override
  State<NotesPersonnellesScreen> createState() =>
      _NotesPersonnellesScreenState();
}

class _NotesPersonnellesScreenState extends State<NotesPersonnellesScreen> {
  final _texte = TextEditingController();
  StreamSubscription<String?>? _abonnement;
  Timer? _auto;
  var _charge = false;
  var _enCours = false;
  var _reprise = false;
  var _enregistre = '';
  String? _erreur;

  bool get _modifie => _texte.text != _enregistre;

  @override
  void initState() {
    super.initState();
    final s = widget.contexte.campagnes.serviceActuel;
    if (s == null) {
      _erreur = 'Connecte-toi pour jouer en campagne.';
      return;
    }
    _abonnement = s.seance.ecouterNotesPersonnelles(widget.campagne).listen(
      (v) async {
        if (v == null) {
          // Jamais enregistrées : les anciennes notes par séance.
          if (_reprise || _charge) return;
          _reprise = true;
          final t = await notesPersonnelles(s.seance, widget.campagne);
          if (mounted && !_charge) _recevoir(t);
          return;
        }
        _recevoir(v);
      },
      onError: (Object e) {
        if (mounted) setState(() => _erreur = '$e');
      },
    );
  }

  /// Texte reçu (chargé, ou modifié ailleurs) : repris s'il n'est pas en
  /// cours de frappe.
  void _recevoir(String t) {
    if (!mounted) return;
    setState(() {
      if (!_charge || !_modifie) _texte.text = t;
      _enregistre = t;
      _charge = true;
    });
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    _auto?.cancel();
    // Tapé et pas encore enregistré : enregistré en partant.
    if (_charge && _modifie) {
      final texte = _texte.text;
      unawaited(widget.contexte.campagnes.agir(
          (s) => s.seance.ecrireNotesPersonnelles(widget.campagne, texte)));
    }
    _texte.dispose();
    super.dispose();
  }

  void _modifier(String _) {
    _auto?.cancel();
    _auto = Timer(const Duration(seconds: 2), () => _enregistrer(auto: true));
    setState(() {});
  }

  Future<void> _enregistrer({bool auto = false}) async {
    _auto?.cancel();
    final messager = ScaffoldMessenger.of(context);
    final texte = _texte.text;
    setState(() => _enCours = true);
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.seance.ecrireNotesPersonnelles(widget.campagne, texte));
    if (!mounted) return;
    setState(() {
      _enCours = false;
      if (erreur == null) _enregistre = texte;
    });
    if (!auto || erreur != null) {
      messager.showSnackBar(SnackBar(content: Text(erreur ?? 'Enregistré.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Notes personnelles')),
      body: LargeurLimitee(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_erreur != null)
                Text(_erreur!,
                    style: TextStyle(color: theme.colorScheme.error)),
              Expanded(
                child: _charge
                    ? TextField(
                        key: const Key('texte-notes-perso'),
                        controller: _texte,
                        onChanged: _modifier,
                        expands: true,
                        maxLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Pour toute la campagne, visibles par '
                              'toi seul.',
                        ),
                      )
                    : const Center(child: CircularProgressIndicator()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      !_charge
                          ? 'Chargement…'
                          : _enCours
                              ? 'Enregistrement…'
                              : _modifie
                                  ? 'Modifications non enregistrées'
                                  : 'Enregistré',
                      key: const Key('etat-notes-perso'),
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('enregistrer-notes-perso'),
                    onPressed: _charge ? _enregistrer : null,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
