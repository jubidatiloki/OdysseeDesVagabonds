import 'package:flutter/material.dart';

import '../../data/seance.dart';
import '../../models/campagne.dart';
import '../../widgets/consultation.dart';
import 'campagnes_screen.dart';

/// Notes personnelles du joueur dans la campagne (5/12/2026), consultables
/// et modifiables hors séance (par exemple si le MJ n'en a pas relancé
/// une) : les mêmes qu'en bas du menu de gauche de la séance.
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
  var _charge = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    var texte = '';
    final erreur = await widget.contexte.campagnes.agir((s) async {
      texte = await notesPersonnelles(s.seance, widget.campagne);
    });
    if (!mounted) return;
    setState(() {
      _texte.text = texte;
      _erreur = erreur;
      _charge = true;
    });
  }

  Future<void> _enregistrer() async {
    final messager = ScaffoldMessenger.of(context);
    final texte = _texte.text;
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.seance.ecrireNotesPersonnelles(widget.campagne, texte));
    messager.showSnackBar(SnackBar(content: Text(erreur ?? 'Enregistré.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notes personnelles')),
      body: LargeurLimitee(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_erreur != null)
                Text(
                  _erreur!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Expanded(
                child: _charge
                    ? TextField(
                        key: const Key('texte-notes-perso'),
                        controller: _texte,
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
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  key: const Key('enregistrer-notes-perso'),
                  onPressed: _charge ? _enregistrer : null,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Enregistrer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
