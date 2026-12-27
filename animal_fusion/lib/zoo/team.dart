import 'dart:math';

import 'crowd.dart';
import 'shoppers.dart';
import 'shops.dart';
import 'staff.dart';
import 'walker.dart';
import 'zoo.dart';

/// An employee at work, in one zone at a time.
class Worker extends Walker {
  Worker(this.person, this.zone, this._tour, Random random)
      : super(person.look,
            speed: 19 + random.nextDouble() * 4, lane: random.nextBool() ? -5 : 5, phase: random.nextInt(9));

  final Employee person;
  Zone zone;

  /// The zones, starting with the one they have not been to for longest.
  final List<Zone> _tour;

  /// The zone they are on their way to.
  Zone? _next;
  double _wait = 0;

  /// Has left for the day.
  bool atHome = false;
  bool _goesHome = false;

  /// What a cleaner is going to clean: litter, or a toilet.
  Litter? _mess;
  Lot? _toilet;

  /// The shop at whose counter they stand or are about to.
  Lot? _counter;

  /// Stops left before moving on to another zone.
  int _stops = 0;

  /// Seconds left at the counter.
  double _shift = 0;

  /// Walks around with a tray.
  bool hawking = false;

  /// Busy with a broom right now.
  bool get sweeping => route.isEmpty && (_mess != null || _toilet != null);

  /// Behind the counter, with nothing in their hands.
  bool get atCounter => route.isEmpty && _counter != null;
}

/// Everybody who works at the zoo, going about their work.
class Team {
  Team(this.zoo, this.crowds, this._random);

  final Zoo zoo;
  final Map<Zone, Crowd> crowds;
  final Random _random;
  final _workers = <Employee, Worker>{};

  /// The round of each employee, which goes on the next day.
  final _tours = <Employee, List<Zone>>{};
  int _day = 0;

  Iterable<Worker> workersIn(Zone zone) => _workers.values.where((w) => w.zone == zone && !w.atHome);

  Worker? workerAt(Zone zone, double x, double y) => nearest(workersIn(zone), x, y, (_) => 26);

  /// Where [person] is, or null if they are not at the zoo.
  Zone? whereIs(Employee person) => switch (_workers[person]) {
        final w? when !w.atHome => w.zone,
        _ => null,
      };

  /// What [person] is up to, in words.
  String doing(Employee person) {
    if (!person.paid) return 'หยุดงาน ยังไม่ได้ค่าจ้าง';
    final w = _workers[person], shop = person.job.shop;
    if (w == null) return 'กำลังมาทำงาน';
    if (w.atHome) return 'กลับบ้านแล้ว';
    if (w._goesHome) return 'กำลังกลับบ้าน';
    final where = 'โซน${w.zone.label}';
    if (shop == null) {
      if (w._toilet != null) return 'ล้างห้องน้ำ';
      return w._mess != null ? 'เก็บขยะที่$where' : 'เดินตรวจ$where';
    }
    if (w.hawking) return 'เดินขายที่$where';
    return zoo.lots.any((l) => l.shop == shop) ? 'อยู่ที่${shop.label}' : 'ยังไม่มี${shop.label}ให้ทำงาน';
  }

  void step(double dt) {
    if (_day != zoo.day) {
      _day = zoo.day;
      _workers.clear();
    }
    _workers.removeWhere((p, _) => !p.paid || !zoo.staff.contains(p));
    for (final p in zoo.staff) {
      if (p.paid && !_workers.containsKey(p)) {
        final from = p.job.shop == null ? Zone.values[_random.nextInt(Zone.values.length)] : Zone.plaza;
        final tour = _tours[p] ??= [...Zone.values]..shuffle(_random);
        _workers[p] = Worker(p, from, tour, _random)..enter(_random);
      }
    }
    for (final w in _workers.values) {
      if (w.atHome) continue;
      if (w.hawking) _offer(w);
      if (w.route.isNotEmpty) {
        if (w.walk(dt)) _arrive(w);
      } else if ((w._wait -= dt) <= 0) {
        w.person.job.shop == null ? _clean(w) : _sell(w, dt);
      }
    }
  }

  void _arrive(Worker w) {
    if (w._goesHome) {
      w.atHome = true;
    } else if (w._next case final next?) {
      w._tour
        ..remove(next)
        ..add(next);
      w
        ..zone = next
        .._next = null
        ..enter(_random);
    } else if (w.sweeping) {
      w._wait = 1.2;
    } else if (w._counter case final lot?) {
      w
        ..facing = Facing.front
        .._shift = 26 + _random.nextDouble() * 16;
      if (lot.shop == w.person.job.shop) lot.keepers.add(w.person);
    } else {
      w
        ..facing = Facing.front
        .._wait = 1.6 + _random.nextDouble();
    }
  }

  void _leaveFor(Worker w, Zone zone) => w
    .._next = zone
    ..headOut(_random);

  void _goHome(Worker w) => w
    .._goesHome = true
    ..headOut(_random);

  /// Strolls about, and on to another zone after a while.
  void _stroll(Worker w) {
    if (w._stops-- > 0) return w.wander(_random);
    w._stops = _random.nextInt(2);
    _leaveFor(w, w._tour.firstWhere((z) => z != w.zone));
  }

