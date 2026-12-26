import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../creature.dart';
import '../species.dart';

/// The zones of the zoo, in the order they are swiped through.
enum Zone {
  savanna('ทุ่งหญ้า'),
  jungle('ป่าฝน'),
  lake('ทะเลสาบ'),
  snow('แดนหนาว'),
  forest('ป่าเขา'),
  farm('ฟาร์ม');

  const Zone(this.label);
  final String label;
}

enum Decor {
  tree('ต้นไม้'),
  pond('บ่อน้ำ'),
  toy('ลูกบอล'),
  flowers('ดอกไม้'),
  log('ขอนไม้'),
  mushroom('เห็ดยักษ์'),
  house('บ้านไม้'),
  swing('ชิงช้ายาง'),
  slide('สไลเดอร์'),
  fountain('น้ำพุ'),
  tent('เต็นท์'),
  windmill('กังหันลม'),
  balloons('ลูกโป่ง'),
  basket('ผลไม้'),
  snowman('ตุ๊กตาหิมะ'),
  statue('รูปปั้นดาว');

  const Decor(this._label);
  final String _label;

  /// The lake has water already, so there a pond is water lilies.
  String labelIn(Zone zone) => this == pond && zone == Zone.lake ? 'ดอกบัว' : _label;
}

/// What a visitor thinks of a pen.
enum Mood {
  love(5),
  okay(2),
  dislike(0);

  const Mood(this.coins);
  final int coins;
}

const _regionZone = {
  Region.home: Zone.farm,
  Region.farm: Zone.farm,
  Region.savanna: Zone.savanna,
  Region.jungle: Zone.jungle,
  Region.forest: Zone.forest,
  Region.snow: Zone.snow,
  Region.island: Zone.forest,
  Region.water: Zone.lake,
};

/// Species that feel at home somewhere other than, or besides, the zone their
/// catching region suggests.
const _specialHomes = {
  'goldfish': {Zone.lake},
  'duck': {Zone.farm, Zone.lake},
  'goose': {Zone.farm, Zone.lake},
  'elephant': {Zone.jungle, Zone.savanna},
  'hippo': {Zone.savanna, Zone.lake},
  'frog': {Zone.jungle, Zone.lake},
  'butterfly': {Zone.forest, Zone.farm},
  'ladybug': {Zone.forest, Zone.farm},
  'sealion': {Zone.snow, Zone.lake},
  'husky': {Zone.snow, Zone.farm},
  'samoyed': {Zone.snow, Zone.farm},
  'wolf': {Zone.snow, Zone.forest},
  'lynx': {Zone.snow, Zone.forest},
  'ibex': {Zone.snow, Zone.forest},
  'kangaroo': {Zone.savanna, Zone.forest},
  'platypus': {Zone.lake, Zone.forest},
  'cockatoo': {Zone.jungle, Zone.forest},
  'komodo': {Zone.jungle, Zone.savanna},
  'tortoise': {Zone.savanna},
  'triceratops': {Zone.jungle, Zone.forest},
  'beaver': {Zone.lake, Zone.forest},
  'moose': {Zone.snow, Zone.forest},
  'hoopoe': {Zone.savanna, Zone.farm},
  'tapir': {Zone.jungle, Zone.lake},
};

const _seaAnimals = {
  'goldfish', 'shark', 'orca', 'dolphin', 'narwhal', 'humpback', 'whaleshark', 'manta', 'sailfish', 'lionfish', //
  'clownfish', 'pufferfish', 'seahorse', 'octopus', 'bettafish',
};

extension ZooCreature on Creature {
  /// Zones this animal likes; a hybrid likes those of both parents.
  List<Zone> get homes {
    final found = {
      for (final s in [shape, ?coat]) ...(_specialHomes[s.id] ?? {_regionZone[s.region]!}),
    };
    return isSea ? const [Zone.lake] : [for (final z in Zone.values) if (found.contains(z)) z];
  }

  /// Lives in water and can only be placed at the lake.
  bool get isSea => _seaAnimals.contains(shape.id);

  /// People come from far away to see hybrids and rare animals.
  bool get isRare => !isPure || shape.rarity >= 3;

  bool fits(Zone zone) => !isSea || zone == Zone.lake;
}

/// One reason a pen earns hearts or misses them.
class Reason {
  const Reason(this.met, this.hearts, this.text);
  final bool met;
  final int hearts;
  final String text;
}

