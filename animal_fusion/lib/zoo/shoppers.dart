import 'dart:math';

import 'crowd.dart';
import 'opinions.dart';
import 'shops.dart';
import 'walker.dart';
import 'zoo.dart';

/// Somebody on the shopping square.
class Shopper extends Visitor {
  Shopper(super.id, super.look, super.taste, this.wishes, {required super.speed, required super.lane});

  /// What they still want, in order.
  final List<ShopKind> wishes;
  final bought = <ShopKind>[];

  /// What they could not find anywhere.
  final missed = <ShopKind>[];

  /// The shop they are at or on their way to; null while they look for one
  /// that is not there.
  Lot? lot;
  ShopKind? goal;

  /// How long they will wait for somebody to serve them.
  double _patience = 0;
  bool _paid = false;
}

/// The people on the shopping square.
class Shoppers extends Crowd {
  Shoppers(Zoo zoo, Random random) : super.base(zoo, Zone.plaza, random);

  Iterable<Lot> get _built => zoo.lots.where((l) => l.shop != null);

  /// Those who come to see the animals also go shopping, and more of them stay
  /// where there is more to see.
  @override
  int get room => min(
      18, min(4 + zoo.filled.length, 3 + 3 * _built.length + _built.fold(0, (sum, l) => sum + l.decor.length) ~/ 2));

  @override
  double get pause => .8 + random.nextDouble();

  @override
  Visitor newcomer(int id) {
    final look = VisitorLook(random), wishes = <ShopKind>{}, many = 2 + random.nextInt(2);
    while (wishes.length < many) {
      // Most know what there is.
      final here = _built.map((l) => l.shop!).toSet().difference(wishes);
      wishes.add(_pick(here.isEmpty || random.nextDouble() < .3 ? ShopKind.values.toSet().difference(wishes) : here));
    }
    return Shopper(id, look, Taste.random(random, const [], child: look.child), wishes.toList(),
        speed: 15 + random.nextDouble() * 8, lane: random.nextBool() ? -5 : 5);
  }

  ShopKind _pick(Iterable<ShopKind> from) {
    var r = random.nextInt(from.fold(0, (sum, k) => sum + k.demand));
    return from.firstWhere((k) => (r -= k.demand) < 0);
  }

  @override
  bool choose(covariant Shopper v) {
    v
      ..lot = null
      ..goal = null
      .._paid = false;
    while (v.wishes.isNotEmpty) {
      final kind = v.wishes.removeAt(0), lots = _built.where((l) => l.shop == kind);
      if (lots.isEmpty) {
        v
          ..goal = kind
          ..wander(random);
        return true;
      }
      for (final lot in lots.where((l) => l.isOpen).toList()..shuffle(random)) {
        final taken = {for (final u in visitors.cast<Shopper>()) if (u != v && u.lot == lot) u.slot};
        final free = [for (var i = 0; i < viewingSpots; i++) if (!taken.contains(i)) i];
        if (free.isEmpty) continue;
        final row = lot.index ~/ 2;
        v
          ..goal = kind
          ..lot = lot
          ..slot = free[random.nextInt(free.length)]
          ..head(row, penLeft(lot.index) + 13.0 + v.slot * 18, pathY(row) - 3 - v.slot % 2);
        return true;
      }
    }
    return false;
  }

  @override
  void arrive(covariant Shopper v) {
    v._patience = 6;
    if (v.lot case final lot?) {
      v.wait = lot.shop?.time ?? 0;
      return;
    }
    final kind = v.goal!;
    v
      ..facing = Facing.front
      ..wait = 2.6
      ..missed.add(kind)
      ..think(kind.icon, Mood.dislike);
    zoo.wish(kind);
  }

  @override
  bool linger(covariant Shopper v, double dt) {
    final lot = v.lot;
    if (lot == null || v._paid) return (v.wait -= dt) <= 0;
    if (lot.shop != v.goal) return true;
    if (!lot.isOpen) return (v._patience -= dt) <= 0;
    if ((v.wait -= dt) > 0) return false;
    v
      .._paid = true
      ..wait = 1.4
      ..bought.add(v.goal!)
      ..think(v.goal!.icon, Mood.love);
    pay(v, v.goal!.sale);
    zoo.sell(lot);
    return false;
  }

  @override
  double litterChance(covariant Shopper v) => v._paid ? v.goal!.litter : .05;
}
