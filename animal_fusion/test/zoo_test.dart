import 'dart:math';

import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/species.dart';
import 'package:animal_fusion/zoo/crowd.dart';
import 'package:animal_fusion/zoo/looks.dart';
import 'package:animal_fusion/zoo/zoo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Creature pure(String id) => Creature.pure(speciesById[id]!);

  test('every animal has a sprite and at least one zone it fits', () {
    for (final s in allSpecies) {
      expect(looks, contains(s.id));
      final c = Creature.pure(s);
      expect(c.homes, isNotEmpty, reason: s.id);
      expect(c.homes.every(c.fits), isTrue, reason: s.id);
    }
    for (final z in Zone.values) {
      final count = allSpecies.where((s) => Creature.pure(s).homes.contains(z)).length;
      expect(count, greaterThanOrEqualTo(8), reason: z.label);
    }
  });

  test('a new zoo opens with the four starters', () async {
    final zoo = (await GameState.load()).zoo;
    expect({for (final p in zoo.filled) p.animal!.id}, GameState.starters.toSet());
    for (final p in zoo.filled) {
      expect(p.animal!.homes, contains(p.zone));
      expect(p.locked, isFalse);
    }
  });

  test('hearts reward zone, decoration and rare animals', () async {
    final state = await GameState.load(), zoo = state.zoo;
    final farm = zoo.pensIn(Zone.farm).last..locked = false;
    zoo.place(farm, pure('lion'));
    final before = farm.hearts;
    farm.decor.addAll([Decor.tree, Decor.toy]);
    expect(farm.hearts, before + 1);
    final sav = zoo.pensIn(Zone.savanna).last
      ..locked = false
      ..decor.addAll([Decor.tree, Decor.toy]);
    zoo.place(sav, pure('lion'));
    expect(farm.animal, isNull, reason: 'an animal is in one pen at a time');
    expect(sav.hearts, before + 3);
    // A hybrid is at home in the zones of both parents and always special.
    final hybrid = state.book.fuse(speciesById['lion']!, speciesById['cow']!)!;
    expect(hybrid.homes, containsAll([Zone.savanna, Zone.farm]));
    expect(sav.heartsFor(hybrid), 5);
    expect(farm.heartsFor(hybrid), 5);
  });

  test('swimmers stay at the lake', () async {
    final zoo = (await GameState.load()).zoo, shark = pure('shark');
    expect(shark.fits(Zone.savanna), isFalse);
    final pen = zoo.freePen(Zone.lake)!;
    zoo.place(pen, shark);
    expect(zoo.move(pen, Zone.snow), isNull);
    expect(pen.animal, shark);
  });

  test('money, pens and animals survive a restart', () async {
    final zoo = (await GameState.load()).zoo;
    final pen = zoo.pensIn(Zone.lake)[2];
    expect(zoo.unlock(pen), isTrue);
    expect(zoo.coins, 200 - pen.price);
    expect(zoo.unlock(zoo.pensIn(Zone.lake)[3]), isFalse, reason: 'too expensive');
    zoo.place(pen, pure('otter'));
    expect(zoo.decorate(pen, Decor.pond), isTrue);
    expect(zoo.decorate(pen, Decor.tree), isFalse, reason: 'out of money');
    zoo.visit(Mood.love);
    zoo.pass(12);
    zoo.save();

    final again = (await GameState.load()).zoo, same = again.pensIn(Zone.lake)[2];
    expect(again.coins, zoo.coins);
    expect(again.clock, 12);
    expect(again.moods, zoo.moods);
    expect(same.locked, isFalse);
    expect(same.animal, pure('otter'));
    expect(same.decor, {Decor.pond});
    expect(again.filled.length, zoo.filled.length);
  });

  test('a damaged save opens a new zoo', () async {
    SharedPreferences.setMockInitialValues({'zoo': '{"coins":5,"day":2'});
    expect((await GameState.load()).zoo.filled.length, 4);
    SharedPreferences.setMockInitialValues({
      'zoo': '{"coins":5,"day":2,"clock":0,"moods":[0,0,0],"pens":[{"at":"lake/0","animal":"dodo","decor":["tree"]}]}'
    });
    final zoo = (await GameState.load()).zoo;
    expect((zoo.coins, zoo.day, zoo.filled.length), (5, 2, 0));
  });

  test('visitors stay on the paths, pay, and go home at closing time', () async {
    final zoo = (await GameState.load()).zoo;
    for (final p in zoo.pensIn(Zone.savanna)) {
      p.locked = false;
    }
    for (final id in ['lion', 'zebra', 'giraffe', 'rhino']) {
      zoo.place(zoo.freePen(Zone.savanna)!, pure(id));
    }
    final crowd = Crowd(zoo, Zone.savanna, Random(1));
    final before = zoo.coins;
    while (!zoo.closingTime) {
      zoo.pass(.05);
      crowd.step(.05);
      for (final v in crowd.visitors) {
        final onRow = v.y >= 0 && v.y < pageHeight && v.y % 75 >= penHeight;
        expect(onRow || (v.x >= 86 && v.x <= 106), isTrue, reason: 'visitor at ${v.x}, ${v.y}');
      }
      for (final p in zoo.pensIn(Zone.savanna).where((p) => p.animal != null)) {
        final slots = [for (final v in crowd.visitors) if (v.pen == p) v.slot];
        expect(slots.toSet().length, slots.length, reason: 'two visitors in one spot');
      }
    }
    expect(zoo.visits, greaterThan(20));
    expect(zoo.coins - before, zoo.earned);
    for (var i = 0; i < 2000; i++) {
      crowd.step(.05);
    }
    expect(crowd.visitors, isEmpty);
    zoo.nextDay();
    expect((zoo.day, zoo.visits, zoo.closingTime), (2, 0, false));
  });
}
