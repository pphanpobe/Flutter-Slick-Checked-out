import 'dart:math';

import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/screens/plot_view.dart';
import 'package:animal_fusion/species.dart';
import 'package:animal_fusion/zoo/buildings.dart';
import 'package:animal_fusion/zoo/crowd.dart';
import 'package:animal_fusion/zoo/opinions.dart';
import 'package:animal_fusion/zoo/park.dart';
import 'package:animal_fusion/zoo/pixel_ui.dart';
import 'package:animal_fusion/zoo/shoppers.dart';
import 'package:animal_fusion/zoo/shops.dart';
import 'package:animal_fusion/zoo/staff.dart';
import 'package:animal_fusion/zoo/walker.dart';
import 'package:animal_fusion/zoo/zoo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Lets a park run until [until] says so, or for a whole day.
  void run(Park park, {bool Function()? until}) {
    for (var i = 0; i < 2400 && !(until?.call() ?? false); i++) {
      park.step(.1);
    }
  }

  test('shops are paid for, changed, moved and pulled down', () async {
    final zoo = (await GameState.load()).zoo..coins = 1000, a = zoo.lots.first, b = zoo.lots[1];
    expect(zoo.build(a, ShopKind.food), isFalse, reason: 'too expensive');
    expect(zoo.build(a, ShopKind.juice), isTrue);
    expect(zoo.coins, 1000 - ShopKind.juice.price);
    expect(a.isOpen, isFalse, reason: 'nobody serves there');
    expect(zoo.decorate(a, {Decor.flowers, Decor.fountain}), isTrue);
    zoo.paint(a, 4);

    zoo.swap(a, b);
    expect((zoo.lots.first, zoo.lots[1], a.index, b.index), (b, a, 1, 0));
    final again = (await GameState.load()).zoo.lots[1];
    expect((again.shop, again.colour), (ShopKind.juice, 4));
    expect(again.decor, {Decor.flowers, Decor.fountain});

    final coins = zoo.coins;
    zoo.demolish(a);
    expect((a.shop, zoo.coins), (null, coins + ShopKind.juice.price ~/ 2));
    // Nobody has to look after a toilet, but it does not stay clean.
    zoo.build(a, ShopKind.toilet);
    for (var i = 0; i < usesUntilDirty; i++) {
      expect(a.isOpen, isTrue);
      zoo.sell(a);
    }
    expect((a.isOpen, a.isDirty), (false, true));
    zoo.scrub(a);
    expect(a.isOpen, isTrue);
    expect(zoo.sales, usesUntilDirty * ShopKind.toilet.sale);
  });

  test('every job has its own wage, and every shop but the toilet its job', () {
    expect({for (final j in Job.values) j.wage}.length, Job.values.length);
    for (final kind in ShopKind.values) {
      expect(kind.job?.shop, kind == ShopKind.toilet ? null : kind);
      for (var colour = 0; colour < shopColours; colour++) {
        expect(paintShop(kind, colour).width, 56);
      }
    }
    expect(shopPaints.length, shopColours);
    for (final job in Job.values) {
      expect(uniforms, contains(job));
      expect(paintTool(job).width, greaterThan(5));
    }
  });

  test('staff are paid every day, and stay away when they are not', () async {
    final zoo = (await GameState.load()).zoo..coins = 100;
    expect(zoo.hiringObstacle(Job.juice), contains('ต้องสร้าง'));
    expect(zoo.hire(Job.juice), isNull);
    final cleaner = zoo.hire(Job.cleaner)!, other = zoo.hire(Job.cleaner)!;
    expect((zoo.coins, zoo.wages, zoo.wageBill), (20, 80, 80));
    expect(cleaner.name, isNot(other.name));
    expect(zoo.hire(Job.cleaner), isNull, reason: 'out of money');

    zoo.coins = 50;
    zoo.nextDay();
    expect((zoo.coins, zoo.wages, cleaner.paid, other.paid), (10, 40, true, false));
    final park = Park(zoo, random: Random(1))..step(.1);
    expect(park.team.whereIs(cleaner), isNotNull);
    expect(park.team.whereIs(other), isNull);
    expect(park.team.doing(other), contains('ค่าจ้าง'));
    expect(zoo.payWage(other), isFalse);
    zoo.coins = 45;
    expect(zoo.payWage(other), isTrue);
    expect((zoo.coins, zoo.payWage(other)), (5, false));
    park.step(.1);
    expect(park.team.whereIs(other), isNotNull);

    final [same, _] = (await GameState.load()).zoo.staff;
    expect((same.name, same.job, same.paid), (cleaner.name, Job.cleaner, true));
    expect(same.look.code, cleaner.look.code);
    zoo.dismiss(cleaner);
    park.step(.1);
    expect(park.team.whereIs(cleaner), isNull);
    expect((await GameState.load()).zoo.staff.length, 1);
    park.dispose();
  });

  test('there is a limit to how many can be hired', () async {
    final zoo = (await GameState.load()).zoo..coins = 100000;
    for (var i = 0; i < maxCleaners; i++) {
      expect(zoo.hire(Job.cleaner), isNotNull);
    }
    expect(zoo.hiringObstacle(Job.cleaner), contains('ครบแล้ว'));
    zoo.build(zoo.lots.first, ShopKind.food);
    expect(zoo.hire(Job.chef), isNotNull);
    expect(zoo.hiringObstacle(Job.chef), contains('ครบแล้ว'));
    zoo.build(zoo.lots.last, ShopKind.food);
    expect(zoo.hire(Job.chef), isNotNull);
  });

  test('visitors drop litter, others mind it, and cleaners take it away', () async {
    Future<(Zoo, Park)> open(int cleaners) async {
      SharedPreferences.setMockInitialValues({});
      final zoo = (await GameState.load()).zoo..coins = 1000;
      for (final (i, id) in const ['tiger', 'gorilla', 'toucan', 'sloth'].indexed) {
        zoo.place(zoo.pensIn(Zone.jungle)[i]..locked = false, Creature.pure(speciesById[id]!));
      }
      for (var i = 0; i < cleaners; i++) {
        zoo.hire(Job.cleaner, Random(i));
      }
      final park = Park(zoo, random: Random(4));
      run(park);
      return (zoo, park);
    }

    int complaints(Zoo zoo) =>
        zoo.worstComplaints.where((c) => c.topic == Topic.litter).fold(0, (sum, c) => sum + c.count);
    final (dirty, _) = await open(0);
    final left = dirty.litter[Zone.jungle]!;
    expect(dirty.isDirty(Zone.jungle), isTrue);
    final grumbles = complaints(dirty), earned = dirty.earned;
    expect(grumbles, greaterThan(5));
    for (final m in left) {
      final onRow = m.y >= 0 && m.y < pageHeight && m.y % 75 >= penHeight - 1;
      expect(onRow || (m.x >= 86 && m.x <= 106), isTrue, reason: 'litter at ${m.x}, ${m.y}');
    }
    // It is still there after a restart and in the morning.
    dirty.nextDay();
    expect((await GameState.load()).zoo.litter[Zone.jungle]!.length, left.length);
    final coins = dirty.coins, piece = left.first;
    expect(dirty.litterNear(Zone.jungle, piece.x, piece.y - 2).$1, isNotNull);
    expect(dirty.pickUp(Zone.jungle, piece), isTrue);
    expect(dirty.pickUp(Zone.jungle, piece), isFalse, reason: 'gone already');
    expect(dirty.coins, coins + 1);

    final (clean, _) = await open(2);
    expect(clean.staff.every((p) => p.done > 5), isTrue);
    expect(clean.litter.values.expand((l) => l).length, lessThan(5));
    expect(complaints(clean), lessThan(grumbles ~/ 2));
    expect(clean.earned, greaterThan(earned));
  });

  test('a shop sells while somebody is there, and its seller walks round the zones', () async {
    final zoo = (await GameState.load()).zoo..coins = 100000, lot = zoo.lots[2], toilet = zoo.lots[5];
    zoo.build(lot, ShopKind.icecream);
    zoo.build(toilet, ShopKind.toilet);
    final park = Park(zoo, random: Random(2)), square = park.crowds[Zone.plaza]!;
    run(park, until: () => zoo.closingTime);
    expect((lot.customers, zoo.sales), (0, toilet.takings), reason: 'nobody sells ice cream');
    expect(zoo.wishes, isNotEmpty);
    expect(zoo.wishes, isNot(contains(ShopKind.icecream)));

    zoo.nextDay();
    final seller = zoo.hire(Job.icecream)!, cleaner = zoo.hire(Job.cleaner)!;
    final seen = {seller: <Zone>{}, cleaner: <Zone>{}};
    final before = zoo.coins;
    var hawked = 0;
    for (var day = 0; day < 4; day++) {
      if (day > 0) zoo.nextDay();
      run(park, until: () {
        for (final z in Zone.values) {
          for (final w in park.team.workersIn(z)) {
            seen[w.person]!.add(z);
            final onRow = w.y >= 0 && w.y < pageHeight && w.y % 75 >= penHeight - 2;
            expect(onRow || (w.x >= 86 && w.x <= 106), isTrue, reason: '${w.person.name} at ${w.x}, ${w.y}');
          }
        }
        for (final v in square.visitors.cast<Shopper>()) {
          expect(v.lot == null || v.lot!.shop != null, isTrue);
        }
        return zoo.isNight;
      });
      expect(lot.customers, greaterThan(3));
      hawked += seller.done - lot.customers;
      expect(seller.takings, greaterThan(seller.job.wage));
      expect(zoo.sales, seller.takings + toilet.takings);
      for (var i = 0; i < 600; i++) {
        park.step(.1);
      }
      expect(toilet.isDirty, isFalse, reason: 'the cleaner sees to it');
      expect([seller, cleaner].map(park.team.whereIs), [null, null], reason: 'everybody goes home at night');
    }
    expect(zoo.coins, greaterThan(before));
    expect(hawked, greaterThan(1), reason: 'some are sold on the way round');
    expect(seen[seller]!.length, greaterThan(4));
    expect(seen[cleaner], Zone.values.toSet());
    zoo.nextDay();
    park.step(.1);
    expect([seller, cleaner].map(park.team.whereIs), everyElement(isNotNull));
  });

  test('a save from before there were shops still opens', () async {
    SharedPreferences.setMockInitialValues({
      'zoo': '{"coins":77,"day":3,"clock":20,"moods":[1,2,0],"praise":{},"complaints":{},"read":["lion"],"debut":{},'
          '"pens":[{"at":"savanna/0","animal":"lion","since":2,"decor":["tree"]}]}'
    });
    final zoo = (await GameState.load()).zoo;
    expect((zoo.coins, zoo.day, zoo.filled.length, zoo.staff.length, zoo.sales), (77, 3, 1, 0, 0));
    expect(zoo.lots.every((l) => l.shop == null), isTrue);
  });

  for (final (name, size, scale) in const [('phone', Size(393, 851), 1.0), ('small phone', Size(320, 568), 1.5)]) {
    testWidgets('a shop is built and staffed on a $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final state = await GameState.load(), zoo = state.zoo..coins = 5000;
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> tap(Finder what) async {
        await tester.ensureVisible(what);
        await settle();
        await tester.tap(what);
        await settle();
      }

      /// Waits for a message at the bottom to go.
      Future<void> read() async {
        for (var i = 0; i < 6; i++) {
          await settle();
        }
        expect(find.byType(SnackBar), findsNothing);
      }

      Future<void> reach(Finder what) =>
          tester.scrollUntilVisible(what, 60, scrollable: find.byType(Scrollable).last, maxScrolls: 80);

      await tester.pumpWidget(AnimalFusionApp(state: state));
      await tap(find.bySemanticsLabel('โซน${Zone.plaza.label}'));
      await tap(find.bySemanticsLabel('ช่องว่าง สร้างร้าน').first);
      final lot = zoo.lots.first;
      await tap(find.text('ร้านไอศกรีม'));
      expect((lot.shop, lot.shownShop), (null, ShopKind.icecream), reason: 'only trying it out');
      await tap(find.text('สร้าง'));
      expect(lot.shop, ShopKind.icecream);
      await reach(find.bySemanticsLabel(RegExp('^จ้างคนขายไอศกรีม')));
      await tap(find.bySemanticsLabel(RegExp('^จ้างคนขายไอศกรีม')));
      expect(zoo.staff.single.job, Job.icecream);
      await read();
      expect(find.text(zoo.staff.single.name, findRichText: true), findsNothing);
      expect(find.textContaining(zoo.staff.single.name, findRichText: true), findsWidgets);

      await reach(find.bySemanticsLabel('แต่งร้าน'));
      await tap(find.descendant(of: find.byType(DecorSlots), matching: find.byType(PixelBox)).first);
      await tap(find.text(Decor.flowers.labelIn(Zone.plaza)));
      await tap(find.text('ตกลง'));
      expect(lot.decor, {Decor.flowers});
      await reach(find.bySemanticsLabel('ย้ายไปช่องที่ 3 ว่าง'));
      await tap(find.bySemanticsLabel('ย้ายไปช่องที่ 3 ว่าง'));
      expect(zoo.lots[2], lot);
      await tap(find.text('‹ สวน'));
      expect(find.bySemanticsLabel('ร้านไอศกรีม'), findsOneWidget);

      await tap(find.text('พนักงาน').last);
      await reach(find.bySemanticsLabel(RegExp('^จ้างพนักงานทำความสะอาด')));
      await tap(find.bySemanticsLabel(RegExp('^จ้างพนักงานทำความสะอาด')));
      expect(zoo.staff.length, 2);
      await read();
      final cleaner = zoo.staff.last;
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
      await settle();
      final row = find.textContaining(cleaner.name, findRichText: true);
      await reach(row);
      await tap(row.first);
      await tap(find.text('เลิกจ้าง'));
      await tap(find.text('เลิกจ้าง').last);
      expect(zoo.staff.length, 1);

      zoo.pass(Zoo.dayLength);
      await tap(find.text('สรุปวัน').last);
      await tester.scrollUntilVisible(find.text('รายรับรายจ่าย'), 60, scrollable: find.byType(Scrollable).last);
      expect(find.textContaining('จะจ่ายค่าจ้าง 55 เหรียญ', skipOffstage: false), findsOneWidget);
      await reach(find.text('เปิดวันใหม่'));
      await tap(find.text('เปิดวันใหม่'));
      expect((zoo.day, zoo.wages), (2, 55));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('litter goes when it is tapped, and staff say what they do', (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await GameState.load(), zoo = state.zoo;
    final piece = Litter(Trash.peel, 40, pathY(3) - 4);
    zoo.drop(Zone.savanna, piece);
    await tester.pumpWidget(AnimalFusionApp(state: state));
    ZonePainter page() => [
          for (final p in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
            if (p.painter case final ZonePainter z when z.zone == Zone.savanna) z,
        ].single;
    Future<void> tapAt(double x, double y) async {
      final fit = page().fit;
      final corner = tester.getTopLeft(find.byWidgetPredicate((w) => w is CustomPaint && w.painter == page()));
      await tester.tapAt(corner + Offset((fit.left + x) * fit.scale, (fit.top + y) * fit.scale));
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.pump();
    await tapAt(piece.x + 2, piece.y - 3);
    expect(zoo.litter[Zone.savanna], isEmpty);
    expect(zoo.coins, 201);

    for (var i = 0; i < 5; i++) {
      zoo.drop(Zone.savanna, Litter(Trash.peel, 30.0 + 8 * i, pathY(2) - 4));
    }
    final cleaner = zoo.hire(Job.cleaner)!, team = page().park.team;
    for (var i = 0; i < 3000 && !team.workersIn(Zone.savanna).any((w) => w.x > 10 && w.x < 180 && w.y < 290); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final worker = team.workersIn(Zone.savanna).single;
    await tapAt(worker.x, worker.y - 9);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(cleaner.name), findsOneWidget);
    expect(find.text('ค่าจ้างวันละ 40 เหรียญ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('people on the square want what is there, and ask for what is not', () async {
    final zoo = (await GameState.load()).zoo..coins = 100000;
    zoo.build(zoo.lots.first, ShopKind.toilet);
    final crowd = Crowd(zoo, Zone.plaza, Random(5));
    expect(crowd, isA<Shoppers>());
    final met = <Shopper>{};
    while (!zoo.closingTime) {
      zoo.pass(.1);
      crowd.step(.1);
      if (zoo.lots.first.isDirty) zoo.scrub(zoo.lots.first);
      met.addAll(crowd.visitors.cast());
      expect(crowd.visitors.length, lessThanOrEqualTo(crowd.room));
    }
    expect(met.expand((v) => v.bought).toSet(), {ShopKind.toilet});
    expect(met.expand((v) => v.missed), isNotEmpty);
    expect(met.expand((v) => v.missed), isNot(contains(ShopKind.toilet)));
    expect(zoo.wishes.values.reduce((a, b) => a + b), met.expand((v) => v.missed).length);
    expect(zoo.sales, met.expand((v) => v.bought).length * ShopKind.toilet.sale);
  });
}