class Pen {
  Pen(this.zone, this.index, {this.locked = false});

  final Zone zone;

  /// Position within the zone, 0 to 7.
  final int index;
  bool locked;
  Creature? animal;

  /// In the order they were put in, at most [maxDecor].
  final Set<Decor> decor = {};

  /// What the player is trying out before paying for it.
  Set<Decor>? trial;

  Set<Decor> get shownDecor => trial ?? decor;

  int get price => penPrices[index];

  List<Reason> reasonsFor(Creature c) => [
        c.homes.contains(zone)
            ? const Reason(true, 2, 'อยู่ถูกโซน')
            : Reason(false, 2, 'ผิดโซน ชอบอยู่${c.homes.map((z) => z.label).join('หรือ')}'),
        decor.length >= 2
            ? const Reason(true, 1, 'มีของแต่งพอแล้ว')
            : const Reason(false, 1, 'คอกโล่งไป ใส่ของแต่งให้ถึง 2 อย่าง'),
        c.isRare
            ? Reason(true, 1, c.isPure ? 'เป็นสัตว์หายาก' : 'เป็นลูกผสม คนอยากเห็น')
            : const Reason(false, 1, 'เป็นสัตว์ที่คนเห็นบ่อย'),
      ];

  /// 1 to 5 hearts.
  int heartsFor(Creature c) => 1 + reasonsFor(c).fold(0, (sum, r) => sum + (r.met ? r.hearts : 0));

  /// 0 when the pen is empty.
  int get hearts => animal == null ? 0 : heartsFor(animal!);
}

const pensPerZone = 8;
const decorPrice = 40;
const maxDecor = 3;

/// Cost of opening each pen of a zone; the first two are free.
const penPrices = [0, 0, 150, 300, 600, 1000, 1600, 2400];

/// The park: pens, money and the current day. Saved after each change the
/// player makes and now and then while visitors pay.
class Zoo extends ChangeNotifier {
  Zoo._(this._prefs, this._decode)
      : pens = [
          for (final zone in Zone.values)
            for (var i = 0; i < pensPerZone; i++) Pen(zone, i, locked: penPrices[i] > 0),
        ];

  /// Loads the saved zoo, or opens a new one with [starters] in it.
  static Zoo load(SharedPreferences prefs, Creature? Function(String id) decode, Iterable<Creature> starters) {
    final zoo = Zoo._(prefs, decode);
    final saved = prefs.getString(_key);
    if (saved == null || !zoo._restore(saved)) zoo._open(starters);
    return zoo;
  }

  static const _key = 'zoo';

  static const openHour = 8;
  static const closeHour = 18;

  /// Seconds the gates stay open each day.
  static const dayLength = 180.0;
  static const _hourLength = dayLength / (closeHour - openHour);

  /// The day begins half an hour before the gates open, and time stands still
  /// two hours after they close until the player starts a new day.
  static const _dawn = -.5 * _hourLength;
  static const _night = dayLength + 2 * _hourLength;

  final SharedPreferences _prefs;
  final Creature? Function(String id) _decode;
  final List<Pen> pens;
  int coins = 200;
  int day = 1;

  /// Seconds since the gates opened today; below zero before that.
  double clock = 0;
  final moods = {for (final m in Mood.values) m: 0};

  /// Whether visitors may come in.
  bool get isOpen => clock >= 0 && clock < dayLength;

  /// The gates are shut for today.
  bool get closingTime => clock >= dayLength;

  /// Time of day in hours.
  double get hour => openHour + clock / _hourLength;

  bool get isDark => hour >= 18.5;

  /// The animals have gone to sleep.
  bool get asleep => hour >= 19;

  /// Time of day as shown on the zoo's clock, which moves on in tens.
  String get timeOfDay {
    final tens = (hour * 6 + 1e-6).floor();
    return '${'${tens ~/ 6}'.padLeft(2, '0')}:${tens % 6}0';
  }

  int get visits => moods.values.fold(0, (a, b) => a + b);
  int get earned => moods.entries.fold(0, (sum, e) => sum + e.key.coins * e.value);

  /// Share of visits that ended in a heart, or null before the first one.
  int? get lovePercent => visits == 0 ? null : (moods[Mood.love]! * 100 / visits).round();

  List<Pen> pensIn(Zone zone) => pens.sublist(zone.index * pensPerZone, (zone.index + 1) * pensPerZone);

  Iterable<Pen> get filled => pens.where((p) => p.animal != null);

