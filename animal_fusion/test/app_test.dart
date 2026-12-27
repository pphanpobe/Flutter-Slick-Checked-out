import 'dart:math';

import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/facts.dart';
import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/screens/catch_screen.dart';
import 'package:animal_fusion/species.dart';
import 'package:animal_fusion/zoo/crowd.dart';
import 'package:animal_fusion/zoo/opinions.dart';
import 'package:animal_fusion/zoo/park.dart';
import 'package:animal_fusion/zoo/pixel_ui.dart';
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
    expect(find.textContaining(factsById['cow']!.food), findsOneWidget);
    // Having read about it, the player can put up a sign.
    final before = pen.hearts;
    await tester.ensureVisible(find.text('อ่านจบแล้ว ขึ้นป้ายให้คนดู'));
    await tester.tap(find.text('อ่านจบแล้ว ขึ้นป้ายให้คนดู'));
    await settle();
    expect(find.text('มีป้ายความรู้ที่คอกแล้ว คนดูชอบ'), findsOneWidget);
    expect(pen.hearts, before + 1);
    await tester.tap(find.text('จัดคอก'));
    await settle();
    // Visitors go on paying in the meantime.
    int purse() => zoo.coins - zoo.earned;
    final coins = purse(), hearts = pen.hearts;
    Future<void> pick(Decor d) async {
      await tester.ensureVisible(find.text(d.labelIn(pen.zone)));
      await tester.tap(find.text(d.labelIn(pen.zone)));
      await settle();
    }

    Future<void> decorate() async {
      await tester.ensureVisible(find.bySemanticsLabel('แต่งคอก'));
      await tester.tap(find.bySemanticsLabel('แต่งคอก'));
      await settle();
    }

    // Nothing is paid for until the player agrees, and leaving forgets it.
    await decorate();
    await pick(Decor.tree);
    expect(pen.shownDecor, {Decor.tree});
    expect(pen.decor, isEmpty);
    await tester.tap(find.text('‹ ยกเลิก'));
    await settle();
    expect(pen.shownDecor, isEmpty);
    expect(purse(), coins);

    await decorate();
    for (final d in [Decor.tree, Decor.slide, Decor.tent, Decor.statue]) {
      await pick(d);
    }
    expect(pen.shownDecor, {Decor.tree, Decor.slide, Decor.tent}, reason: 'there is room for three');
    expect(find.textContaining('เต็มแล้ว'), findsOneWidget);
    await tester.tap(find.text('ย้อน'));
    await settle();
    expect(pen.shownDecor, {Decor.tree, Decor.slide});
    expect(purse(), coins);
    await tester.tap(find.text('ตกลง'));
    await settle();
    expect(pen.decor, {Decor.tree, Decor.slide});
    expect(pen.hearts, hearts + 1);
    expect(purse(), coins - 2 * decorPrice);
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
    await tester.tap(find.text('สวนปิดแล้ว ดูผลวันนี้'));
    await tester.pumpAndSettle();
    expect(find.text('ปิดสวนวันที่ 1'), findsOneWidget);
    expect(find.text('คนดู 1 ครั้ง'), findsOneWidget);
    await tester.ensureVisible(find.text('เปิดวันใหม่'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('เปิดวันใหม่'));
    await tester.pump();
    expect((zoo.day, zoo.visits), (2, 0));
    expect(find.text('วันที่ 2'), findsWidgets);
    expect(find.text('07:30'), findsOneWidget);
    expect(find.text('ประตูเปิด 8 โมงเช้า'), findsOneWidget);
    zoo.pass(60);
    await tester.pump();
    expect(find.text('ประตูเปิด 8 โมงเช้า'), findsNothing);
  });

  testWidgets('a visitor tells what they think and leads to the pen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await GameState.load();
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await tester.tap(find.bySemanticsLabel('โซน${Zone.jungle.label}'));
    ZonePainter page() => [
          for (final p in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
            if (p.painter case final ZonePainter z when z.zone == Zone.jungle) z,
        ].single;
    // The tiger has only a tree, so sooner or later somebody complains.
    var found = false;
    for (var i = 0; i < 3000 && !found; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (i < 10) continue;
      final crowd = page().park.crowds[Zone.jungle]!;
      for (final v in crowd.visitors.cast<Onlooker>()) {
        if (v.moodTime <= 1 || v.verdict!.said.every((o) => o.good) || crowd.visitorAt(v.x, v.y - 12) != v) continue;
        final fit = page().fit;
        final corner = tester.getTopLeft(find.byWidgetPredicate((w) => w is CustomPaint && w.painter == page()));
        await tester.tapAt(corner + Offset((fit.left + v.x) * fit.scale, (fit.top + v.y - 12) * fit.scale));
        await tester.pump(const Duration(milliseconds: 400));
        for (final o in v.verdict!.said) {
          expect(find.textContaining(o.text), findsWidgets);
        }
        found = true;
        break;
      }
    }
    expect(found, isTrue);
    await tester.tap(find.text('ไปแก้คอก'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('‹ สวน'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('three misses let the animal flee, a hit catches it', (tester) async {
    final state = await GameState.load();
    await tester.pumpWidget(MaterialApp(home: CatchScreen(animal: speciesById['penguin']!, state: state, random: _Fixed(.999))));
    // The target sits at the far right, so throwing at once always misses.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('จับ!'));
      await tester.pump();
    }
    expect(find.textContaining('หนีไปแล้ว'), findsOneWidget);
    expect(state.caughtIn(Region.snow), 0);
    await tester.tap(find.text('ลองใหม่'));
    await tester.pump();
    expect(find.text('จับ!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home: CatchScreen(animal: speciesById['penguin']!, state: state, random: _Fixed(0))));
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
    final zoo = state.zoo, pen = zoo.filled.first;
    zoo.visit(Mood.dislike, pen: pen, said: const [
      Opinion(Topic.afraid, false),
      Opinion(Topic.fierce, false),
      Opinion(Topic.scared, false),
      Opinion(Topic.nightLife, true),
    ]);
    for (final tab in ['สรุปวัน', 'รวมร่าง', 'สมุดสัตว์']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('ออกจับ'));
    await fly(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^เอเชียตะวันออกเฉียงใต้ จับ')));
    await fly(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^ไทย จับ')));
    await fly(tester);
    await tester.tap(find.bySemanticsLabel('ช้าง'));
    await settle();
    await tester.ensureVisible(find.text('ไปจับ'));
    await settle();
    await tester.tap(find.text('ไปจับ'));
    await settle();
    expect(find.text('จับ!'), findsOneWidget);
  });

  testWidgets('the picker shows the animals of one zone at a time', (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await GameState.load();
    ['cow', 'zebra', 'shark'].map((id) => speciesById[id]!).forEach(state.addCaught);
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> choose(String zone) async {
      await tester.tap(find.bySemanticsLabel(RegExp('^เลือกโซน')));
      await settle();
      await tester.tap(find.widgetWithText(MenuItemButton, zone));
      await settle();
    }

    await tester.pumpWidget(AnimalFusionApp(state: state));
    await settle();
    await tester.tap(find.bySemanticsLabel('คอกว่าง วางสัตว์').first);
    await settle();
    // Starts with those that like the savanna, where the pen is.
    expect(find.bySemanticsLabel('เลือกโซน ตอนนี้ทุ่งหญ้า'), findsOneWidget);
    expect(find.text('ม้าลาย'), findsWidgets);
    expect(find.text('วัว'), findsNothing);

    // The painted picture shows after a second and until the finger lifts.
    final finger = await tester.startGesture(tester.getCenter(find.text('ม้าลาย').first));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(AnimalPicture), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(AnimalPicture), findsOneWidget);
    await finger.moveBy(const Offset(60, 200));
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(AnimalPicture), findsOneWidget);
    await finger.up();
    await tester.pump();
    expect(find.byType(AnimalPicture), findsNothing);

    await choose('ฟาร์ม');
    expect(find.text('วัว'), findsWidgets);
    expect(find.text('ม้าลาย'), findsNothing);
    // A fish cannot live here, so there is nothing to put in the pen.
    await choose('ทะเลสาบ');
    expect(find.text('ต้องอยู่ในน้ำ'), findsOneWidget);
    expect(find.text('วางลง'), findsNothing);
    expect(find.text('ไม่มีตัวที่วางได้ ลองเลือกโซนอื่นด้านบน'), findsOneWidget);
    await choose('ทุกโซน');
    expect(find.text('ม้าลาย'), findsWidgets);
    expect(find.text('วัว'), findsWidgets);
    await tester.tap(find.text('ลูกผสม'));
    await settle();
    expect(find.text('ยังไม่มีลูกผสม ลองไปหน้ารวมร่าง'), findsOneWidget);
  });

  testWidgets('the globe leads to an animal and counts it once caught', (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await GameState.load();
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await tester.tap(find.text('ออกจับ'));
    await fly(tester);
    expect(find.text('จับแล้ว 4/120'), findsOneWidget);
    expect(find.bySemanticsLabel('ช้าง'), findsNothing);

    await tester.tap(find.bySemanticsLabel('เอเชียตะวันออกเฉียงใต้ จับแล้ว 1 จาก 16'));
    await fly(tester);
    await tester.tap(find.bySemanticsLabel('ไทย จับแล้ว 0 จาก 4'));
    await fly(tester);
    expect(find.text('ไทย 0/4'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('ช้าง'));
    await fly(tester);
    expect(find.text('อยู่ที่ไทย'), findsOneWidget);
    await tester.tap(find.text('ไปจับ'));
    await fly(tester);
    state.addCaught(speciesById['elephant']!);
    await tester.tap(find.text('‹ กลับ'));
    await fly(tester);
    expect(find.text('ไทย 1/4'), findsOneWidget);
    // It can be looked at again, but not caught twice.
    await tester.tap(find.bySemanticsLabel('ช้าง จับแล้ว'));
    await fly(tester);
    expect(find.text('ไปจับ'), findsNothing);
    await tester.tap(find.text('ปิด'));
    await fly(tester);

    await tester.tap(find.text('‹ เอเชียตะวันออกเฉียงใต้'));
    await fly(tester);
    await tester.tap(find.text('‹ ทั้งโลก'));
    await fly(tester);
    expect(find.text('‹ ทั้งโลก'), findsNothing);
    // Spinning the globe brings other parts of the world to the front.
    expect(find.bySemanticsLabel(RegExp('^อเมริกาใต้')), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.drag(find.bySemanticsLabel(RegExp('^ลูกโลก')), const Offset(300, 0), warnIfMissed: false);
      await fly(tester);
    }
    expect(find.bySemanticsLabel(RegExp('^อเมริกาใต้')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Lets the globe finish turning. Its pictures only arrive in real time.
Future<void> fly(WidgetTester tester) async {
  for (var i = 0; i < 26; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    // The last few get more time, so that the final picture is there.
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: i < 20 ? 4 : 40)));
  }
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
