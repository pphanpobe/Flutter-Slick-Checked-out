import 'dart:math';
import 'dart:ui';

import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/species.dart';
import 'package:animal_fusion/zoo/crowd.dart';
import 'package:animal_fusion/zoo/daylight.dart';
import 'package:animal_fusion/zoo/looks.dart';
import 'package:animal_fusion/zoo/opinions.dart';
import 'package:animal_fusion/zoo/scenery.dart';
import 'package:animal_fusion/zoo/traits.dart';
import 'package:animal_fusion/zoo/walker.dart';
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
    for (final z in Zone.habitats) {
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

  /// What anybody could say about [c] in [pen]; the dislikes in capitals.
  Set<Object> said(Pen pen, [Creature? c]) =>
      {for (final o in pen.opinionsOn(c ?? pen.animal!)) o.good ? o.topic : (o.topic, 'BAD')};
  Object bad(Topic t) => (t, 'BAD');

  test('hearts follow the zone, the decoration and the neighbours', () async {
    final state = await GameState.load(), zoo = state.zoo;
    final farm = zoo.pensIn(Zone.farm)[6]..locked = false, sav = zoo.pensIn(Zone.savanna)[6]..locked = false;
    zoo.place(farm, pure('zebra'));
    expect(said(farm), {bad(Topic.zone), bad(Topic.bare)});
    expect(farm.hearts, 1);
    farm.decor.addAll([Decor.statue, Decor.toy]);
    expect(said(farm), {bad(Topic.zone)});
    farm.decor.add(Decor.flowers);
    expect(said(farm), {bad(Topic.zone), Topic.gear});

    zoo.place(sav, pure('zebra'));
    expect(farm.animal, isNull, reason: 'an animal is in one pen at a time');
    sav.decor.addAll([Decor.flowers, Decor.log]);
    expect(said(sav), {Topic.zone, Topic.gear});
    expect(sav.hearts, 3);
    final next = zoo.pensIn(Zone.savanna)[7]..locked = false;
    expect((sav.neighbour, next.neighbour), (next, sav));
    zoo.place(next, pure('giraffe'));
    expect(said(sav), contains(Topic.kin));
    expect(sav.hearts, 4);
    next.decor.addAll([Decor.flowers, Decor.log, Decor.tree]);
    expect(said(sav), contains(bad(Topic.copycat)));
    zoo.place(next, pure('lion'));
    expect(said(sav), contains(bad(Topic.scared)));
    expect(said(next), isNot(contains(bad(Topic.scared))), reason: 'the lion does not mind');

    // A hybrid is at home in the zones of both parents.
    final hybrid = state.book.fuse(speciesById['lion']!, speciesById['cow']!)!;
    expect(hybrid.homes, containsAll([Zone.savanna, Zone.farm]));
    expect(said(farm, hybrid), containsAll([Topic.zone, Topic.novel]));
  });

  test('what never changes gets boring, and a hybrid is news for a while', () async {
    final state = await GameState.load(), zoo = state.zoo..coins = 1000;
    final pen = zoo.freePen(Zone.savanna)!, hybrid = state.book.fuse(speciesById['zebra']!, speciesById['giraffe']!)!;
    zoo.place(pen, hybrid);
    expect(said(pen), contains(Topic.novel));
    for (var i = 1; i < staleAfter; i++) {
      zoo.nextDay();
    }
    expect(said(pen), isNot(contains(Topic.novel)));
    expect(said(pen), isNot(contains(bad(Topic.seenOften))));
    zoo.nextDay();
    expect(said(pen), contains(bad(Topic.seenOften)));
    // Out and in again fools nobody, a restart changes nothing, new things do.
    zoo.remove(pen);
    zoo.place(pen, hybrid);
    expect(said(pen), contains(bad(Topic.seenOften)));
    expect(said((await GameState.load()).zoo.penOf(hybrid)!), contains(bad(Topic.seenOften)));
    expect(zoo.decorate(pen, {Decor.flowers}), isTrue);
    expect(said(pen), isNot(contains(bad(Topic.seenOften))));
    expect(said(pen), isNot(contains(Topic.novel)));
  });

  test('night animals sleep by day unless they have somewhere dark', () async {
    final zoo = (await GameState.load()).zoo, pen = zoo.pensIn(Zone.forest)[4]..locked = false;
    zoo.place(pen, pure('owl'));
    expect([for (final h in [9.0, 15.9, 16.0, 20.0]) pen.sleepsAt(h)], [true, true, false, false]);
    const taste = Taste();
    Set<Topic> at(double hour) => {for (final o in taste.thoughtsOn(pen, hour)) o.topic};
    expect(at(10), contains(Topic.asleep));
    expect(at(17), contains(Topic.nightLife));
    expect(at(17), isNot(contains(Topic.asleep)));
    pen.decor.add(Decor.house);
    expect(at(10), isNot(contains(Topic.asleep)));
    expect(pen.sleepsAt(10), isFalse);
    zoo.place(pen, pure('deer'));
    expect([for (final h in [9.0, 18.9, 19.0]) pen.sleepsAt(h)], [false, false, true]);
  });

  test('visitors differ in what they like, fear and come for', () async {
    final zoo = (await GameState.load()).zoo;
    Pen show(Zone zone, String id, [Set<Decor> decor = const {}]) {
      final pen = zoo.pensIn(zone)[4]..locked = false;
      zoo.place(pen, pure(id));
      pen.decor
        ..clear()
        ..addAll(decor);
      return pen;
    }

    Set<Object> of(Taste taste, Pen pen, {double hour = 9, bool crowded = false}) =>
        {for (final o in taste.thoughtsOn(pen, hour, crowded: crowded)) o.good ? o.topic : (o.topic, 'BAD')};
    const child = Taste(child: true), adult = Taste(), hero = Taste(brave: true);

    var pen = show(Zone.savanna, 'lion');
    expect(of(child, pen), contains(bad(Topic.fierce)));
    expect(of(hero, pen), contains(Topic.fierce));
    expect(of(adult, pen).intersection({Topic.fierce, bad(Topic.fierce)}), isEmpty);
    expect(of(const Taste(nation: Nation.england), pen), contains(Topic.homeland));
    expect(of(const Taste(favourite: Family.cat), pen), contains(Topic.favourite));
    pen = show(Zone.savanna, 'lion', {Decor.toy});
    expect(of(child, pen), isNot(contains(bad(Topic.fierce))), reason: 'a ball makes it look friendly');

    pen = show(Zone.forest, 'squirrel');
    expect(of(child, pen), contains(Topic.cute));
    expect(of(adult, pen), isNot(contains(Topic.cute)));
    expect(of(child, pen, crowded: true), contains(bad(Topic.crowded)));
    expect(of(adult, pen, crowded: true), isNot(contains(bad(Topic.crowded))));

    pen = show(Zone.jungle, 'cobra');
    const timid = Taste(fear: Fear.snakes);
    expect(of(timid, pen), contains(bad(Topic.afraid)));
    expect(Verdict(pen, timid, 9, Random(1)).mood, isNot(Mood.love));
    zoo.read(speciesById['cobra']!);
    expect(of(timid, pen), isNot(contains(bad(Topic.afraid))), reason: 'the sign explains it');
    expect(of(timid, pen), contains(Topic.learned));

    pen = show(Zone.forest, 'wolf');
    expect(of(adult, pen, hour: 12), contains(bad(Topic.hot)));
    expect(of(adult, pen, hour: 16), isNot(contains(bad(Topic.hot))));
    expect(of(adult, show(Zone.forest, 'wolf', {Decor.tree}), hour: 12), isNot(contains(bad(Topic.hot))));

    pen = show(Zone.jungle, 'chimp', {Decor.swing});
    expect(of(adult, pen), contains(Topic.clever));
    expect(pen.performs, isTrue);
    expect(of(adult, show(Zone.jungle, 'tiger')), contains(Topic.rare));
  });

  test('every topic has words, and every dislike a way out', () {
    for (final t in Topic.values) {
      expect(t.like ?? t.dislike, isNotNull);
      expect(t.fix != null, t.dislike != null, reason: t.name);
    }
    expect(Topic.values.length, 21);
  });

  test('every animal can earn five hearts and has a decoration it likes', () async {
    final zoo = (await GameState.load()).zoo;
    for (final s in allSpecies) {
      final c = Creature.pure(s), pen = zoo.pensIn(c.homes.first)[4], liked = Decor.values.where(c.likes).toList();
      expect(liked.length, greaterThan(1), reason: s.id);
      expect(Family.of(s), isNotNull);
      final toys = liked.where(playthings.contains), den = liked.where(dens.contains);
      zoo.read(s);
      pen
        ..decor.clear()
        ..decor.addAll({liked.first, ...toys.take(1), ...den.take(1), Decor.tent}.take(maxDecor));
      final kin = allSpecies.where((o) => o != s && Family.of(o) == Family.of(s) && Creature.pure(o).fits(pen.zone));
      pen.neighbour!.animal = Creature.pure(kin.first);
      expect(pen.heartsFor(c), 5, reason: '${s.id}: ${said(pen, c)}');
    }
    for (final d in Decor.values) {
      expect(allSpecies.where((s) => Creature.pure(s).likes(d)), isNotEmpty, reason: d.name);
    }
    for (final n in Nation.values) {
      expect(allSpecies.where((s) => n.of(Creature.pure(s))), isNotEmpty, reason: n.label);
      expect(paintFlag(n).width, 12);
    }
    for (final f in Fear.values) {
      expect(allSpecies.where((s) => f.of(Creature.pure(s))), isNotEmpty, reason: f.label);
    }
  });

  test('praise and complaints are counted, kept and cleared at night', () async {
    final state = await GameState.load(), zoo = state.zoo, park = {for (final z in Zone.values) z: Crowd(zoo, z, Random(3))};
    while (!zoo.closingTime) {
      zoo.pass(.1);
      for (final c in park.values) {
        c.step(.1);
      }
    }
    expect(zoo.topPraise, isNotEmpty);
    // Everybody starts with a single tree.
    expect(zoo.worstComplaints.map((c) => c.topic), contains(Topic.bare));
    expect(zoo.worstComplaints.first.pen.animal, isNotNull);
    zoo.save();
    final again = (await GameState.load()).zoo;
    expect(again.praise, zoo.praise);
    expect([for (final c in again.worstComplaints) (c.topic, c.count)], [for (final c in zoo.worstComplaints) (c.topic, c.count)]);
    zoo.nextDay();
    expect((zoo.praise.length, zoo.complaints.length), (0, 0));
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
    expect(zoo.decorate(pen, {Decor.pond}), isTrue);
    expect(zoo.coins, 10);
    expect(zoo.decorate(pen, {Decor.pond, Decor.tree}), isFalse, reason: 'out of money');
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

  test('decoration is paid for once, and any three fit in every zone', () async {
    final zoo = (await GameState.load()).zoo..coins = 200, pen = zoo.pensIn(Zone.farm).first;
    pen.decor.clear();
    expect(zoo.decorate(pen, {Decor.house, Decor.log}), isTrue);
    expect(zoo.priceOf(pen, {Decor.log, Decor.swing}), decorPrice);
    expect(zoo.decorate(pen, {Decor.log, Decor.swing}), isTrue);
    expect(pen.decor, {Decor.log, Decor.swing});
    expect(zoo.coins, 200 - 3 * decorPrice);

    for (final zone in Zone.habitats) {
      for (final a in Decor.values) {
        for (final b in Decor.values) {
          for (final c in Decor.values) {
            final things = thingsIn(Pen(zone, 0)..decor.addAll({a, b, c}));
            final standing = things.where((t) => t.kind != Kind.bush && t.kind != Kind.rock);
            expect(standing.length, {a, b, c}.difference({Decor.pond}).length);
            expect(standing.map((t) => t.x).toSet().length, standing.length, reason: 'each has its own spot');
          }
        }
      }
    }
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
        final slots = [for (final v in crowd.visitors.cast<Onlooker>()) if (v.pen == p) v.slot];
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

  test('the gates open at eight and shut at six, and the night waits', () async {
    final zoo = (await GameState.load()).zoo, crowd = Crowd(zoo, Zone.jungle, Random(1));
    expect((zoo.timeOfDay, zoo.isOpen), ('08:00', true));
    zoo.nextDay();
    expect((zoo.timeOfDay, zoo.isOpen, zoo.closingTime), ('07:30', false, false));
    for (var t = 0; t < 8; t++) {
      zoo.pass(1);
      crowd.step(1);
    }
    expect(crowd.visitors, isEmpty, reason: 'nobody comes in before eight');
    var told = 0;
    zoo.addListener(() => told++);
    zoo.pass(1);
    expect((zoo.timeOfDay, zoo.isOpen, told), ('08:00', true, 1));
    zoo.pass(90);
    expect(zoo.timeOfDay, '13:00');
    zoo.pass(90);
    expect((zoo.timeOfDay, zoo.closingTime, zoo.filled.any((p) => p.sleepsAt(zoo.hour))), ('18:00', true, false));
    zoo.pass(500);
    expect((zoo.timeOfDay, zoo.filled.every((p) => p.sleepsAt(zoo.hour))), ('20:00', true));
    zoo.save();
    expect((await GameState.load()).zoo.timeOfDay, '20:00');
  });

  test('light and shadows follow the hour', () {
    double bright(double hour) => Daylight.at(hour).tint.computeLuminance();
    expect(bright(12), greaterThan(bright(8)));
    expect(bright(8), greaterThan(bright(18.5)));
    expect(bright(18.5), greaterThan(bright(20)));
    expect(Daylight.at(12).lamps, 0);
    expect(Daylight.at(20).lamps, 1);
    expect((Daylight.at(12).shade, Daylight.at(20).shade), (1, 0));
    final post = Silhouette.of(paintThing(Zone.farm, Kind.lamp), thingFoot.x, thingFoot.y);
    Rect at(double hour) => post.shadow(Daylight.at(hour)).getBounds();
    expect(at(8).right, greaterThan(25), reason: 'morning shadows fall to the right');
    expect(at(17).left, lessThan(-25), reason: 'evening shadows fall to the left');
    expect(at(12).width, lessThan(14), reason: 'short at noon');
  });
}