  void _clean(Worker w) {
    if (w._mess case final mess?) zoo.sweep(w.zone, mess, by: w.person);
    if (w._toilet case final toilet?) zoo.scrub(toilet, by: w.person);
    w
      .._mess = null
      .._toilet = null;
    final others = _workers.values.where((o) => o != w && o.person.job == w.person.job && !o.atHome);
    final toilet = zoo.lots.where((l) => l.isDirty && !others.any((o) => o._toilet == l)).firstOrNull;
    if (toilet != null && w.zone == Zone.plaza) {
      w
        .._toilet = toilet
        ..head(toilet.index ~/ 2, penLeft(toilet.index) + 40, penTop(toilet.index) + 52);
      return;
    }
    // Toilets are clean before the last one goes home.
    if (zoo.isNight) return toilet == null ? _goHome(w) : _leaveFor(w, Zone.plaza);
    Iterable<Litter> messIn(Zone zone) => zoo.litter[zone]!.where((m) => !others.any((o) => o._mess == m));
    double far(Litter m) => m.row == w.row ? (m.x - w.x).abs() : 200.0 * (m.row - w.row).abs();
    final here = messIn(w.zone).fold<Litter?>(null, (best, m) => best == null || far(m) < far(best) ? m : best);
    if (here != null) {
      w
        .._mess = here
        ..head(here.row, here.x, here.y + 1);
      return;
    }
    // Off to where there is the most to do and nobody else about.
    double need(Zone z) =>
        messIn(z).length + (z == Zone.plaza && zoo.lots.any((l) => l.isDirty) ? 8 : 0) - //
        6.0 * others.where((o) => (o._next ?? o.zone) == z).length;
    final worst = Zone.values.reduce((a, b) => need(b) > need(a) ? b : a);
    if (worst != w.zone && need(worst) >= dirtyFrom - 1) return _leaveFor(w, worst);
    // Nothing urgent: a look round the zone they have not seen for longest.
    _stroll(w);
  }

  /// The shop where [person] works. Colleagues spread over shops of one kind.
  Lot? _shopOf(Employee person) {
    final lots = zoo.lots.where((l) => l.shop == person.job.shop).toList();
    if (lots.isEmpty) return null;
    return lots[zoo.staff.where((p) => p.job == person.job && p.paid).toList().indexOf(person) % lots.length];
  }

  void _sell(Worker w, double dt) {
    final lot = _shopOf(w.person);
    final moved = lot != null && (lot.index ~/ 2 != w.row || (penLeft(lot.index) + 47 - w.x).abs() > 10);
    if (zoo.closingTime || lot == null || lot != w._counter || moved) {
      w._counter?.keepers.remove(w.person);
      w._counter = null;
    }
    if (zoo.closingTime) return _goHome(w);
    if (w.hawking) return _hawk(w, lot);
    if (lot == null) return _stroll(w);
    if (w.zone != Zone.plaza) return _leaveFor(w, Zone.plaza);
    if (w._counter == null) {
      final colleagues = _workers.values.where((o) => o != w && o._counter == lot).length;
      w
        .._counter = lot
        ..head(lot.index ~/ 2, penLeft(lot.index) + 40.0 + (colleagues == 0 ? 0 : 14), penTop(lot.index) + 52);
      return;
    }
    lot.keepers.add(w.person);
    if (!zoo.isOpen || (w._shift -= dt) > 0) return;
    // Out with the tray, unless that leaves customers standing.
    final customers = crowds[Zone.plaza]!.visitors.cast<Shopper>().any((v) => v.lot == lot);
    if (customers && lot.keepers.length == 1 && w._shift > -12) return;
    // Half of the shops stay open meanwhile.
    final sellers = _workers.values.where((o) => o.person.job.shop != null);
    if (sellers.where((o) => o.hawking).length * 2 >= sellers.length) return;
    // To where the people are, or anywhere, so that they are seen all over.
    final busy = Zone.habitats.where((z) => crowds[z]!.visitors.isNotEmpty).toList();
    if (busy.isEmpty) return;
    final next = _random.nextBool() ? w._tour.firstWhere((z) => z != Zone.plaza) : busy[_random.nextInt(busy.length)];
    lot.keepers.remove(w.person);
    w
      .._counter = null
      ..hawking = true
      .._stops = 3;
    _leaveFor(w, next);
  }

  /// Sells something to whoever they pass.
  void _offer(Worker w) {
    final crowd = crowds[w.zone]!;
    final near = crowd.visitors.where((v) => !v.served && v.row == w.row && (v.x - w.x).abs() < 24).firstOrNull;
    if (near == null) return;
    final price = (w.person.job.shop!.sale / 2).ceil();
    near.served = true;
    crowd.pay(near, price);
    zoo.hawk(w.person, price);
  }

  /// Goes round to people who stand about, then back to the shop.
  void _hawk(Worker w, Lot? lot) {
    final crowd = crowds[w.zone]!;
    if (w._stops-- <= 0 || lot == null) {
      w.hawking = false;
      return _leaveFor(w, Zone.plaza);
    }
    final standing = crowd.visitors.where((v) => !v.served && v.route.isEmpty).toList();
    if (standing.isEmpty) return w.wander(_random);
    final v = standing[_random.nextInt(standing.length)];
    w.head(v.row, v.x + (v.x < pageWidth - 20 ? 11 : -11), pathY(v.row));
  }
}
