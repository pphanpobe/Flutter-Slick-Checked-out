import 'dart:math';

import 'staff.dart';

/// Size of one zone page in zoo pixels, and where things stand on it.
const pageWidth = 192;
const pageHeight = 300;
const penWidth = 80;
const penHeight = 54;
const _rowHeight = 75;
const rowCount = 4;
const _centre = pageWidth / 2;

int penLeft(int index) => index.isOdd ? 108 : 4;
int penTop(int index) => _rowHeight * (index ~/ 2);

/// Height of the path in front of a row of pens.
double pathY(int row) => penHeight + 19.0 + _rowHeight * row;

/// The row whose path is nearest to [y].
int rowAt(double y) => ((y - pathY(0)) / _rowHeight).round().clamp(0, rowCount - 1);

enum Facing { front, back, left, right }

/// Somebody who gets about on the paths of a zone.
abstract class Walker {
  Walker(this.look, {required this.speed, required this.lane, this.phase = 0});

  final VisitorLook look;
  final double speed;

  /// Side of the central path they keep to.
  final double lane;

  /// Keeps people from walking in step.
  final int phase;

  double x = 0;
  double y = 0;

  /// Row of pens whose path they are on; -1 on the way in from the gate.
  int row = -1;
  final route = <Point<double>>[];
  Facing facing = Facing.back;

  double get _middle => _centre + lane;

  /// Comes in at the gate or at one end of a path.
  void enter(Random random) {
    route.clear();
    if (random.nextDouble() < .45) {
      row = random.nextInt(rowCount);
      x = random.nextBool() ? -8 : pageWidth + 8;
      y = pathY(row);
    } else {
      row = -1;
      x = _middle;
      y = pageHeight + 24;
    }
  }

  /// Plans the way to ([toX], [toY]), a spot on or beside the path of row [to].
  void head(int to, double toX, double toY) {
    route.clear();
    if (row >= 0) route.add(Point(x, pathY(row)));
    if (row != to) {
      if (row >= 0) route.add(Point(_middle, pathY(row)));
      route.add(Point(_middle, pathY(to)));
    }
    row = to;
    route.addAll([Point(toX, pathY(to)), Point(toX, toY)]);
  }

  /// Plans the way to anywhere on the paths.
  void wander(Random random) {
    final to = random.nextInt(rowCount);
    head(to, 14 + random.nextDouble() * (pageWidth - 28), pathY(to) - random.nextInt(3));
  }

  /// Plans the way off the page.
  void headOut(Random random) {
    final path = pathY(max(row, 0));
    route
      ..clear()
      ..add(Point(x, path));
    if (random.nextDouble() < .45) {
      route.add(Point(x < _centre ? -9 : pageWidth + 9, path));
    } else {
      route.addAll([Point(_middle, path), Point(_middle, pageHeight + 24)]);
    }
  }

  /// Walks on for [dt] seconds; returns whether that was the last step.
  bool walk(double dt) {
    final to = route.first, dx = to.x - x, dy = to.y - y, reach = speed * dt;
    if (dx.abs() + dy.abs() <= reach) {
      x = to.x;
      y = to.y;
      route.removeAt(0);
      return route.isEmpty;
    }
    if (dx.abs() > .01) {
      x += dx.sign * min(reach, dx.abs());
      facing = dx > 0 ? Facing.right : Facing.left;
    } else {
      y += dy.sign * min(reach, dy.abs());
      facing = dy > 0 ? Facing.front : Facing.back;
    }
    return false;
  }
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
        balloon = r.nextDouble() < .2 ? r.nextInt(3) : null,
        job = null;

  /// Somebody in the uniform of [job].
  VisitorLook.staff(Job job, Random r) : this.decode(job, [r.nextInt(4), r.nextInt(5), r.nextInt(4), r.nextInt(2)]);

  VisitorLook.decode(Job this.job, List<int> code)
      : skin = code[0] % 4,
        hair = code[1] % 5,
        trousers = code[2] % 4,
        longHair = code[3] == 1,
        shirt = 0,
        child = false,
        hat = null,
        balloon = null;

  final int skin;
  final int hair;
  final int shirt;
  final int trousers;
  final bool child;
  final bool longHair;
  final int? hat;
  final int? balloon;

  /// Whose uniform it is, if it is one.
  final Job? job;

  /// What is personal about somebody in uniform.
  List<int> get code => [skin, hair, trousers, longHair ? 1 : 0];
}
