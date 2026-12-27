import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../creature.dart';
import '../species.dart';
import 'opinions.dart';
import 'traits.dart';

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

  bool fits(Zone zone) => !isSea || zone == Zone.lake;
}

class Pen {
  Pen(this.zone, this.index, {this.locked = false, this.zoo});

  /// The zoo it is part of.
  final Zoo? zoo;

  final Zone zone;

  /// Position within the zone, 0 to 7.
  final int index;
  bool locked;
  Creature? animal;

  /// Who has been living here last, and the day on which it became worth
  /// another look: when the animal or its things changed.
  Creature? _lodger;
  int _since = 1;

  /// In the order they were put in, at most [maxDecor].
  final Set<Decor> decor = {};

  /// What the player is trying out before paying for it.
  Set<Decor>? trial;

  Set<Decor> get shownDecor => trial ?? decor;

  int get price => penPrices[index];

  /// The pen across the path in the same row.
  Pen? get neighbour => zoo?.pensIn(zone)[index ^ 1];

  /// Days [c] has been here with nothing new to see.
  int daysHere(Creature c) => zoo == null || c != _lodger ? 0 : zoo!.day - _since;

  /// Whether [c] would sleep here while the zoo is open.
  bool napsByDay(Creature c) => c.isNocturnal && !decor.any(dens.contains);

  bool sleepsAt(double hour) => switch (animal) {
        null => false,
        final c when c.isNocturnal => napsByDay(c) && hour < wakingHour,
        _ => hour >= bedtime,
      };

  /// Shows off with its toys.
  bool get performs => animal != null && animal!.isClever && decor.any(playthings.contains);

  /// 0 when the pen is empty.
  int get hearts => animal == null ? 0 : heartsFor(animal!);
}

const pensPerZone = 8;
const decorPrice = 40;
const maxDecor = 3;

/// Days after which people have seen enough of a pen where nothing changes.
const staleAfter = 5;

/// Days for which a hybrid is news.
const novelFor = 3;

/// When night animals get up and when the others go to sleep.
const wakingHour = 16.0;
const bedtime = 19.0;

/// Cost of opening each pen of a zone; the first two are free.
const penPrices = [0, 0, 150, 300, 600, 1000, 1600, 2400];

/// The park: pens, money and the current day. Saved after each change the
/// player makes and now and then while visitors pay.
class Zoo extends ChangeNotifier {
  Zoo._(this._prefs, this._decode);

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
  late final List<Pen> pens = [
    for (final zone in Zone.values)
      for (var i = 0; i < pensPerZone; i++) Pen(zone, i, locked: penPrices[i] > 0, zoo: this),
  ];
  int coins = 200;
  int day = 1;

  /// Seconds since the gates opened today; below zero before that.
  double clock = 0;
  final moods = {for (final m in Mood.values) m: 0};

  /// How often visitors praised something today.
  final praise = <Topic, int>{};

  /// How often they complained about something today, for each pen.
  final complaints = <(Topic, Pen), int>{};

  /// Species the player has read about; their pens get a sign.
  final _read = <String>{};

  /// The day on which each hybrid was first shown.
  final _debut = <String, int>{};

  /// Whether visitors may come in.
  bool get isOpen => clock >= 0 && clock < dayLength;

  /// The gates are shut for today.
  bool get closingTime => clock >= dayLength;

  /// Time of day in hours.
  double get hour => openHour + clock / _hourLength;

  bool get isDark => hour >= 18.5;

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

  /// Whether visitors have hardly had time to see this hybrid yet.
  bool isNovel(Creature c) => !c.isPure && day - (_debut[c.id] ?? day) < novelFor;

  bool hasRead(Species s) => _read.contains(s.id);

  /// Whether the player knows enough about [c] to write its sign.
  bool hasSign(Creature c) => c.parents.every(hasRead);

  void read(Species s) {
    if (_read.add(s.id)) _changed();
  }

