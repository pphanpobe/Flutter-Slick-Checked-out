import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../creature.dart';
import '../species.dart';
import 'opinions.dart';
import 'shops.dart';
import 'staff.dart';
import 'traits.dart';
import 'walker.dart';

/// The zones of the zoo, in the order they are swiped through.
enum Zone {
  savanna('ทุ่งหญ้า'),
  jungle('ป่าฝน'),
  lake('ทะเลสาบ'),
  snow('แดนหนาว'),
  forest('ป่าเขา'),
  farm('ฟาร์ม'),
  plaza('ร้านค้า');

  const Zone(this.label);
  final String label;

  /// Those where animals live; the last one has shops instead.
  static const habitats = [savanna, jungle, lake, snow, forest, farm];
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
    return isSea ? const [Zone.lake] : [for (final z in Zone.habitats) if (found.contains(z)) z];
  }

  /// Lives in water and can only be placed at the lake.
  bool get isSea => _seaAnimals.contains(shape.id);

  bool fits(Zone zone) => !isSea || zone == Zone.lake;
}

/// A piece of ground with room for decoration.
abstract class Plot {
  Plot(this.zone, this.index);

  final Zone zone;

  /// Position within the zone, 0 to 7.
  int index;

  /// In the order they were put in, at most [room].
  final Set<Decor> decor = {};

  /// What the player is trying out before paying for it.
  Set<Decor>? trial;

  Set<Decor> get shownDecor => trial ?? decor;

  int get room;
}

class Pen extends Plot {
  Pen(super.zone, super.index, {this.locked = false, this.zoo});

  /// The zoo it is part of.
  final Zoo? zoo;

  bool locked;
  Creature? animal;

  /// Who has been living here last, and the day on which it became worth
  /// another look: when the animal or its things changed.
  Creature? _lodger;
  int _since = 1;

  @override
  int get room => maxDecor;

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

/// What people drop.
enum Trash { cup, bottle, peel, bag, paper }

/// A piece of litter on the ground.
class Litter {
  Litter(this.kind, this.x, this.y);

  final Trash kind;
  final double x;
  final double y;

