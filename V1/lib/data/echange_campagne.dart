import 'dart:convert';
import 'dart:typed_data';

import '../models/campagne.dart';
import '../models/carte_campagne.dart';
import '../models/seance.dart';
import 'campagnes.dart';

/// Export et import d'une campagne (4/12/2026), dans un fichier JSON :
/// nom, description, paramètres, script et notes du MJ, notes de séances,
/// cartes (image comprise) avec leur grille, leur brouillard, leurs
/// marqueurs, les pions des créatures et les créatures préparées.
/// Pas les joueurs, ni la séance en cours : la campagne importée est une
/// nouvelle campagne, sans joueurs, dont on est le MJ.
abstract final class EchangeCampagne {
  static const String format = 'odyssee-vagabonds-campagne';
  static const int version = 1;

  /// « campagne_valfroid_20261204.json ».
  static String nomFichier(Campagne c, DateTime date) {
    final nom = c.nom
        .toLowerCase()
        .replaceAll(RegExp('[àâä]'), 'a')
        .replaceAll(RegExp('[éèêë]'), 'e')
        .replaceAll(RegExp('[îï]'), 'i')
        .replaceAll(RegExp('[ôö]'), 'o')
        .replaceAll(RegExp('[ùûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp('[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    String deux(int n) => n.toString().padLeft(2, '0');
    return 'campagne_${nom.isEmpty ? 'odv' : nom}_'
        '${date.year}${deux(date.month)}${deux(date.day)}.json';
  }

  /// Le texte est-il un export de campagne ?
  static bool estCampagne(String texte) {
    try {
      final j = jsonDecode(texte);
      return j is Map && j['format'] == format;
    } catch (_) {
      return false;
    }
  }

  /// MJ : toute la campagne, en JSON.
  static Future<String> exporter(ServiceCampagnes s, Campagne c) async {
    final prive = await s.lirePrive(c.id);
    final recaps = await s.lireRecaps(c.id);
    final dates = await s.lireDatesRecaps(c.id);
    final preparees = await s.ecouterPreparees(c).first;
    final cartes = <Map<String, dynamic>>[];
    for (final carte in await s.ecouterCartes(c).first) {
      final image = await s.lireImageCarte(c, carte);
      final pions = await s.ecouterPions(c, carte).first;
      final marqueurs = await s.ecouterMarqueurs(c, carte).first;
      cartes.add({
        'id': carte.id,
        ...carte.versJson(),
        'image': base64Encode(image),
        // Seuls les pions des créatures préparées : les autres suivent des
        // personnages ou des créatures de la partie, pas reprises.
        'pions': {
          for (final p in pions)
            if (p.preparee) p.id: p.versJson(),
        },
        'marqueurs': [for (final m in marqueurs) m.versJson()],
      });
    }
    return const JsonEncoder.withIndent(' ').convert({
      'format': format,
      'version': version,
      'nom': c.nom,
      'description': c.description,
      'parametres': c.parametres.versJson(),
      'prive': prive.versJson(),
      'recaps': {for (final e in recaps.entries) '${e.key}': e.value},
      'datesRecaps': {
        for (final e in dates.entries) '${e.key}': e.value.toIso8601String(),
      },
      'cartes': cartes,
      'preparees': {
        for (final p in preparees)
          p.id: {...p.versPublic(c.parametres), ...p.versMj()},
      },
    });
  }

  /// Crée une nouvelle campagne à partir d'un export ; rend la campagne.
  static Future<Campagne> importer(
    ServiceCampagnes s,
    String texte, {
    required String mjNom,
  }) async {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(texte) as Map<String, dynamic>;
    } catch (_) {
      throw const ErreurCampagne('Ce fichier n\'est pas une campagne.');
    }
    if (j['format'] != format) {
      throw const ErreurCampagne('Ce fichier n\'est pas une campagne.');
    }
    final parametres = ParametresCampagne.depuisJson(j['parametres']);
    final c = await s.creer(
      nom: j['nom'] as String? ?? 'Campagne importée',
      mjNom: mjNom,
      description: j['description'] as String? ?? '',
      prive: PriveCampagne.depuisJson(j['prive']),
      parametres: parametres,
    );
    for (final e in (j['recaps'] as Map<String, dynamic>? ?? {}).entries) {
      final n = int.tryParse(e.key);
      if (n != null && e.value is String) {
        await s.ecrireRecap(c.id, n, e.value as String);
      }
    }
    for (final e in (j['datesRecaps'] as Map<String, dynamic>? ?? {}).entries) {
      final n = int.tryParse(e.key);
      final d = DateTime.tryParse('${e.value}');
      if (n != null && d != null) await s.ecrireDateRecap(c.id, n, d);
    }
    // Cartes : nouvel identifiant à chaque carte importée.
    final nouvellesCartes = <String, CarteCampagne>{};
    final pionsParCarte = <String, Map<String, dynamic>>{};
    for (final x in j['cartes'] as List<dynamic>? ?? const []) {
      final m = x as Map<String, dynamic>;
      final ancienne = CarteCampagne.depuisJson('${m['id']}', m);
      final avant = {for (final k in await s.ecouterCartes(c).first) k.id};
      await s.ajouterCarte(
        c,
        nom: ancienne.nom,
        image: Uint8List.fromList(base64Decode(m['image'] as String? ?? '')),
        largeur: ancienne.largeur,
        hauteur: ancienne.hauteur,
      );
      final ajoutee = (await s.ecouterCartes(c).first)
          .firstWhere((k) => !avant.contains(k.id));
      final reglee = ajoutee.copie(
        diffusee: false,
        visiblePour: const [],
        grille: ancienne.grille,
        colonnes: ancienne.colonnes,
        epaisseur: ancienne.epaisseur,
        decalageX: ancienne.decalageX,
        decalageY: ancienne.decalageY,
        brouillard: ancienne.brouillard,
      );
      await s.modifierCarte(c, reglee);
      nouvellesCartes[ancienne.id] = reglee;
      pionsParCarte[ancienne.id] =
          m['pions'] as Map<String, dynamic>? ?? const {};
      for (final mq in m['marqueurs'] as List<dynamic>? ?? const []) {
        await s.placerMarqueur(
          c,
          reglee,
          MarqueurCarte.depuisJson('', mq as Map<String, dynamic>),
        );
      }
    }
    // Créatures préparées : liées à leur nouvelle carte, nouvel id (leur
    // pion suit).
    final nouveauxIds = <String, String>{};
    for (final e in (j['preparees'] as Map<String, dynamic>? ?? {}).entries) {
      final d = e.value as Map<String, dynamic>;
      final p = CreatureSeance.depuisDocuments(e.key, d, d);
      final carte = nouvellesCartes[p.carte];
      if (carte == null) continue;
      nouveauxIds[p.id] = await s.preparerCreature(
        c,
        CreatureSeance.depuisDocuments(
            '', {...d, 'cachee': true}, {...d, 'carte': carte.id}),
      );
    }
    for (final e in pionsParCarte.entries) {
      final carte = nouvellesCartes[e.key]!;
      for (final p in e.value.entries) {
        final pion = PionCarte.depuisJson(
            nouveauxIds[p.key] ?? p.key, p.value as Map<String, dynamic>);
        if (!pion.preparee || !nouveauxIds.containsKey(p.key)) continue;
        await s.placerPion(c, carte, pion);
      }
    }
    return c;
  }
}
