import 'dart:math';

import '../creature.dart';
import 'icons.dart';
import 'opinions.dart';
import 'shoppers.dart';
import 'walker.dart';
import 'zoo.dart';

/// How many people fit in front of a pen or a shop.
const viewingSpots = 4;

/// How many it takes to hide the animals from a child.
const crowdOf = 3;

class Visitor extends Walker {
  Visitor(this.id, super.look, this.taste, {required super.speed, required super.lane}) : super(phase: id);

  final int id;
  final Taste taste;
  int slot = 0;
  double wait = 0;
  bool leaving = false;

  /// What is on their mind, shown over their head while [moodTime] lasts.
  ({PixIcon icon, Mood mood})? thought;
  double moodTime = 0;

  /// Has bought something from somebody walking around with a tray.
  bool served = false;

  /// Seconds until they drop something, or 0 if they will not.
  double _drops = 0;

  void think(PixIcon icon, Mood mood) {
    thought = (icon: icon, mood: mood);
    moodTime = 3;
  }
}

/// Coins floating up from a visitor.
class CoinPop {
  CoinPop(this.x, this.y, this.coins);
  final double x;
  final double y;
  final int coins;
  double age = 0;
}

/// The visitors in one zone.
abstract class Crowd {
  Crowd.base(this.zoo, this.zone, this.random);

  factory Crowd(Zoo zoo, Zone zone, Random random) =>
      zone == Zone.plaza ? Shoppers(zoo, random) : Onlookers(zoo, zone, random);

  final Zoo zoo;
  final Zone zone;
  final Random random;
  final visitors = <Visitor>[];
  final pops = <CoinPop>[];
  double _nextEntry = 0;
  int _count = 0;

  /// How many people the zone draws at a time.
  int get room;

  /// Seconds until somebody else may come in.
  double get pause => 1.6 + random.nextDouble() * 2;

  /// Somebody who comes in; [id] is new.
  Visitor newcomer(int id);

  /// Plans where [v] goes next. Returns false if there is nothing for them.
  bool choose(Visitor v);

  /// Lets [v], who has got where they wanted to go, look around for [dt]
  /// seconds. Returns whether they are done there.
  bool linger(Visitor v, double dt);

  /// Called when [v] gets where they wanted to go.
  void arrive(Visitor v);

  /// Chance that somebody drops litter after a stop.
  double litterChance(Visitor v);

  void step(double dt) {
    if ((_nextEntry -= dt) < 0) {
      _nextEntry = pause;
      if (visitors.length < room && zoo.isOpen) {
        final v = newcomer(++_count)..enter(random);
        if (choose(v)) visitors.add(v);
      }
    }
    for (final v in [...visitors]) {
      if (v.moodTime > 0) v.moodTime -= dt;
      if (v.route.isNotEmpty) {
        _move(v, dt);
      } else if (linger(v, dt)) {
        if (random.nextDouble() < litterChance(v)) v._drops = .4 + random.nextDouble() * 2.5;
        if (!zoo.isOpen || !choose(v)) {
          v
            ..leaving = true
            ..headOut(random);
        }
      }
    }
    for (final p in pops) {
      p.age += dt;
    }
    pops.removeWhere((p) => p.age > 1.2);
  }

  void _move(Visitor v, double dt) {
    if (v.walk(dt)) {
      if (v.leaving) {
        visitors.remove(v);
      } else {
        v.facing = Facing.back;
        arrive(v);
      }
    } else if (v._drops > 0 && (v._drops -= dt) <= 0) {
      // It rolls a little way up the path.
      zoo.drop(zone, Litter(Trash.values[random.nextInt(Trash.values.length)], v.x, v.y - random.nextInt(9)));
    }
  }

  void pay(Walker who, int coins) => pops.add(CoinPop(who.x, who.y - 30, coins));

  /// Who stands at ([x], [y]) on the page, with some room for a finger; their
  /// bubble counts too.
  Visitor? visitorAt(double x, double y) => nearest(visitors, x, y, (v) => v.moodTime > 0 ? 40 : 26);
}

/// Who of [people] is at ([x], [y]), each being [height] tall.
W? nearest<W extends Walker>(Iterable<W> people, double x, double y, double Function(W) height) {
  W? found;
  var closest = double.infinity;
  for (final w in people) {
    final far = (x - w.x).abs();
    if (far > 10 || far >= closest || y < w.y - height(w) || y > w.y + 5) continue;
    (found, closest) = (w, far);
  }
  return found;
}

