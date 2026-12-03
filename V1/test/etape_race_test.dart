import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odyssee_vagabonds/models/race.dart';
import 'package:odyssee_vagabonds/screens/creation/etape_race.dart';
import 'package:odyssee_vagabonds/screens/races_screen.dart';
import 'package:odyssee_vagabonds/theme.dart';
import 'package:odyssee_vagabonds/widgets/profil_classe.dart';

void main() {
  testWidgets(
      'création, race : modificateurs en couleur sur la ligne '
      '« Caractéristiques », origine dans le même style', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final races =
        (jsonDecode(File('assets/data/races.json').readAsStringSync()) as List)
            .map((e) => Race.depuisJson(e as Map<String, dynamic>))
            .where((r) => r.id == 'demi-elfe' || r.id == 'demi-orque')
            .toList();
    final demiElfe = races.firstWhere((r) => r.id == 'demi-elfe');
    await tester.pumpWidget(
      MaterialApp(
        theme: themeOdv(Brightness.dark),
        home: Scaffold(
          body: EtapeRace(
            races: races,
            race: demiElfe,
            origineId: 'humaine',
            optionPassifId: null,
            onRace: (_) {},
            onOrigine: (_) {},
            onOptionPassif: (_) {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // Demi-orque : « +3 FOR » une seule fois (plus à côté du dé de mana),
    // en vert.
    final force = find.text('+3 FOR');
    expect(force, findsOneWidget);
    expect(
      tester.widget<Text>(force).style?.color,
      couleurModificateur(3, Brightness.dark),
    );
    expect(find.byType(LigneModificateurs), findsNWidgets(2));
    // Origine humaine : modificateurs en couleur, passif en ligne libellée
    expect(
      tester.widget<Text>(find.text('−1 FOR')).style?.color,
      couleurModificateur(-1, Brightness.dark),
    );
    expect(
      find.textContaining('Entre deux mondes : ', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets(
      'création, race : fiche complète au survol de la souris, bouton '
      '« Détails » pour le téléphone (4/12/2026)', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final races =
        (jsonDecode(File('assets/data/races.json').readAsStringSync()) as List)
            .map((e) => Race.depuisJson(e as Map<String, dynamic>))
            .where((r) => r.id == 'demi-orque')
            .toList();
    await tester.pumpWidget(
      MaterialApp(
        theme: themeOdv(Brightness.dark),
        home: Scaffold(
          body: SizedBox(
            width: 700,
            child: EtapeRace(
              races: races,
              race: null,
              origineId: null,
              optionPassifId: null,
              onRace: (_) {},
              onOrigine: (_) {},
              onOptionPassif: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('bulle-survol')), findsNothing);
    final souris = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(souris.removePointer);
    await souris.addPointer(location: Offset.zero);
    await souris.moveTo(tester.getCenter(find.text(races.first.nom).first));
    await tester.pump();
    // Passage rapide : rien.
    expect(find.byKey(const Key('bulle-survol')), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('bulle-survol')), findsOneWidget);
    expect(find.byType(RaceDetail), findsOneWidget);
    // La souris s'en va : la bulle se ferme.
    await souris.moveTo(const Offset(5, 990));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('bulle-survol')), findsNothing);
    // Téléphone : le bouton « Détails » ouvre la fiche.
    await tester.tap(find.byKey(const Key('details-race-demi-orque')));
    await tester.pumpAndSettle();
    expect(find.byType(RaceDetailScreen), findsOneWidget);
  });
}
