import 'package:flutter/material.dart';

import '../../models/campagne.dart';
import '../../widgets/consultation.dart';
import '../creation_screen.dart';
import 'campagnes_screen.dart';
import 'creation_campagne_screen.dart';
import 'fiche_partagee_screen.dart';
import 'notes_personnelles_screen.dart';
import 'rejoindre_campagne_screen.dart';
import 'seance_recaps.dart';

/// Page d'une campagne pour un joueur : présentation, séance en cours, son
/// personnage, les autres membres ; changer de personnage ou quitter.
class CampagneJoueurScreen extends StatelessWidget {
  const CampagneJoueurScreen({
    super.key,
    required this.contexte,
    required this.campagneId,
  });

  final ContexteCampagnes contexte;
  final String campagneId;

  /// Choix « Créer un nouveau personnage » de la fenêtre de changement.
  static const _nouveau = '__nouveau__';

  Future<void> _changerPersonnage(
    BuildContext context,
    Campagne c,
    MembreCampagne? moi,
  ) async {
    final personnages = contexte.personnages.personnages;
    // Mêmes règles que pour rejoindre (4/12/2026) : personnages admis
    // seulement, et création d'un nouveau personnage possible.
    var id = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Changer de personnage'),
        children: [
          if (!c.parametres.personnageExistant)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Le MJ demande un nouveau personnage, créé pour cette '
                'campagne.',
                key: const Key('nouveau-personnage-demande'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          for (final p in personnages)
            SimpleDialogOption(
              key: Key('changer-${p.id}'),
              onPressed: personnageAdmis(c, p)
                  ? () => Navigator.pop(context, p.id)
                  : null,
              child: ListTile(
                enabled: personnageAdmis(c, p),
                title: Text(p.nom),
                subtitle: Text([
                  resumePersonnage(contexte, p),
                  if (!personnageAdmis(c, p)) 'créé avant la campagne : refusé',
                ].join(' · ')),
                selected: p.id == moi?.personnageId,
              ),
            ),
          SimpleDialogOption(
            key: const Key('creer-personnage-changer'),
            onPressed: () => Navigator.pop(context, _nouveau),
            child: const ListTile(
              leading: Icon(Icons.person_add_alt_1_outlined),
              title: Text('Créer un nouveau personnage'),
            ),
          ),
        ],
      ),
    );
    if (id == _nouveau && context.mounted) {
      id = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => CreationScreen(
            referentiel: contexte.referentiel,
            controller: contexte.personnages,
            rendreLeNouveau: true,
          ),
        ),
      );
    }
    final p = id == null ? null : contexte.personnages.parId(id);
    if (p == null ||
        p.id == moi?.personnageId ||
        !personnageAdmis(c, p) ||
        !context.mounted) {
      return;
    }
    // Nouvelle demande : le MJ valide le changement.
    final erreur = await contexte.campagnes.agir((s) async {
      if (c.joueurs.contains(s.uid)) await s.quitter(c);
      await s.demander(c, membrePour(contexte, p));
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(erreur ?? 'Demande envoyée : le MJ doit accepter ${p.nom}.'),
      ));
    }
  }

  Future<void> _quitter(BuildContext context, Campagne c, bool membre) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(membre ? 'Quitter « ${c.nom} » ?' : 'Annuler la demande ?'),
        content: Text(membre
            ? 'Il faudra un nouveau code et l\'accord du MJ pour revenir.'
            : 'Le MJ ne verra plus ta demande.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Rester'),
          ),
          FilledButton(
            key: const Key('confirmer-quitter'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(membre ? 'Quitter' : 'Annuler la demande'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    final erreur = await contexte.campagnes.agir((s) => s.quitter(c));
    if (erreur == null) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: contexte.campagnes,
      builder: (context, _) {
        final c = contexte.campagnes.parId(campagneId);
        final uid = contexte.campagnes.uid;
        if (c == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: TexteAVenir('Tu ne fais plus partie de cette campagne.'),
            ),
          );
        }
        final membre = c.joueurs.contains(uid);
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: Text(c.nom, overflow: TextOverflow.ellipsis)),
          body: LargeurLimitee(
            child: StreamBuilder<List<MembreCampagne>>(
              stream: contexte.campagnes.serviceActuel?.ecouterMembres(c.id),
              builder: (context, snap) {
                final membres = snap.data ?? const [];
                MembreCampagne? moi;
                for (final m in membres) {
                  if (m.uid == uid) moi = m;
                }
                final autres = [
                  for (final m in membres)
                    if (m.uid != uid && m.statut == StatutMembre.accepte) m,
                ];
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (membre && c.seanceEnCours)
                      BandeauSeance(campagne: c, contexte: contexte),
                    BlocConsultation(
                      titre: 'La campagne',
                      icone: Icons.menu_book_outlined,
                      children: [
                        Text('MJ : ${c.mjNom}'),
                        Text(
                          membre
                              ? StatutMembre.accepte.libelle
                              : StatutMembre.demande.libelle,
                          key: const Key('statut-joueur'),
                          style: TextStyle(
                            color: membre
                                ? theme.colorScheme.primary
                                : theme.colorScheme.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (c.seance case final s? when !s.enCours)
                          Text('Dernière séance : n° ${s.numero}'),
                        if (c.description.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(c.description),
                        ],
                      ],
                    ),
                    BlocConsultation(
                      titre: 'Paramètres de la campagne',
                      icone: Icons.tune,
                      children: [ResumeParametres(c.parametres)],
                    ),
                    BlocConsultation(
                      titre: 'Mon personnage',
                      icone: Icons.person_outline,
                      children: [
                        if (moi != null)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(moi.personnageNom),
                            subtitle: Text(moi.personnageResume),
                          ),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('changer-personnage'),
                              onPressed: () =>
                                  _changerPersonnage(context, c, moi),
                              icon: const Icon(Icons.swap_horiz),
                              label: const Text('Changer de personnage'),
                            ),
                            TextButton.icon(
                              key: const Key('quitter-campagne'),
                              onPressed: () => _quitter(context, c, membre),
                              icon: const Icon(Icons.logout),
                              label: Text(membre
                                  ? 'Quitter la campagne'
                                  : 'Annuler la demande'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Notes personnelles (5/12/2026), aussi hors séance.
                    if (membre)
                      BlocConsultation(
                        titre: 'Notes personnelles',
                        icone: Icons.edit_note,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              key: const Key('notes-personnelles'),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => NotesPersonnellesScreen(
                                    contexte: contexte,
                                    campagne: c,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.edit_note),
                              label: const Text('Lire et écrire mes notes'),
                            ),
                          ),
                        ],
                      ),
                    if (membre)
                      BlocConsultation(
                        titre: 'Séances précédentes',
                        icone: Icons.event_note_outlined,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              key: const Key('recaps-joueur'),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => Scaffold(
                                    appBar: AppBar(
                                      title: const Text('Séances précédentes'),
                                    ),
                                    body: OngletRecaps(
                                      contexte: contexte,
                                      campagne: c,
                                      lecture:
                                          !c.parametres.editeurNotes(uid ?? ''),
                                      editeur: true,
                                    ),
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.menu_book_outlined),
                              label: const Text('Lire les récapitulatifs'),
                            ),
                          ),
                        ],
                      ),
                    if (membre)
                      BlocConsultation(
                        titre: 'Les autres joueurs',
                        icone: Icons.groups_outlined,
                        children: [
                          if (autres.isEmpty)
                            const TexteAVenir('Personne d\'autre pour '
                                'l\'instant.'),
                          for (final m in autres)
                            ListTile(
                              key: Key('membre-${m.uid}'),
                              contentPadding: EdgeInsets.zero,
                              title: Text('${m.personnageNom} (${m.nom})'),
                              subtitle: Text(m.personnageResume),
                              trailing: c.parametres
                                      .fichesEntrePj(enSeance: c.seanceEnCours)
                                  ? const Icon(Icons.chevron_right)
                                  : null,
                              onTap: c.parametres
                                      .fichesEntrePj(enSeance: c.seanceEnCours)
                                  ? () =>
                                      ouvrirFichePartagee(context, contexte, m)
                                  : null,
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