  Pen? penOf(Creature c) => pens.where((p) => p.animal == c).firstOrNull;

  /// Average hearts of the animals in [zone], or null when it has none.
  double? averageHearts(Zone zone) {
    final hearts = [for (final p in pensIn(zone)) if (p.animal != null) p.hearts];
    return hearts.isEmpty ? null : hearts.reduce((a, b) => a + b) / hearts.length;
  }

  /// First open pen of [zone] without an animal.
  Pen? freePen(Zone zone) => pensIn(zone).where((p) => !p.locked && p.animal == null).firstOrNull;

  bool unlock(Pen pen) {
    if (!pen.locked || coins < pen.price) return false;
    coins -= pen.price;
    pen.locked = false;
    _changed();
    return true;
  }

  /// Puts [animal] in [pen]. Each animal lives in one pen at a time.
  void place(Pen pen, Creature animal) {
    assert(!pen.locked && animal.fits(pen.zone));
    penOf(animal)?.animal = null;
    pen.animal = animal;
    _changed();
  }

  void remove(Pen pen) {
    pen.animal = null;
    _changed();
  }

  /// Moves the animal in [pen] to a free pen of [zone]; returns the new pen,
  /// or null if there is no room.
  Pen? move(Pen pen, Zone zone) {
    final to = freePen(zone), animal = pen.animal;
    if (to == null || animal == null || !animal.fits(zone)) return null;
    place(to, animal);
    return to;
  }

  /// What it costs to have [items] in [pen]. Those already there are paid for.
  int priceOf(Pen pen, Set<Decor> items) => items.difference(pen.decor).length * decorPrice;

  /// Leaves just [items] in [pen] and pays for the new ones; returns false if
  /// there is not enough money.
  bool decorate(Pen pen, Set<Decor> items) {
    assert(items.length <= maxDecor);
    final price = priceOf(pen, items), chosen = [...items];
    if (coins < price) return false;
    coins -= price;
    pen.decor
      ..clear()
      ..addAll(chosen);
    _changed();
    return true;
  }

  /// A visitor has made up their mind.
  void visit(Mood mood) {
    moods[mood] = moods[mood]! + 1;
    coins += mood.coins;
    if (visits % 10 == 0) save();
    notifyListeners();
  }

  /// Lets [seconds] pass while the park is on screen.
  void pass(double seconds) {
    if (clock >= _night) return;
    final wasOpen = isOpen, shown = timeOfDay;
    clock = min(clock + seconds, _night);
    if (isOpen != wasOpen) {
      _changed();
    } else if (timeOfDay != shown) {
      notifyListeners();
    }
  }

  void nextDay() {
    day++;
    clock = _dawn;
    moods.updateAll((_, _) => 0);
    _changed();
  }

  void _changed() {
    save();
    notifyListeners();
  }

  void _open(Iterable<Creature> starters) {
    for (final c in starters) {
      freePen(c.homes.first)
        ?..animal = c
        ..decor.add(Decor.tree);
    }
    save();
  }

  void save() => _prefs.setString(
      _key,
      jsonEncode({
        'coins': coins,
        'day': day,
        'clock': clock.round(),
        'moods': [for (final m in Mood.values) moods[m]],
        'pens': [
          for (final p in pens)
            if (!p.locked)
              {
                'at': '${p.zone.name}/${p.index}',
                'animal': ?p.animal?.id,
                'decor': [for (final d in p.decor) d.name],
              },
        ],
      }));

  bool _restore(String saved) {
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      coins = data['coins'] as int;
      day = data['day'] as int;
      clock = (data['clock'] as int).toDouble();
      for (final (i, n) in (data['moods'] as List).indexed) {
        moods[Mood.values[i]] = n as int;
      }
      for (final entry in (data['pens'] as List).cast<Map<String, dynamic>>()) {
        final pen = pens.where((p) => '${p.zone.name}/${p.index}' == entry['at']).firstOrNull;
        if (pen == null) continue;
        pen.locked = false;
        final id = entry['animal'] as String?;
        final animal = id == null ? null : _decode(id);
        // A redrawn hybrid can change shape and stop fitting its pen.
        if (animal != null && animal.fits(pen.zone) && penOf(animal) == null) pen.animal = animal;
        final known = Decor.values.asNameMap();
        pen.decor.addAll([for (final name in entry['decor'] as List) ?known[name]].take(maxDecor));
      }
      return true;
    } on Object {
      return false;
    }
  }
}