/// Somebody who has come to see the animals.
class Onlooker extends Visitor {
  Onlooker(super.id, super.look, super.taste, this.wants, {required super.speed, required super.lane});

  /// Pens to see before going home.
  final int wants;
  int seen = 0;
  Pen? pen;
  Pen? _last;

  /// What they made of the last pen.
  Verdict? verdict;

  /// The animal they are looking at or on their way to.
  Creature? get target => leaving ? null : pen?.animal;
}

/// The people in a zone with pens.
class Onlookers extends Crowd {
  Onlookers(super.zoo, super.zone, super.random) : super.base();

  @override
  int get room => min(12, 2 + 2 * zoo.pensIn(zone).where((p) => p.animal != null).length);

  @override
  Visitor newcomer(int id) {
    final look = VisitorLook(random);
    return Onlooker(id, look, Taste.random(random, [for (final p in zoo.pensIn(zone)) ?p.animal], child: look.child),
        2 + random.nextInt(3),
        speed: 15 + random.nextDouble() * 8, lane: random.nextBool() ? -5 : 5);
  }

  /// Sends [v] to a pen: better ones more often, and most of all to an animal
  /// they came for. Returns false if they have seen enough or every viewing
  /// spot is taken.
  @override
  bool choose(covariant Onlooker v) {
    if (v.seen >= v.wants) return _done(v);
    final open = zoo.pensIn(zone).where((p) => p.animal != null && p != v._last).toList();
    if (open.isEmpty) return _done(v);
    int pull(Pen p) => (1 + p.hearts) * (v.taste.longsFor(p.animal!) ? 4 : 1);
    var r = random.nextDouble() * open.fold(0, (sum, p) => sum + pull(p));
    var pen = open.last;
    for (final p in open) {
      if ((r -= pull(p)) <= 0) {
        pen = p;
        break;
      }
    }
    final taken = {for (final u in visitors.cast<Onlooker>()) if (u != v && u.pen == pen) u.slot};
    final free = [for (var i = 0; i < viewingSpots; i++) if (!taken.contains(i)) i];
    if (free.isEmpty) return _done(v);
    v
      ..pen = pen
      .._last = pen
      ..slot = free[random.nextInt(free.length)];
    final row = pen.index ~/ 2;
    v.head(row, penLeft(pen.index) + 13.0 + v.slot * 18, pathY(row) - 3 - v.slot % 2);
    return true;
  }

  bool _done(Onlooker v) {
    v.pen = null;
    return false;
  }

  @override
  void arrive(covariant Onlooker v) => v
    ..wait = 3.4 + random.nextDouble() * 2.5
    ..verdict = null;

  @override
  bool linger(covariant Onlooker v, double dt) {
    v.wait -= dt;
    if (v.verdict == null && v.wait < 3) _judge(v);
    if (v.wait > 0) return false;
    v.seen++;
    return true;
  }

  void _judge(Onlooker v) {
    final pen = v.pen!;
    if (pen.animal == null) {
      v.wait = 0; // the animal was moved away
      return;
    }
    final watching = visitors.cast<Onlooker>().where((u) => u.pen == pen && u.route.isEmpty).length;
    final verdict = Verdict(pen, v.taste, zoo.hour, random, crowded: watching >= crowdOf);
    v
      ..verdict = verdict
      ..think(verdict.mainTopic?.icon ?? PixIcon.dots, verdict.mood);
    if (verdict.mood.coins > 0) pay(v, verdict.mood.coins);
    zoo.visit(verdict.mood, pen: pen, said: verdict.said);
  }

  @override
  double litterChance(Visitor v) => .12;
}

/// An animal strolling in its half of a pen.
class Stroller {
  Stroller(int half)
      : _from = half == 0 ? 20 : 48,
        x = half == 0 ? 28 : 54;

  final double _from;
  double x;
  late double _to = x;
  double rest = 0;
  bool facingRight = false;

  bool get walking => rest <= 0;

  void step(double dt, Random random, {bool asleep = false}) {
    if (asleep) {
      rest = max(rest, 1);
    } else if (rest > 0) {
      rest -= dt;
    } else if ((_to - x).abs() < 1) {
      rest = 1 + random.nextDouble() * 3;
      _to = _from + random.nextDouble() * 13;
    } else {
      facingRight = _to > x;
      x += (facingRight ? 1 : -1) * dt * 8;
    }
  }
}