  int get row => rowAt(y);
}

/// Pieces of litter from which on a zone looks dirty, and the most there are.
const dirtyFrom = 4;
const maxLitter = 14;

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
    for (final zone in Zone.habitats)
      for (var i = 0; i < pensPerZone; i++) Pen(zone, i, locked: penPrices[i] > 0, zoo: this),
  ];
  final lots = [for (var i = 0; i < lotCount; i++) Lot(i)];

  /// Everybody who works here, in the order they were hired.
  final staff = <Employee>[];
  final litter = {for (final z in Zone.values) z: <Litter>[]};
  int coins = 200;
  int day = 1;

  /// Seconds since the gates opened today; below zero before that.
  double clock = 0;
  final moods = {for (final m in Mood.values) m: 0};

  /// How often visitors praised something today.
  final praise = <Topic, int>{};

  /// How often they complained about something today, for each pen.
  final complaints = <(Topic, Pen), int>{};

  /// What people wanted to buy today and could not find.
  final wishes = <ShopKind, int>{};

  /// What was sold today, and what the staff got for it.
  int sales = 0;
  int wages = 0;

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

  /// The day is over and time stands still.
  bool get isNight => clock >= _night;

  /// Time of day as shown on the zoo's clock, which moves on in tens.
  String get timeOfDay {
    final tens = (hour * 6 + 1e-6).floor();
    return '${'${tens ~/ 6}'.padLeft(2, '0')}:${tens % 6}0';
  }

  int get visits => moods.values.fold(0, (a, b) => a + b);
  int get earned => moods.entries.fold(0, (sum, e) => sum + e.key.coins * e.value);

  /// Share of visits that ended in a heart, or null before the first one.
  int? get lovePercent => visits == 0 ? null : (moods[Mood.love]! * 100 / visits).round();

  List<Pen> pensIn(Zone zone) =>
      zone == Zone.plaza ? const [] : pens.sublist(zone.index * pensPerZone, (zone.index + 1) * pensPerZone);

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

  /// What it costs to have [items] on [plot]. Those already there are paid for.
  int priceOf(Plot plot, Set<Decor> items) => items.difference(plot.decor).length * decorPrice;

  /// Leaves just [items] on [plot] and pays for the new ones; returns false if
  /// there is not enough money.
  bool decorate(Plot plot, Set<Decor> items) {
    assert(items.length <= plot.room);
    final price = priceOf(plot, items), chosen = [...items];
    if (coins < price) return false;
    coins -= price;
    if (price > 0 && plot is Pen) plot._since = day;
    plot.decor
      ..clear()
      ..addAll(chosen);
    _changed();
    return true;
  }

  /// Puts up a shop on [lot] in place of what is there.
  bool build(Lot lot, ShopKind kind) {
    if (coins < kind.price || lot.shop == kind) return false;
    coins -= kind.price;
    _clear(lot);
    lot.shop = kind;
    _changed();
    return true;
  }

  /// Pulls the shop on [lot] down and gets some of the money back.
  void demolish(Lot lot) {
    coins += lot.refund;
    _clear(lot);
    _changed();
  }

  void _clear(Lot lot) => lot
    ..shop = null
    ..uses = 0
    ..customers = 0
    ..takings = 0
    ..keepers.clear();

  void paint(Lot lot, int colour) {
    lot.colour = colour;
    _changed();
  }

  /// Lets [a] and [b] change places, with all that stands there.
  void swap(Lot a, Lot b) {
    final there = b.index;
    b
      ..index = a.index
      ..keepers.clear();
    a
      ..index = there
      ..keepers.clear();
    lots.sort((a, b) => a.index.compareTo(b.index));
    _changed();
  }

  /// A customer of [lot] has been served.
  void sell(Lot lot) {
    final price = lot.shop!.sale;
    lot
      ..customers += 1
      ..takings += price;
    if (lot.shop == ShopKind.toilet) lot.uses++;
    if (lot.keepers.firstOrNull case final keeper?) {
      keeper
        ..done += 1
        ..takings += price;
    }
    _take(price);
  }

  /// [seller] has sold something while walking around.
  void hawk(Employee seller, int price) {
    seller
      ..done += 1
      ..takings += price;
    _take(price);
  }

  void _take(int price, {bool sold = true}) {
    if (sold) sales += price;
    coins += price;
    notifyListeners();
  }

  /// Somebody wanted to go to a [kind] of shop that is not there.
  void wish(ShopKind kind) => wishes.update(kind, (n) => n + 1, ifAbsent: () => 1);

  /// The shops people missed today, the most wanted first.
  List<MapEntry<ShopKind, int>> get topWishes => wishes.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  void drop(Zone zone, Litter piece) {
    if (litter[zone]!.length < maxLitter) litter[zone]!.add(piece);
  }

  bool isDirty(Zone zone) => litter[zone]!.length >= dirtyFrom;

  /// The piece of litter nearest to ([x], [y]) and how far away it is.
  (Litter?, double) litterNear(Zone zone, double x, double y) {
    Litter? found;
    var closest = double.infinity;
    for (final m in litter[zone]!) {
      final far = sqrt(pow(m.x - x, 2) + pow(m.y - 2 - y, 2));
      if (far < closest) (found, closest) = (m, far);
    }
    return (found, closest);
  }

  /// Takes [piece] away, unless somebody else has done so before.
  void sweep(Zone zone, Litter piece, {Employee? by}) {
    if (litter[zone]!.remove(piece)) by?.done++;
  }

  /// The player picks [piece] up and finds a coin under it.
  bool pickUp(Zone zone, Litter piece) {
    if (!litter[zone]!.remove(piece)) return false;
    _take(1, sold: false);
    return true;
  }

  /// Cleans the toilet on [lot].
  void scrub(Lot lot, {Employee? by}) {
    if (lot.uses == 0) return;
    lot.uses = 0;
    by?.done++;
    notifyListeners();
  }

  /// What all the staff together get for a day.
  int get wageBill => staff.fold(0, (sum, p) => sum + p.job.wage);

  int _countOf(Job job) => staff.where((p) => p.job == job).length;

  /// Why nobody can be hired as [job] right now, or null if somebody can.
  String? hiringObstacle(Job job) {
    if (job.shop case final shop?) {
      final shops = lots.where((l) => l.shop == shop).length;
      if (shops == 0) return 'ต้องสร้าง${shop.label}ก่อน';
      if (_countOf(job) >= shops * maxPerShop) return 'ครบแล้ว ร้านละ $maxPerShop คน';
    } else if (_countOf(job) >= maxCleaners) {
      return 'ครบแล้ว $maxCleaners คน';
    }
    return coins < job.wage ? 'เหรียญไม่พอ' : null;
  }

  /// Takes somebody on and pays them for today.
  Employee? hire(Job job, [Random? random]) {
    if (hiringObstacle(job) != null) return null;
    final person = Employee.random(job, staff.map((p) => p.name), random ?? Random())..paid = false;
    staff.add(person);
    payWage(person);
    return person;
  }

  void dismiss(Employee person) {
    staff.remove(person);
    for (final lot in lots) {
      lot.keepers.remove(person);
    }
    _changed();
  }

  /// Pays [person] for today; returns false if there is not enough money.
  bool payWage(Employee person) {
    if (person.paid || coins < person.job.wage) return false;
    _payOut(person);
    _changed();
    return true;
  }

  void _payOut(Employee person) {
    coins -= person.job.wage;
    wages += person.job.wage;
    person.paid = true;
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
    wishes.clear();
    sales = 0;
    wages = 0;
    for (final lot in lots) {
      lot
        ..customers = 0
        ..takings = 0
        ..keepers.clear();
    }
    for (final person in staff) {
      person
        ..done = 0
        ..takings = 0
        ..paid = false;
      if (coins >= person.job.wage) _payOut(person);
    }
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
        'sales': sales,
        'wages': wages,
        'wishes': {for (final MapEntry(:key, :value) in wishes.entries) key.name: value},
        'staff': [for (final p in staff) p.save()],
        'litter': {
          for (final MapEntry(key: zone, value: pieces) in litter.entries)
            if (pieces.isNotEmpty)
              zone.name: [for (final m in pieces) [m.kind.index, m.x.round(), m.y.round()]],
        },
        'lots': [
          for (final l in lots)
            {
              'shop': ?l.shop?.name,
              'colour': l.colour,
              'customers': l.customers,
              'takings': l.takings,
              'uses': l.uses,
              'decor': [for (final d in l.decor) d.name],
            },
        ],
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
        _furnish(pen, entry['decor'] as List);
      }
      _restoreShops(data);
      return true;
    } on Object {
      return false;
    }
  }

  void _furnish(Plot plot, List<dynamic> names) {
    final known = Decor.values.asNameMap();
    plot.decor.addAll([for (final name in names) ?known[name]].take(plot.room));
  }

  /// Shops, staff and litter, which older saves do not have.
  void _restoreShops(Map<String, dynamic> data) {
    sales = (data['sales'] ?? 0) as int;
    wages = (data['wages'] ?? 0) as int;
    final kinds = ShopKind.values.asNameMap(), zones = Zone.values.asNameMap();
    for (final MapEntry(:key, :value) in ((data['wishes'] ?? {}) as Map).entries) {
      if (kinds[key] case final kind?) wishes[kind] = value as int;
    }
    for (final (i, entry) in ((data['lots'] ?? []) as List).cast<Map<String, dynamic>>().take(lotCount).indexed) {
      lots[i]
        ..shop = kinds[entry['shop']]
        ..colour = entry['colour'] as int
        ..customers = entry['customers'] as int
        ..takings = entry['takings'] as int
        ..uses = entry['uses'] as int;
      _furnish(lots[i], entry['decor'] as List);
    }
    staff.addAll(((data['staff'] ?? []) as List).cast<Map<String, dynamic>>().map(Employee.restore).nonNulls);
    for (final MapEntry(:key, :value) in ((data['litter'] ?? {}) as Map).entries) {
      for (final piece in (value as List).cast<List<dynamic>>()) {
        final [kind, x, y] = piece.cast<int>();
        litter[zones[key]]?.add(Litter(Trash.values[kind], x.toDouble(), y.toDouble()));
      }
    }
  }
}
