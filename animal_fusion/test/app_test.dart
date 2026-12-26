import 'dart:math';

import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/screens/catch_screen.dart';
import 'package:animal_fusion/species.dart';
import 'package:animal_fusion/zoo/zoo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('fusing adds a hybrid that survives a restart', (tester) async {
    final state = await GameState.load();
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await tester.tap(find.text('รวมร่าง').last);
    await tester.pumpAndSettle();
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

  testWidgets('an animal is placed, looked after and moved', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await GameState.load(), zoo = state.zoo;
    state.addCaught(speciesById['cow']!);
    // The park never stands still, so pumpAndSettle would wait forever.
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(AnimalFusionApp(state: state));
    await settle();
    await tester.tap(find.bySemanticsLabel('โซน${Zone.farm.label}'));
    await settle();
    await tester.tap(find.bySemanticsLabel('คอกว่าง วางสัตว์').first);
    await settle();
    // The cow belongs on the farm, so it is offered first.
    await tester.tap(find.text('วางลง'));
    await settle();
    final pen = zoo.penOf(Creature.pure(speciesById['cow']!))!;
    expect(pen.zone, Zone.farm);

    await tester.tap(find.bySemanticsLabel('วัว ${pen.hearts} หัวใจ'));
    await settle();
    expect(find.text(speciesById['cow']!.fact), findsOneWidget);
    await tester.tap(find.text('จัดคอก'));
    await settle();
    final coins = zoo.coins, hearts = pen.hearts;
    await tester.tap(find.text(Decor.tree.label));
    await tester.tap(find.text(Decor.toy.label));
    await settle();
    expect(pen.hearts, hearts + 1);
    expect(zoo.coins, coins - 2 * decorPrice);
    await tester.tap(find.bySemanticsLabel('ย้ายไปโซน${Zone.snow.label}'));
    await settle();
    expect(zoo.penOf(Creature.pure(speciesById['cow']!))!.zone, Zone.snow);
    await tester.tap(find.text('‹ สวน'));
    await settle();
    expect(find.bySemanticsLabel(RegExp('^วัว')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the day ends, is summed up, and a new one starts', (tester) async {
    final state = await GameState.load(), zoo = state.zoo;
    await tester.pumpWidget(AnimalFusionApp(state: state));
    zoo.visit(Mood.love);
    zoo.pass(Zoo.dayLength);
    await tester.pump();
    await tester.tap(find.text('ค่ำแล้ว ปิดสวนดูผลวันนี้'));
    await tester.pumpAndSettle();
    expect(find.text('ปิดสวนวันที่ 1'), findsOneWidget);
    expect(find.text('คนดู 1 ครั้ง'), findsOneWidget);
    await tester.ensureVisible(find.text('เปิดวันใหม่'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('เปิดวันใหม่'));
    await tester.pump();
    expect((zoo.day, zoo.visits), (2, 0));
    expect(find.text('วันที่ 2'), findsWidgets);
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
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final state = await GameState.load();
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await settle();
    // All four starters have a pen, so there is nobody to choose yet.
    await tester.tap(find.bySemanticsLabel('คอกว่าง วางสัตว์').first);
    await settle();
    expect(find.text('วางลง'), findsNothing);
    await tester.tap(find.text('‹ กลับ'));
    await settle();
    state.addCaught(speciesById['zebra']!);
    await tester.tap(find.bySemanticsLabel('คอกว่าง วางสัตว์').first);
    await settle();
    expect(find.text('วางลง'), findsOneWidget);
    await tester.tap(find.text('ดูภาพ'));
    await settle();
    await tester.ensureVisible(find.text('ปิด'));
    await settle();
    await tester.tap(find.text('ปิด'));
    await settle();
    await tester.tap(find.text('วางลง'));
    await settle();
    await tester.tap(find.bySemanticsLabel(RegExp('หัวใจ\$')).first);
    await settle();
    await tester.ensureVisible(find.text('จัดคอก'));
    await settle();
    await tester.tap(find.text('จัดคอก'));
    await settle();
    await tester.tap(find.text('‹ สวน'));
    await settle();
    for (final tab in ['สรุปวัน', 'รวมร่าง', 'สมุดสัตว์']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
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
