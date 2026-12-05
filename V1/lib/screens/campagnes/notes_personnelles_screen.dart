import 'package:flutter/material.dart';

import '../../models/campagne.dart';
import '../../widgets/consultation.dart';
import 'campagnes_screen.dart';

/// Notes personnelles du joueur (5/12/2026), consultables et modifiables
/// hors séance, par exemple si le MJ n'en a pas encore relancé une. Une
/// note par séance (la même qu'en bas du menu de gauche de la séance) ;
/// la dernière séance est choisie au départ.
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
  late int _numero = widget.campagne.seance?.numero ?? 0;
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
    setState(() {
      _charge = false;
      _erreur = null;
    });
    final numero = _numero;
    var texte = '';
    final erreur = await widget.contexte.campagnes.agir((s) async {
      texte = await s.seance.lireNote(widget.campagne, numero);
    });
    if (!mounted || numero != _numero) return;
    setState(() {
      _texte.text = texte;
      _erreur = erreur;
      _charge = true;
    });
  }

  Future<void> _enregistrer() async {
    final messager = ScaffoldMessenger.of(context);
    final texte = _texte.text;
    final numero = _numero;
    final erreur = await widget.contexte.campagnes
        .agir((s) => s.seance.ecrireNote(widget.campagne, numero, texte));
    messager.showSnackBar(SnackBar(content: Text(erreur ?? 'Enregistré.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.campagne;
    final derniere = c.seance?.numero ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Notes personnelles')),
      body: LargeurLimitee(
        child: derniere == 0
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: TexteAVenir('Tes notes personnelles s\'écrivent '
                      'séance par séance : la première n\'a pas encore '
                      'commencé.'),
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<int>(
                      key: const Key('notes-perso-seance'),
                      initialValue: _numero,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Séance',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (var n = derniere; n >= 1; n--)
                          DropdownMenuItem(
                            value: n,
                            child: Text(
                              c.titreSeance(n),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (n) {
                        if (n == null || n == _numero) return;
                        _numero = n;
                        _charger();
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_erreur != null)
                      Text(
                        _erreur!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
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
                                hintText: 'Visibles par toi seul.',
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
