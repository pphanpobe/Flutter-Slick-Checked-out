import 'dart:math';

import 'zoo.dart';

/// Size of one zone page in zoo pixels, and where things stand on it.
const pageWidth = 192;
const pageHeight = 300;
const penWidth = 80;
const penHeight = 54;
const _rowHeight = 75;
const _centre = pageWidth / 2;

int penLeft(int index) => index.isOdd ? 108 : 4;
int penTop(int index) => _rowHeight * (index ~/ 2);

/// Height of the path in front of a row of pens.
double pathY(int row) => penHeight + 19.0 + _rowHeight * row;

enum Facing { front, back, left, right }

class Visitor {
  Visitor(this.id, this.look, this.x, this.y, this.row, this.lane, this.speed, this.wants);

  final int id;
  final VisitorLook look;
  double x;
  double y;

  /// Row of pens whose path they are on; -1 on the central path.
  int row;

  /// Side of the central path they keep to.
  final double lane;
  final double speed;

  /// Pens to see before going home.
  final int wants;
  int seen = 0;
  final route = <Point<double>>[];
  Pen? pen;
  Pen? _last;
  int slot = 0;
  double wait = 0;
  bool leaving = false;
  Facing facing = Facing.back;

  /// Thought shown over their head while [moodTime] lasts.
  Mood? mood;
  double moodTime = 0;
}

/// Indexes into the painter's palettes.
class VisitorLook {
  VisitorLook(Random r)
      : skin = r.nextInt(4),
        hair = r.nextInt(5),
        shirt = r.nextInt(7),
        trousers = r.nextInt(4),
        child = r.nextDouble() < .35,
        longHair = r.nextDouble() < .4,
        hat = r.nextDouble() < .3 ? r.nextInt(3) : null,
        balloon = r.nextDouble() < .2 ? r.nextInt(3) : null;

  final int skin;
  final int hair;
  final int shirt;
  final int trousers;
  final bool child;
  final bool longHair;
  final int? hat;
  final int? balloon;
}

/// Coins floating up from a visitor.
class CoinPop {
  CoinPop(this.x, this.y, this.coins);
  final double x;
  final double y;
  final int coins;
  double age = 0;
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

/// The visitors and animals moving about in one zone.
class Crowd {
  Crowd(this.zoo, this.zone, this._random);

  final Zoo zoo;
  final Zone zone;
  final Random _random;
  final visitors = <Visitor>[];
  final pops = <CoinPop>[];
  final _strollers = <Pen, List<Stroller>>{};
  double _nextEntry = 0;
  int _count = 0;

  List<Stroller> strollersIn(Pen pen) => _strollers.putIfAbsent(pen, () => [Stroller(0), Stroller(1)..rest = 1.5]);

  int get _room => min(12, 2 + 2 * zoo.pensIn(zone).where((p) => p.animal != null).length);

  void step(double dt) {
    for (final pen in zoo.pensIn(zone)) {
      if (pen.animal != null) {
        for (final s in strollersIn(pen)) {
          s.step(dt, _random, asleep: zoo.asleep);
        }
      }
    }
    if ((_nextEntry -= dt) < 0) {
      _nextEntry = 1.6 + _random.nextDouble() * 2;
      if (visitors.length < _room && zoo.isOpen) _enter();
    }
    for (final v in [...visitors]) {
      if (v.moodTime > 0) v.moodTime -= dt;
      v.route.isEmpty ? _watch(v, dt) : _walk(v, dt);
    }
    for (final p in pops) {
      p.age += dt;
    }
    pops.removeWhere((p) => p.age > 1.2);
  }

  void _enter() {
    final lane = _random.nextBool() ? -5.0 : 5.0;
    final side = _random.nextDouble() < .45;
    final row = side ? _random.nextInt(4) : -1;
    final v = Visitor(
        ++_count,
        VisitorLook(_random),
        side ? (_random.nextBool() ? -8 : pageWidth + 8) : _centre + lane,
        side ? pathY(row) : pageHeight + 24,
        row,
        lane,
        15 + _random.nextDouble() * 8,
        2 + _random.nextInt(3));
    if (_choose(v)) visitors.add(v);
  }

  /// Sends [v] to a pen, better ones more often. Returns false if every
  /// viewing spot is taken.
  bool _choose(Visitor v) {
    final open = zoo.pensIn(zone).where((p) => p.animal != null && p != v._last).toList();
    if (open.isEmpty) return false;
    var r = _random.nextDouble() * open.fold(0, (sum, p) => sum + 1 + p.hearts);
    var pen = open.last;
    for (final p in open) {
      if ((r -= 1 + p.hearts) <= 0) {
        pen = p;
        break;
      }
    }
    final taken = {for (final u in visitors) if (u != v && u.pen == pen) u.slot};
    final free = [for (var i = 0; i < 4; i++) if (!taken.contains(i)) i];
    if (free.isEmpty) return false;
    v
      ..pen = pen
      .._last = pen
      ..slot = free[_random.nextInt(free.length)];
    final row = pen.index ~/ 2, y = pathY(row), x = penLeft(pen.index) + 13.0 + v.slot * 18;
    v.route.clear();
    if (v.row != row) {
      if (v.row >= 0) v.route.addAll([Point(v.x, pathY(v.row)), Point(_centre + v.lane, pathY(v.row))]);
      v.route.add(Point(_centre + v.lane, y));
    }
    v.row = row;
    v.route.addAll([Point(x, y), Point(x, y - 3 - v.slot % 2)]);
    return true;
  }

  void _walk(Visitor v, double dt) {
    final to = v.route.first, dx = to.x - v.x, dy = to.y - v.y, reach = v.speed * dt;
    if (dx.abs() + dy.abs() <= reach) {
      v
        ..x = to.x
        ..y = to.y
        ..route.removeAt(0);
      if (v.route.isNotEmpty) return;
      if (v.leaving) {
        visitors.remove(v);
        return;
      }
      v
        ..facing = Facing.back
        ..wait = 3.4 + _random.nextDouble() * 2.5
        ..mood = null;
    } else if (dx.abs() > .01) {
      v.x += dx.sign * min(reach, dx.abs());
      v.facing = dx > 0 ? Facing.right : Facing.left;
    } else {
      v.y += dy.sign * min(reach, dy.abs());
      v.facing = dy > 0 ? Facing.front : Facing.back;
    }
  }

  void _watch(Visitor v, double dt) {
    v.wait -= dt;
    if (v.mood == null && v.wait < 3) _judge(v);
    if (v.wait > 0) return;
    if (++v.seen < v.wants && zoo.isOpen && _choose(v)) return;
    _leave(v);
  }

  void _judge(Visitor v) {
    final hearts = v.pen!.hearts;
    if (hearts == 0) {
      v.wait = 0; // the animal was moved away
      return;
    }
    final r = _random.nextDouble() * 5;
    final mood = r < hearts - .3 ? Mood.love : (r < hearts + 1.1 ? Mood.okay : Mood.dislike);
    v
      ..mood = mood
      ..moodTime = 2.4;
    if (mood.coins > 0) pops.add(CoinPop(v.x, v.y - 30, mood.coins));
    zoo.visit(mood);
  }

  void _leave(Visitor v) {
    v
      ..pen = null
      ..leaving = true;
    final x = _centre + v.lane, y = pathY(v.row);
    v.route.add(Point(v.x, y));
    if (_random.nextDouble() < .45) {
      v.route.add(Point(v.x < _centre ? -9 : pageWidth + 9, y));
    } else {
      v.route.addAll([Point(x, y), Point(x, pageHeight + 24)]);
    }
  }
}
