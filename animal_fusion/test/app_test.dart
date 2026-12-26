import 'dart:math';

import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/screens/catch_screen.dart';
import 'package:animal_fusion/species.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('fusing adds a hybrid that survives a restart', (tester) async {
    final state = await GameState.load();
    await tester.pumpWidget(AnimalFusionApp(state: state));
    final fuseButton = find.widgetWithText(FilledButton, 'รวมร่าง');
    final hybrid = state.book.fuse(speciesById['tiger']!, speciesById['panda']!)!;
    // Pictures only decode outside the test's fake clock.
    await tester.runAsync(() => precacheImage(AssetImage(hybrid.asset), tester.element(fuseButton)));
    await tester.ensureVisible(fuseButton);
    await tester.tap(fuseButton);
    await tester.pumpAndSettle();
    expect(find.text('ได้สัตว์ชนิดใหม่!'), findsOneWidget);
    expect(state.hybrids, [hybrid]);
    expect(find.text(hybrid.name), findsOneWidget);
    expect((await GameState.load()).hybrids, state.hybrids);

    await tester.ensureVisible(find.text('รวมร่างคู่อื่น'));
    await tester.tap(find.text('รวมร่างคู่อื่น'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(fuseButton);
    await tester.tap(fuseButton);
    await tester.pumpAndSettle();
    expect(find.text('เคยเจอตัวนี้แล้ว'), findsOneWidget);
    expect(state.hybrids.length, 1);
  });

  testWidgets('three misses let the animal flee, a hit catches it', (tester) async {
    final state = await GameState.load();
    await tester.pumpWidget(MaterialApp(home: CatchScreen(region: Region.snow, state: state, random: _Fixed(.999))));
    // The target sits at the far right, so throwing at once always misses.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('จับ!'));
      await tester.pump();
    }
    expect(find.textContaining('หนีไปแล้ว'), findsOneWidget);
    expect(state.caughtIn(Region.snow), 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home: CatchScreen(region: Region.snow, state: state, random: _Fixed(0))));
    await tester.tap(find.text('จับ!'));
    await tester.pump();
    expect(find.textContaining('ได้แล้ว'), findsOneWidget);
    expect(state.caughtIn(Region.snow), 1);
    expect((await GameState.load()).caughtIn(Region.snow), 1);
  });

  testWidgets('screens fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(AnimalFusionApp(state: await GameState.load()));
    await tester.tap(find.text('สมุดสัตว์').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ออกจับ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(regionInfo[Region.home]!.name).last);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('จับ!'), findsOneWidget);
  });
}

class _Fixed implements Random {
  _Fixed(this.value);
  final double value;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => (value * max).floor();
  @override
  bool nextBool() => value < .5;
}