  /// Things people complained about today, the most frequent first, each with
  /// the pen where it was worst.
  List<({Topic topic, Pen pen, int count})> get worstComplaints {
    final worst = <Topic, ({Topic topic, Pen pen, int most, int count})>{};
    for (final MapEntry(key: (topic, pen), value: n) in complaints.entries) {
      final known = worst[topic], more = known == null || n > known.most;
      worst[topic] =
          (topic: topic, pen: more ? pen : known.pen, most: more ? n : known.most, count: n + (known?.count ?? 0));
    }
    return [for (final w in worst.values) (topic: w.topic, pen: w.pen, count: w.count)]
      ..sort((a, b) => b.count.compareTo(a.count));
  }

  List<MapEntry<Topic, int>> get topPraise => praise.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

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
    _settle(pen, animal);
    _changed();
  }

  void _settle(Pen pen, Creature animal) {
    // Taking an animal out for a moment does not make it news.
    if (pen._lodger != animal) {
      pen
        .._lodger = animal
        .._since = day;
    }
    pen.animal = animal;
    if (!animal.isPure) _debut.putIfAbsent(animal.id, () => day);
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
    if (price > 0) pen._since = day;
    pen.decor
      ..clear()
      ..addAll(chosen);
    _changed();
    return true;
  }

  /// A visitor has made up their mind about [pen].
  void visit(Mood mood, {Pen? pen, Iterable<Opinion> said = const []}) {
    moods[mood] = moods[mood]! + 1;
    for (final o in said) {
      if (o.good) {
        praise.update(o.topic, (n) => n + 1, ifAbsent: () => 1);
      } else if (pen != null) {
        complaints.update((o.topic, pen), (n) => n + 1, ifAbsent: () => 1);
      }
    }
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
    praise.clear();
    complaints.clear();
    _changed();
  }

  void _changed() {
    save();
    notifyListeners();
  }

  void _open(Iterable<Creature> starters) {
    for (final c in starters) {
      final pen = freePen(c.homes.first);
      if (pen == null) continue;
      pen.decor.add(Decor.tree);
      _settle(pen, c);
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
        'praise': {for (final MapEntry(:key, :value) in praise.entries) key.name: value},
        'complaints': {
          for (final MapEntry(key: (topic, pen), :value) in complaints.entries) '${topic.name}/${pens.indexOf(pen)}': value,
        },
        'read': [..._read],
        'debut': _debut,
        'pens': [
          for (final p in pens)
            if (!p.locked)
              {
                'at': '${p.zone.name}/${p.index}',
                'animal': ?p.animal?.id,
                'since': p._since,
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
      final topics = Topic.values.asNameMap();
      for (final MapEntry(:key, :value) in ((data['praise'] ?? {}) as Map).entries) {
        if (topics[key] case final topic?) praise[topic] = value as int;
      }
      for (final MapEntry(:key, :value) in ((data['complaints'] ?? {}) as Map).entries) {
        final [name, pen] = (key as String).split('/');
        if (topics[name] case final topic?) complaints[(topic, pens[int.parse(pen)])] = value as int;
      }
      _read.addAll(((data['read'] ?? []) as List).cast<String>().where(speciesById.containsKey));
      _debut.addAll(((data['debut'] ?? {}) as Map).cast<String, int>());
      for (final entry in (data['pens'] as List).cast<Map<String, dynamic>>()) {
        final pen = pens.where((p) => '${p.zone.name}/${p.index}' == entry['at']).firstOrNull;
        if (pen == null) continue;
        pen.locked = false;
        final id = entry['animal'] as String?;
        final animal = id == null ? null : _decode(id);
        // A redrawn hybrid can change shape and stop fitting its pen.
        if (animal != null && animal.fits(pen.zone) && penOf(animal) == null) {
          _settle(pen, animal);
          pen._since = (entry['since'] ?? day) as int;
        }
        final known = Decor.values.asNameMap();
        pen.decor.addAll([for (final name in entry['decor'] as List) ?known[name]].take(maxDecor));
      }
      return true;
    } on Object {
      return false;
    }
  }
}
