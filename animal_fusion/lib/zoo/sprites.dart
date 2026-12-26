import 'dart:math';
import 'dart:typed_data';

import 'pixels.dart';

/// Body plans the zoo sprites are built from.
enum Plan { quad, up, bird, swim, low, shell, frog, seal, snake, crab, beetle, moth, ray, ball, seahorse, octopus }

enum Ears { none, round, point, tuft, flop, side, long, big, fluff, huge }

enum Tail { none, thin, tuft, long, bush, plume, puff, flat, train, stream }

enum Horns { none, cow, bull, gazelle, ibex, antler, rhino, knob, tri, tusk, spear, palm }

enum Beak { none, small, hook, flat, long, pouch, big }

enum Marks { none, stripes, spots, patches, saddle, bands, rump }

/// Colours of the body.
class Coat {
  const Coat(this.color, {this.belly, this.marks = Marks.none, this.mark = 0xFF3A3248, this.legs, this.foot, this.band});

  final int color;
  final int? belly;
  final Marks marks;
  final int mark;
  final int? legs;
  final int? foot;

  /// Dark shoulders, as on a panda.
  final int? band;
}

/// Proportions of the body.
class Build {
  const Build({this.size = 1, this.leg = 5, this.thick = 3, this.neck = 0, this.head = 4.4, this.drop = 0});

  final double size;
  final int leg;
  final int thick;
  final int neck;
  final double head;

  /// How far the head hangs below the back.
  final double drop;
}

class Face {
  const Face({
    this.color,
    this.ears = Ears.none,
    this.ear,
    this.inner = 0xFFF2B0A0,
    this.snout,
    this.nose = _eye,
    this.long = 2.6,
    this.deep = 2,
    this.beak = Beak.none,
    this.bill = 0xFFF7B52C,
    this.tip = 0xFFE4502E,
    this.mask,
    this.disc,
    this.cheek,
    this.brow,
    this.trunk = false,
    this.tusk = false,
  });

  final int? color;
  final Ears ears;
  final int? ear;
  final int inner;
  final int? snout;
  final int nose;
  final double long;
  final double deep;
  final Beak beak;
  final int bill;
  final int tip;

  /// Dark patches around the eyes.
  final int? mask;

  /// Pale disc around the eye.
  final int? disc;
  final int? cheek;

  /// Stripes on the forehead.
  final int? brow;
  final bool trunk;
  final bool tusk;
}

/// Everything stuck onto the body. A hybrid collects these from both parents.
class Parts {
  const Parts({
    this.tail = Tail.none,
    this.tailTip,
    this.tailRing,
    this.mane,
    this.crest,
    this.horns = Horns.none,
    this.horn = 0xFFF3EAD2,
    this.comb,
    this.wing,
    this.wingMark,
    this.moth = false,
    this.fan,
    this.collar,
    this.shell,
    this.fin,
    this.sail,
    this.cap,
    this.quills,
    this.gills,
    this.claws,
    this.hump,
    this.hood,
  });

  final Tail tail;
  final int? tailTip;
  final int? tailRing;
  final int? mane;

  /// Hair along the neck.
  final int? crest;
  final Horns horns;
  final int horn;
  final int? comb;
  final int? wing;
  final int? wingMark;

  /// Wings of a butterfly rather than a bird.
  final bool moth;

  /// Tail feathers.
  final int? fan;
  final int? collar;
  final int? shell;
  final int? fin;

  /// A tall fin like that of a sailfish.
  final int? sail;

  /// Bare patch on the crown.
  final int? cap;
  final int? quills;
  final int? gills;
  final int? claws;
  final int? hump;
  final int? hood;

  /// These parts plus whatever [other] has.
  Parts and(Parts other) => Parts(
        tail: other.tail == Tail.none || tail == Tail.none ? tail : other.tail,
        tailTip: other.tail == Tail.none ? tailTip : other.tailTip,
        tailRing: other.tail == Tail.none ? tailRing : other.tailRing,
        mane: other.mane ?? mane,
        crest: other.crest ?? crest,
        horns: other.horns == Horns.none ? horns : other.horns,
        horn: other.horns == Horns.none ? horn : other.horn,
        comb: other.comb ?? comb,
        wing: other.wing ?? wing,
        wingMark: other.wing == null ? wingMark : other.wingMark,
        moth: other.wing == null ? moth : other.moth,
        fan: other.fan ?? fan,
        collar: other.collar ?? collar,
        shell: other.shell ?? shell,
        fin: other.fin ?? fin,
        sail: other.sail ?? sail,
        cap: other.cap ?? cap,
        quills: other.quills ?? quills,
        gills: other.gills ?? gills,
        claws: other.claws ?? claws,
        hump: other.hump ?? hump,
        hood: other.hood ?? hood,
      );
}

/// How an animal looks as a zoo sprite.
class Look {
  const Look(this.plan, this.coat, {this.build = const Build(), this.face = const Face(), this.parts = const Parts()});

  /// The body, face and size of [shape] wearing the coat and parts of [coat].
  factory Look.fuse(Look shape, Look other) {
    final a = shape.coat, b = other.coat, f = shape.face;
    final feathered = other.plan == Plan.bird || other.parts.moth;
    var add = other.parts;
    if (feathered && add.wing == null) {
      add = add.and(Parts(wing: b.color, wingMark: mix(other.face.color ?? b.color, 0xFFFFFFFF, .35)));
    }
    if (other.swims && add.sail == null && add.quills == null) add = add.and(Parts(fin: mix(b.color, ink, .2)));
    // A shell nobody replaced takes on some of the new colour.
    if (shape.plan == Plan.shell && add.shell == null) add = add.and(Parts(shell: mix(shape.parts.shell!, b.color, .55)));
    // Wings already say "bird", so the body keeps some of its own colour.
    final wingsOnly = feathered && shape.plan != Plan.bird;
    final color = wingsOnly ? mix(a.color, b.color, other.parts.moth ? .15 : .45) : b.color;
    return Look(
      shape.plan,
      Coat(color,
          belly: b.belly ?? (wingsOnly ? a.belly : null),
          marks: b.marks,
          mark: b.mark,
          legs: b.legs,
          foot: b.foot ?? a.foot,
          band: b.band),
      build: shape.build,
      face: Face(
        color: shape.plan == Plan.up ? f.color : f.color ?? mix(a.color, b.color, .15),
        ears: f.ears == Ears.none && f.beak == Beak.none ? other.face.ears : f.ears,
        ear: f.ears == Ears.none ? other.face.ear : f.ear,
        inner: f.inner,
        snout: f.snout ?? (shape.plan == Plan.up ? null : mix(a.color, 0xFFFFFFFF, .45)),
        nose: f.nose,
        long: f.long,
        deep: f.deep,
        beak: f.beak,
        bill: f.bill,
        tip: f.tip,
        mask: f.mask ?? other.face.mask,
        disc: f.disc,
        cheek: f.cheek ?? other.face.cheek,
        brow: other.face.brow ?? f.brow,
        trunk: f.trunk,
        tusk: f.tusk || other.face.tusk,
      ),
      parts: shape.parts.and(add),
    );
  }

  final Plan plan;
  final Coat coat;
  final Build build;
  final Face face;
  final Parts parts;

  bool get swims => const {Plan.swim, Plan.ray, Plan.ball, Plan.seahorse}.contains(plan);
}

const spriteWidth = 40;
const spriteHeight = 36;

const _eye = 0xFF2C1F3D;
const _white = 0xFFFFFFFF;

/// Draws [look] facing left with its feet on the last rows. Frame 0 stands,
/// 1 and 2 are the two steps of a walk.
Pix drawSprite(Look look, [int frame = 0]) => (_Sketch(look, frame)..draw()).finish();

typedef _Paint = int? Function(int x, int y, double u, double v);

class _Sketch {
  _Sketch(this.o, this.step);

  static const w = spriteWidth, h = spriteHeight, floor = spriteHeight - 2;

  final Look o;
  final int step;
  final _color = Uint32List(w * h);
  final _tone = Int8List(w * h);

  int get c => o.coat.color;
  Parts get p => o.parts;
  late final int belly = o.coat.belly ?? mix(c, _white, .5);
  late final int dark = mix(c, 0xFF2A1838, .3);
  late final int headColor = o.face.color ?? c;

  void dot(num x, num y, int c, [int tone = 0]) {
    final a = x.round(), b = y.round();
    if (a < 1 || b < 1 || a >= w - 1 || b >= h - 1) return;
    _color[b * w + a] = c;
    _tone[b * w + a] = tone;
  }

  void rect(num x, num y, num width, num height, int c, [int tone = 0]) {
    for (var j = 0; j < height; j++) {
      for (var i = 0; i < width; i++) {
        dot(x + i, y + j, c, tone);
      }
    }
  }

  void blob(num cx, num cy, num rx, num ry, int c, [_Paint? paint]) {
    for (var y = (cy - ry).ceil(); y <= cy + ry; y++) {
      for (var x = (cx - rx).ceil(); x <= cx + rx; x++) {
        final u = (x - cx) / rx, v = (y - cy) / ry;
        if (u * u + v * v > 1.02) continue;
        final light = v + u * .35;
        dot(x, y, paint?.call(x, y, u, v) ?? c, light < -.55 ? 1 : (light > .5 ? -1 : 0));
      }
    }
  }

  int? coat(int x, int y, double u, double v) => switch (o.coat.marks) {
        Marks.stripes when (x + (v > 0 ? 1 : 0)) % 4 == 0 && v < .55 => o.coat.mark,
        Marks.spots when (x + (y ~/ 3) * 2) % 4 < 2 && y % 3 < 2 && v < .7 => o.coat.mark,
        Marks.patches when (u > -.75 && u < -.05 && v < .3) || (u > .4 && v < -.1) => o.coat.mark,
        Marks.saddle when v < -.05 && u > -.7 => o.coat.mark,
        Marks.bands when (x + 3) % 9 < 3 && v < .75 => o.coat.mark,
        Marks.rump when u > .3 && y.isEven => o.coat.mark,
        _ => v > .5 && o.coat.belly != null ? belly : null,
      };

  void draw() {
    switch (o.plan) {
      case Plan.quad:
        _quad();
      case Plan.up:
        _up();
      case Plan.bird:
        _bird();
      case Plan.swim:
        _swim();
      case Plan.low:
        _low();
      case Plan.shell:
        _shell();
      case Plan.frog:
        _frog();
      case Plan.seal:
        _seal();
      case Plan.snake:
        _snake();
      case Plan.crab:
        _crab();
      case Plan.beetle:
        _beetle();
      case Plan.moth:
        _moth();
      case Plan.ray:
        _ray();
      case Plan.ball:
        _ball();
      case Plan.seahorse:
        _seahorse();
      case Plan.octopus:
        _octopus();
    }
  }

  /// Adds the outline and turns tones into colours.
  Pix finish() {
    final pix = Pix(w, h);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        if (_color[i] == 0) continue;
        final edge = mix(_color[i], 0xFF2A1838, .74);
        for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          if (_color[i + b * w + a] == 0 && pix.isEmptyAt(x + a, y + b)) pix.dot(edge, x + a, y + b);
        }
      }
    }
    for (var i = 0; i < _color.length; i++) {
      if (_color[i] == 0) continue;
      final tone = _tone[i];
      pix.dot(
          tone > 0 ? mix(_color[i], 0xFFFFF4CC, .32) : (tone < 0 ? mix(_color[i], 0xFF4A3478, .26) : _color[i] | 0xFF000000),
          i % w,
          i ~/ w);
    }
    return pix;
  }

  // ---- parts shared by the body plans ----

  void _ears(num x, num y, double r) {
    final e = o.face.ear ?? headColor;
    switch (o.face.ears) {
      case Ears.none:
        break;
      case Ears.round:
        blob(x - r + 1.5, y - r + .3, 1.6, 1.6, e);
        blob(x + r - .5, y - r + .3, 1.8, 1.8, e);
      case Ears.point || Ears.tuft:
        for (final q in [x - r + 1, x + r - 2]) {
          for (var j = 0; j < 5; j++) {
            rect(q - (j > 2 ? 1 : 0), y - r - 3 + j, j > 2 ? 4 : (j > 0 ? 3 : 2), 1, e, j < 2 ? 1 : 0);
          }
          if (o.face.ears == Ears.tuft) rect(q + .5, y - r - 5, 1, 3, _eye);
        }
        rect(x + r - 1, y - r - 1, 1, 2, o.face.inner);
      case Ears.flop:
        blob(x + r - .4, y + .6, 2, 3.6, e);
        blob(x - r + 1.2, y - 1.6, 1.5, 2.4, e);
      case Ears.side:
        rect(x + r - 1, y - r + 1, 4, 2, e);
        rect(x - r - 2, y - r + 1, 2, 2, e);
      case Ears.long:
        for (final q in [x - 3, x + 1]) {
          rect(q, y - r - 6, 2, 8, e);
          rect(q + 1, y - r - 5, 1, 5, o.face.inner);
        }
      case Ears.big:
        break; // drawn behind the head
      case Ears.fluff:
        blob(x - r, y - r + 1.5, 2.6, 2.6, e);
        blob(x + r, y - r + 1.5, 3, 3, e);
        blob(x + r, y - r + 2, 1.4, 1.4, o.face.inner);
      case Ears.huge:
        for (final (q, side) in [(x - r + 1, -1), (x + r - 2, 1)]) {
          for (var j = 0; j < 9; j++) {
            final wide = j < 2 ? 2 : (j < 7 ? 4 : 3), left = q + side * (8 - j) * .55 - (side < 0 ? 1 : 0);
            rect(left, y - r - 7 + j, wide, 1, e, j < 3 ? 1 : 0);
            if (j > 1 && j < 8) rect(left + 1, y - r - 7 + j, 2, 1, o.face.inner);
          }
        }
    }
  }

  void _horns(num x, num y, double r) {
    final k = p.horn;
    switch (p.horns) {
      case Horns.none:
        break;
      case Horns.cow:
        rect(x - r + 2, y - r - 2, 1, 2, k, 1);
        rect(x + r - 2, y - r - 2, 1, 2, k, 1);
      case Horns.bull:
        rect(x + r - 2, y - r - 1, 4, 2, k);
        rect(x + r + 1, y - r - 4, 2, 4, k, 1);
        rect(x - r - 1, y - r - 1, 3, 2, k);
        rect(x - r - 2, y - r - 4, 2, 4, k, 1);
      case Horns.gazelle:
        for (var i = 0; i < 9; i++) {
          final bend = i < 4 ? i * .6 : 2.4 - (i - 4) * .2;
          rect(x + 1 + bend, y - r - i, 1, 1, k, i % 2);
          rect(x - 2 + bend, y - r - i, 1, 1, k, i % 2);
        }
      case Horns.ibex:
        for (var i = 0; i < 11; i++) {
          final a = i / 10 * pi;
          rect(x + 4 - cos(a) * 4, y - r - sin(a) * 5.5, 2, 2, k, i % 3 == 0 ? -1 : 0);
        }
      case Horns.antler:
        for (final q in [x - 2, x + 3]) {
          rect(q, y - r - 6, 1, 6, k);
          rect(q - 2, y - r - 5, 2, 1, k);
          rect(q - 2, y - r - 7, 1, 2, k);
          rect(q + 1, y - r - 3, 2, 1, k);
        }
      case Horns.rhino:
        rect(x - r - 2, y - 3, 2, 4, k, 1);
        rect(x - r - 3, y - 5, 2, 3, k, 1);
      case Horns.knob:
        for (final q in [x - 1, x + 2]) {
          rect(q, y - r - 3, 1, 3, headColor);
          rect(q, y - r - 4, 1, 1, _eye);
        }
      case Horns.tri:
        for (var i = 0; i < 6; i++) {
          rect(x - 1 - i, y - r + 2 - i, 2, 1, k, 1);
        }
        rect(x - r - 2, y - 1, 1, 3, k, 1);
      case Horns.tusk:
        for (var i = 0; i < 11; i++) {
          rect(x - r + 1 - i * .8, y - 1 - i * .85, 2, 1, i.isEven ? k : mix(k, 0xFF8A7460, .4), 1);
        }
      case Horns.spear:
        for (var i = 0; i < 12; i++) {
          rect(x + 2 + i * .55, y - r + 1 - i, i > 9 ? 1 : 2, 1, k, i % 3 == 0 ? 1 : 0);
          rect(x - 1 + i * .5, y - r + 1 - i, 1, 1, k, -1);
        }
      case Horns.palm:
        for (final side in [-1, 1]) {
          final q = x + (side < 0 ? -1 : 2);
          rect(q + (side < 0 ? -2 : 0), y - r - 1, 3, 2, k);
          blob(q + side * 4.4, y - r - 3.4, 3.4, 2.4, k);
          for (final i in [1.6, 4, 6.4]) {
            rect(q + side * i, y - r - 7.4, 1, 3, k, 1);
          }
          rect(q + side * 7.4, y - r - 4, 1, 1, k, 1);
        }
    }
  }

  void _headBack(num x, num y, double r) {
    if (p.hood != null) blob(x + 1, y + 2, r + 2.6, r + 2.6, p.hood!);
    if (p.horns == Horns.tri) blob(x + 2.5, y - 1, r + 2.4, r + 2.8, mix(c, p.horn, .3), (a, b, u, v) => u * u + v * v > .7 && (a + b) % 3 == 0 ? _white : null);
    if (p.mane != null) blob(x + 1.5, y + .5, r + 3, r + 3, p.mane!);
    if (p.gills != null) {
      for (final (dx, dy) in const [(0, -3), (1, 0), (0, 3)]) {
        rect(x + r - 1, y + dy, 5 - dx * -1, 1, p.gills!);
        rect(x + r + 3 + dx, y + dy - 1, 1, 3, p.gills!, 1);
      }
      rect(x - 2, y - r - 3, 1, 3, p.gills!);
      rect(x - 3, y - r - 3, 3, 1, p.gills!, 1);
    }
    if (o.face.ears == Ears.big) {
      final e = o.face.ear ?? mix(headColor, 0xFF5A4A80, .18);
      blob(x + r + .5, y - .5, 3.6, 4.5, e);
      blob(x + r + .5, y, 1.8, 2.7, o.face.inner);
    }
  }

  void _beak(num x, num y, double r) {
    final f = o.face, b = f.bill;
    switch (f.beak) {
      case Beak.none:
        break;
      case Beak.small:
        rect(x - r - 3, y + 1, 4, 2, b);
        rect(x - r - 3, y + 1, 4, 1, b, 1);
      case Beak.hook:
        rect(x - r - 3, y, 5, 2, b, 1);
        rect(x - r - 3, y + 2, 2, 2, b, -1);
      case Beak.flat:
        rect(x - r - 5, y + 1, 7, 3, b);
        rect(x - r - 5, y + 1, 7, 1, b, 1);
      case Beak.long:
        rect(x - r - 7, y + 1, 9, 1, b);
      case Beak.pouch:
        rect(x - r - 8, y, 10, 2, b, 1);
        blob(x - r - 2.5, y + 3, 5, 3, f.tip);
      case Beak.big:
        rect(x - r - 6, y - 1, 8, 4, b);
        rect(x - r - 6, y - 1, 8, 1, b, 1);
        rect(x - r - 7, y, 1, 4, f.tip);
        rect(x - r - 6, y + 2, 2, 2, f.tip);
    }
  }

  void _face(num x, num y, double r) {
    final f = o.face;
    _headBack(x, y, r);
    blob(x, y, r + .4, r, headColor, f.brow == null ? null : (a, b, u, v) => v < -.35 && a % 3 == 0 ? f.brow : null);
    _ears(x, y, r);
    if (p.horns != Horns.rhino) _horns(x, y, r);
    if (p.comb != null) {
      rect(x - 2, y - r - 2, 2, 3, p.comb!);
      rect(x + 1, y - r - 2, 2, 3, p.comb!);
      rect(x - r, y + 3, 2, 3, p.comb!);
    }
    if (p.cap != null) rect(x - 2.4, y - r - .4, 5, 2, p.cap!);
    if (f.trunk) {
      for (var j = 0; j < 11; j++) {
        rect(x - r - 1 - (j > 8 ? 1 : 0), y + j, 3, 1, headColor, j % 3 == 0 ? -1 : 0);
      }
      rect(x - r + 2, y + 4, 1, 3, 0xFFFFF8E6, 1);
    } else if (f.beak != Beak.none) {
      _beak(x, y, r);
    } else {
      blob(x - r + 4 - f.long, y + 1.8, f.long, f.deep, f.snout ?? mix(headColor, _white, .45));
      rect(x - r + 3 - f.long * 1.55, y + 1, 2, 1, f.nose);
      if (f.tusk) {
        rect(x - r + 2 - f.long, y + 1, 1, 3, _white, 1);
        rect(x - r + 1 - f.long, y + 1, 1, 1, _white, 1);
      }
    }
    if (p.horns == Horns.rhino) _horns(x, y, r);
    if (f.disc != null) blob(x, y, 2.4, 2.4, f.disc!);
    if (f.mask != null) {
      rect(x - 2, y - 1, 2, 3, f.mask!, -1);
      rect(x + 2, y - 1, 2, 3, f.mask!, -1);
      dot(x - 1, y, _white);
      dot(x + 2, y, _white);
    } else {
      rect(x - 1, y - 1, 1, 2, _eye);
      if (f.beak == Beak.none && !f.trunk) rect(x + 2, y - 1, 1, 2, _eye);
    }
    if (f.cheek != null) rect(x + 1, y + 2, 2, 1, f.cheek!);
  }

  void _wing(num x, num y) {
    final a = p.wing, b = p.wingMark ?? _white;
    if (a == null) return;
    if (p.moth) {
      blob(x + 2, y - 5, 5, 6, a);
      blob(x + 3, y - 5, 2.6, 3.4, b);
      blob(x + 5, y + 1, 3.6, 3.4, a);
      blob(x + 5, y + 1, 1.7, 1.7, b);
      return;
    }
    blob(x + 2, y - 2, 5, 3.6, a);
    for (var i = 0; i < 3; i++) {
      rect(x + 3 + i * 2, y - 3 + i, 3, 1, b);
    }
    blob(x + 6, y - 5, 2.6, 2.6, a);
  }

  /// Things that grow on a back whose top is at [y].
  void _back(num x, num y, double rx) {
    if (p.hump != null) blob(x + 1, y, rx * .5, 4.4, p.hump!);
    if (p.shell != null && o.plan != Plan.shell) {
      final s = p.shell!;
      blob(x + 1, y + 2, rx * .82, 4.6, s, (a, b, u, v) => a % 5 == 0 || b % 4 == 0 ? mix(s, 0xFF2A1838, .3) : null);
    }
    if (p.fin != null) {
      for (var j = 0; j < 6; j++) {
        rect(x + j * .7, y - 5 + j, 2 + j * .7, 1, p.fin!, j < 3 ? 1 : 0);
      }
    }
    if (p.sail != null) {
      final s = p.sail!, ray = mix(s, 0xFF2A1838, .28);
      for (var i = 0; i < 15; i++) {
        final u = i / 14, tall = 4 + sin(u * 2.5 + .1) * 8 + (i > 11 ? 2 : 0), foot = y + 2 + (u - .4).abs() * 3;
        for (var j = 0; j < tall; j++) {
          dot(x - rx * .75 + i * rx * .12, foot - j, i % 3 == 0 ? ray : s, j > tall - 2 ? 1 : 0);
          dot(x - rx * .75 + i * rx * .12 + .6, foot - j, i % 3 == 0 ? ray : s, j > tall - 2 ? 1 : 0);
        }
      }
    }
    if (p.quills != null) {
      for (var i = 0; i < 8; i++) {
        final lean = (i - 1) * .55;
        for (var j = 0; j < 6; j++) {
          rect(x - rx * .7 + i * rx * .24 + j * lean * .28, y + 3 - j, 1, 1, j > 3 ? _white : p.quills!, 0);
        }
      }
    }
    _wing(x - 1, y + 3);
  }

  void _tail(num x, num y) {
    final tip = p.tailTip;
    switch (p.tail) {
      case Tail.none:
        break;
      case Tail.thin:
        for (var i = 0; i < 6; i++) {
          rect(x - (i < 2 ? 1 - i : 0), y - 1 + i, 1, 1, i > 4 ? tip ?? _eye : c, -1);
        }
      case Tail.tuft:
        for (var i = 0; i < 6; i++) {
          rect(x - 1 + i * .6, y - 2 + i * .9, 1, 2, c);
        }
        blob(x + 3, y + 4, 1.8, 2.4, tip ?? _eye);
      case Tail.long:
        for (var i = 0; i < 9; i++) {
          rect(x - 1 + min(i, 4) * .9, y - 1 - i, 2, 2, p.tailRing != null && i % 3 == 2 ? p.tailRing! : (i > 6 ? tip ?? c : c));
        }
      case Tail.bush:
        blob(x + 2, y - 1, 3.8, 2.8, p.tailRing ?? c, (a, b, u, v) => p.tailRing != null && a % 3 == 0 ? tip : null);
        blob(x + 4.6, y - 2.2, 1.8, 1.8, tip ?? _white);
      case Tail.plume:
        blob(x + 1.5, y - 2, 2.6, 4, tip ?? c);
        blob(x + 1.5, y - 7.5, 3.6, 4.4, tip ?? c, (a, b, u, v) => u.abs() < .3 ? p.tailRing : null);
      case Tail.puff:
        blob(x + 1, y - 3, 2.6, 2.6, tip ?? c);
      case Tail.flat:
        blob(x + 3.4, y + 3, 4, 2.2, tip ?? c, (a, b, u, v) => (a + b) % 3 == 0 ? mix(tip ?? c, ink, .35) : null);
      case Tail.train:
        break; // drawn behind the body
      case Tail.stream:
        for (var i = 0; i < 15; i++) {
          final drop = min(i * .75, floor - 3 - y);
          rect(x - 3 + i * .95, y - 1 + drop, 2, i > 11 ? 1 : 2, i > 9 ? tip ?? c : c, i.isEven ? 1 : 0);
          if (i < 12) rect(x - 3 + i * .8, y + 2 + min(drop, floor - 5 - y), 2, 1, tip ?? c);
        }
    }
  }

  void _train(num x, num y) {
    if (p.tail != Tail.train) return;
    final t = p.tailTip ?? c;
    blob(x, y, 13, 14, t, (a, b, u, v) => sqrt(u * u + v * v) > .88 ? mix(t, _white, .35) : null);
    for (final (reach, count) in const [(10.5, 13), (6.5, 8)]) {
      for (var i = 0; i < count; i++) {
        final a = 2 * pi * i / count;
        rect(x + cos(a) * reach - .5, y + sin(a) * reach - .5, 2, 2, 0xFFFFD75E);
        dot(x + cos(a) * reach, y + sin(a) * reach, 0xFF2F5FD0);
      }
    }
  }

  void _claws(num x, num y) {
    if (p.claws == null) return;
    final up = step == 1 ? 1 : 0;
    blob(x, y - up, 3.4, 3, p.claws!);
    rect(x - 2, y - 3 - up, 1, 3, ink);
    dot(x - 1, y - 1 - up, ink);
  }

  // ---- body plans ----

  void _leg(num x, bool far, bool lifted) {
    final b = o.build, up = lifted ? 1 : 0;
    rect(x, floor - b.leg - up, b.thick, b.leg, o.coat.legs ?? c, far ? -1 : 0);
    for (var y = 0; o.coat.marks == Marks.rump && y < b.leg - 2; y += 2) {
      rect(x, floor - b.leg - up + y, b.thick, 1, y < b.leg / 2 ? mix(o.coat.legs ?? c, c, .85) : o.coat.mark, far ? -1 : 0);
    }
    if (o.coat.foot != null && !far) rect(x, floor - 1 - up, b.thick, 1, o.coat.foot!);
  }

  void _quad() {
    final b = o.build, rx = b.size * 8.5, ry = b.size * 5.2, cy = floor - b.leg - ry + 2;
    const cx = 20;
    final hx = cx - rx - .5 - (b.neck > 0 ? 1 : 0), hy = cy - ry + b.drop - b.neck;
    _train(cx + 3, cy - 4);
    _tail(cx + rx, cy);
    if (p.fan != null) {
      for (var i = 0; i < 4; i++) {
        rect(cx + rx - 2 + i, cy - 3 + i, 4, 2, p.fan!);
      }
    }
    _leg(cx - rx + 4, true, step == 2);
    _leg(cx + rx - 6, true, step == 1);
    blob(cx, cy, rx, ry, c, coat);
    if (o.coat.band != null) {
      for (var y = -ry; y < ry; y++) {
        rect(cx - rx + 2, cy + y, 4, 1, o.coat.band!);
      }
    }
    _leg(cx - rx + 1.4, false, step == 1);
    _leg(cx + rx - 4, false, step == 2);
    _back(cx, cy - ry, rx);
    for (var j = 0; b.neck > 0 && j < b.neck + 5; j++) {
      for (var i = 0; i < 5; i++) {
        final mark = switch (o.coat.marks) {
          Marks.stripes => j % 3 == 0,
          Marks.spots => j % 4 < 2 && (i + j) % 4 < 2,
          _ => false,
        };
        dot(hx - 1 + i + (j > b.neck ? 1 : 0), hy + j, mark ? o.coat.mark : c, i > 3 ? -1 : 0);
      }
    }
    if (p.crest != null) {
      for (var j = 0; j < 7; j++) {
        rect(hx + 3 + j * .7, hy - 4 + j, 3, 2, p.crest!);
      }
    }
    _face(hx.round(), hy.round(), b.head);
    if (p.collar != null) rect(hx, hy + b.head, 5, 2, p.collar!);
    _claws(hx - 3, hy + 11);
  }

  void _up() {
    final b = o.build, rx = b.size * 6, ry = b.size * 8, cy = floor - ry - 1;
    const cx = 19;
    _train(cx + 1, cy - 1);
    if (p.fan != null) rect(cx + rx - 1, cy + ry - 5, 5, 3, p.fan!);
    if (p.tail == Tail.plume || p.tail == Tail.long || p.tail == Tail.bush || p.tail == Tail.flat) {
      _tail(cx + rx, cy + 3);
    } else if (p.tail == Tail.tuft) {
      for (var i = 0; i < 9; i++) {
        rect(cx + 3 + i, floor - 3 + (i > 5 ? 0 : 5 - i) * -.6, 3, 3, c);
      }
    } else if (p.tail != Tail.none && p.tail != Tail.train) {
      blob(cx + rx, floor - 4, 2.4, 2.4, p.tailTip ?? c);
    }
    for (final (q, up) in [(-5, step == 1), (1, step == 2)]) {
      rect(cx + q, floor - 2 - (up ? 1 : 0), 4, 2, o.coat.foot ?? c);
    }
    blob(cx, cy, rx, ry, c, coat);
    blob(cx - 1.5, cy + 1.5, rx - 2.2, ry - 2.4, belly);
    _back(cx + 2, cy - 3, rx);
    rect(cx + 3, cy - 3, 3, 7, o.coat.legs ?? c, -1);
    rect(cx + 3, cy + 3, 2, 2, o.coat.legs ?? c, -1);
    if (p.collar != null) rect(cx - 5, cy - 4, 7, 2, p.collar!);
    _face(cx - 1, (cy - ry + 1).round(), b.head);
    _claws(cx - 9, cy + 1);
  }

  void _bird() {
    final b = o.build, rx = b.size * 7, ry = b.size * 4.8, cy = floor - b.leg - 3;
    const cx = 20;
    final foot = o.coat.foot ?? 0xFFF0982C, fat = b.thick > 3 ? 1 : 0;
    _train(cx + 4, cy - 6);
    for (final (q, up) in [(-1, step == 1), (3, step == 2)]) {
      final u = up ? 1 : 0;
      rect(cx + q, floor - b.leg - u, 1 + fat, b.leg, foot);
      rect(cx + q - 1, floor - 1 - u, 3 + fat, 1, foot);
    }
    if (p.fan != null) {
      for (var i = 0; i < 4; i++) {
        rect(cx + rx - 2 + i, cy - 1 + i, 4, 2, p.fan!);
      }
    }
    if (p.tail != Tail.train) _tail(cx + rx, cy);
    blob(cx, cy, rx, ry, c, coat);
    if (p.wing != null) {
      _wing(cx, cy);
      _back0(cx, cy - ry, rx);
    } else {
      blob(cx + 2, cy - .5, rx * .66, ry * .62, mix(c, _white, .18));
      rect(cx + 3, cy + 1, 4, 1, mix(c, 0xFF5A2A60, .35));
      _back0(cx, cy - ry, rx);
    }
    if (b.neck > 0) {
      for (var i = 0; i < b.neck; i++) {
        rect(cx - rx + (i > b.neck - 4 || i < 3 ? 0 : -1), cy - 2 - i, 3, 1, o.face.ear ?? c, i % 2 == 0 ? 1 : 0);
      }
    }
    _face((cx - rx).round() + (b.neck > 0 ? 1 : 0), (cy - ry - 1 - b.neck - b.drop).round(), b.head);
    if (p.crest != null) {
      final x = (cx - rx).round(), y = (cy - ry - 1 - b.neck - b.drop).round();
      for (var i = 0; i < 4; i++) {
        rect(x + i * 1.2, y - b.head - 4 + i, 1.5, 4, p.crest!, i.isEven ? 1 : 0);
      }
    }
    if (p.collar != null) rect(cx - rx - 1, cy - ry * .4, 4, 2, p.collar!);
    _claws(cx - 9, cy + 4);
  }

  /// [_back] without the wings.
  void _back0(num x, num y, double rx) {
    if (p.shell == null && p.fin == null && p.sail == null && p.quills == null && p.hump == null) return;
    final sketch = _Sketch(
        Look(o.plan, o.coat, parts: Parts(shell: p.shell, fin: p.fin, sail: p.sail, quills: p.quills, hump: p.hump)), step);
    sketch._back(x, y, rx);
    for (var i = 0; i < _color.length; i++) {
      if (sketch._color[i] == 0) continue;
      _color[i] = sketch._color[i];
      _tone[i] = sketch._tone[i];
    }
  }

  void _swim() {
    final flick = step > 0 ? 2 : 0;
    final fin = p.fan ?? c;
    _train(26, floor - 12);
    for (var x = 0; x < 26; x++) {
      final u = x / 25;
      final y = floor - 9 - o.build.drop * .8 - sin(u * 2.6 + .35) * (7 - o.build.drop) - (step > 0 && u > .7 ? 1 : 0);
      final r = u < .12 ? 1.2 : (u < .75 ? 1.6 + sin((u - .05) * 3.3) * 3.4 : 1.5);
      for (var j = -r.round(); j <= r.round(); j++) {
        final mark = j > r * .35 ? belly : coat(4 + x, (y + j).round(), u * 2 - 1, -.2) ?? c;
        dot(4 + x, y + j, mark, j < -r * .4 ? 1 : (j > r * .7 ? -1 : 0));
      }
    }
    for (var j = 0; j < 5; j++) {
      rect(17 + j * .8, floor - 22 + j, 2 + j * .6, 1, fin, -1);
    }
    rect(14, floor - 10, 3, 3, fin, -1);
    rect(15, floor - 8, 3, 2, fin, -1);
    rect(28, floor - 10 - flick, 3, 2, fin);
    rect(30, floor - 12 - flick, 2, 3, fin);
    rect(29, floor - 7 - flick, 3, 2, fin, -1);
    if (p.fan != null) {
      blob(32, floor - 11 - flick, 3, 4, fin);
      blob(32, floor - 5 - flick, 3, 3, fin);
    }
    _back(19, floor - 17, 6);
    if (p.mane != null) blob(12, floor - 12, 2.6, 5, p.mane!);
    _headBits(9, floor - 13, 3);
    rect(9, floor - 14, 1, 2, _eye);
    if (o.face.disc != null) rect(11, floor - 15, 3, 2, o.face.disc!);
    _claws(9, floor - 5);
  }

  /// Ears, horns and beak for plans that draw their own head.
  void _headBits(num x, num y, double r) {
    if (p.gills != null) {
      for (var i = 0; i < 3; i++) {
        rect(x + 2 + i * 1.4, y - r - 4 + i * 2.4, 4, 1, p.gills!);
        rect(x + 5 + i * 1.4, y - r - 5 + i * 2.4, 2, 3, p.gills!, 1);
      }
    }
    _ears(x, y, r);
    _horns(x, y, r);
    if (p.comb != null) rect(x - 1, y - r - 2, 3, 3, p.comb!);
    if (p.cap != null) rect(x - 1.6, y - r - .4, 4, 2, p.cap!);
    _beak(x, y, r);
    if (o.face.mask != null) rect(x - 1, y - 2, 3, 3, o.face.mask!, -1);
  }

  void _low() {
    const y = floor - 5;
    _train(24, y - 6);
    if (p.tail == Tail.none || p.tail == Tail.thin || p.tail == Tail.train || p.tail == Tail.tuft) {
      for (var i = 0; i < 10; i++) {
        rect(24 + i, y - 1 + i * .35, 2, 4 - i * .35, c, i.isEven ? -1 : 0);
      }
      if (p.tail == Tail.tuft) blob(34, y + 3, 2, 2, p.tailTip ?? _eye);
    } else {
      _tail(26, y);
    }
    for (final (x, far, up) in [(12, true, step == 2), (23, true, step == 1), (10, false, step == 1), (21, false, step == 2)]) {
      rect(x, floor - 3 - (up ? 1 : 0), 3, 3, o.coat.legs ?? c, far ? -1 : 0);
    }
    blob(18, y, 8.5, 3.6, c, (a, b, u, v) => v > .4 ? belly : coat(a, b, u, v));
    if (p.shell == null && p.wing == null) {
      for (var i = 12; i < 27; i += 3) {
        rect(i, y - 5, 2, 2, p.crest ?? dark);
      }
    }
    _back(18, y - 3, 7);
    if (p.mane != null) blob(12.5, y - 2, 2.8, 5, p.mane!);
    blob(9, y - 2, 3.6, 3, headColor);
    final long = o.build.neck > 0 ? 7 : 4;
    rect(8 - long, y - 2, long, 2, headColor, 1);
    rect(8 - long, y, long, 2, belly);
    if (long == 7) {
      for (var i = 2; i < 8; i += 2) {
        rect(i, y, 1, 1, _white, 1);
      }
    }
    rect(8, y - 6, 3, 2, headColor, 1);
    rect(8, y - 5, 1, 2, _eye);
    _headBits(9, y - 3, 2.6);
    _claws(6, y + 3);
  }

  void _shell() {
    const y = floor - 3;
    final shell = p.shell ?? dark;
    _train(24, y - 6);
    _tail(26, y);
    for (final (x, up) in [(10, step == 1), (22, step == 2)]) {
      rect(x, floor - 2 - (up ? 1 : 0), 5, 2, o.coat.legs ?? c);
    }
    if (p.mane != null) blob(9, y - 3, 3, 5, p.mane!);
    blob(7, y - 3 - (step > 0 ? 1 : 0), 3.8, 3.4, headColor);
    _headBits(7, y - 4, 2.6);
    rect(5, y - 5, 1, 2, _eye);
    blob(18, y - 3, 8.6, 6, shell, (a, b, u, v) {
      if (v > .62) return belly;
      if (o.coat.marks != Marks.none) return coat(a, b, u, v);
      return a % 6 == 0 || (b % 4 == 0 && (a + 3) % 6 < 4) ? mix(shell, 0xFF2A1838, .3) : null;
    });
    _back0(18, y - 8, 6);
    _wing(18, y - 6);
    _claws(5, y + 1);
  }

  void _frog() {
    const y = floor - 5;
    final jump = step > 0 ? 1 : 0;
    _train(22, y - 5);
    _tail(25, y);
    if (p.mane != null) blob(17, y - 4 - jump, 7.4, 6.4, p.mane!);
    blob(23, floor - 3, 4, 3, c);
    blob(18, y - jump, 7, 5, c, (a, b, u, v) => v > .3 ? belly : coat(a, b, u, v));
    _back(20, y - 3, 6);
    for (final x in [13, 20]) {
      blob(x, y - 6 - jump, 2.4, 2.4, headColor);
      rect(x, y - 7 - jump, 1, 2, _eye);
    }
    _headBits(16, y - 4 - jump, 3);
    rect(12, y - 1 - jump, 9, 1, mix(c, 0xFF2A1838, .45));
    rect(11, floor - 2, 4, 2, o.coat.foot ?? c);
    rect(19, floor - 2, 4, 2, o.coat.foot ?? c);
    _claws(8, floor - 3);
  }

  void _seal() {
    const y = floor - 4;
    final flap = step > 0 ? 1 : 0;
    _train(23, y - 8);
    for (var i = 0; i < 11; i++) {
      rect(20 + i, y - 3 + i * .45, 2, 6 - i * .42, c, i > 7 ? -1 : 0);
    }
    if (p.tail == Tail.none) {
      rect(30, y - 3, 3, 3, c, 1);
      rect(30, y + 1, 3, 2, c, -1);
    } else {
      _tail(30, y);
    }
    blob(16, y - 1, 6.5, 4.6, c, (a, b, u, v) => v > .3 ? belly : coat(a, b, u, v));
    blob(12, y - 6, 4.4, 6, c, (a, b, u, v) => u < -.1 && v > .1 ? belly : coat(a, b, u, v));
    _back(19, y - 5, 6);
    rect(17, floor - 2 - flap, 6, 2, o.coat.legs ?? c, -1);
    rect(9, floor - 2, 5, 2, o.coat.legs ?? c, -1);
    _face(11, y - 11, 3.8);
    _claws(6, floor - 4);
  }

  void _snake() {
    final sway = step == 1 ? -1 : 0;
    _train(23, floor - 12);
    rect(28, floor - 4, 5, 2, c, -1);
    rect(32, floor - 5, 2, 2, c, -1);
    if (p.tail != Tail.none) _tail(31, floor - 4);
    blob(20, floor - 3, 10, 3.4, c, coat);
    blob(20, floor - 7.5, 7.4, 3, c, coat);
    _back(22, floor - 10, 6);
    for (var i = 0; i < 12; i++) {
      final x = 15 + sin(i / 11 * pi) * 1.6 + (i > 6 ? sway : 0);
      rect(x, floor - 9 - i, 4, 1, c, i.isEven ? 1 : 0);
      rect(x, floor - 9 - i, 2, 1, belly);
    }
    final x = 14 + sway;
    final hood = p.hood ?? (o.face.ears == Ears.none ? c : null);
    if (hood != null && p.mane == null) {
      blob(x + 1, floor - 21, 5, 6, hood);
      blob(x, floor - 19, 2.6, 4, belly);
    }
    _face(x, floor - 24, 3.4);
    rect(x - 8, floor - 21, 2, 1, 0xFFE2443C);
    _claws(8, floor - 12);
  }

  void _crab() {
    final a = step == 1 ? 1 : 0, b = step == 2 ? 1 : 0;
    final claw = p.claws ?? c;
    _train(20, floor - 12);
    _tail(28, floor - 7);
    for (var i = 0; i < 3; i++) {
      for (final side in [-1, 1]) {
        final lift = (i + (side > 0 ? 1 : 0)).isEven ? a : b;
        rect(19 + side * (9 + i * 1.6), floor - 7 + i * 2 - lift, 3, 2, o.coat.legs ?? c, -1);
        rect(19 + side * (11 + i * 1.2), floor - 5 + i * 2 - lift - (i == 2 ? 2 : 0), 2, 3, o.coat.legs ?? c, -1);
      }
    }
    if (p.mane != null) blob(19, floor - 9, 10, 8, p.mane!);
    blob(19, floor - 8, 9, 6, c, (x, y, u, v) => v > .4 ? belly : coat(x, y, u, v));
    _back(21, floor - 12, 6);
    for (final x in [15, 22]) {
      rect(x, floor - 17, 1, 4, c);
      blob(x, floor - 17, 1.7, 1.7, _white);
      rect(x, floor - 17, 1, 1, _eye);
    }
    _ears(18.5, floor - 13, 4);
    _horns(18.5, floor - 13, 3.4);
    rect(16, floor - 7, 6, 1, dark);
    for (final (x, up) in [(7, a), (31, b)]) {
      rect(x + (x < 19 ? 2 : -3), floor - 13 - up, 3, 4, claw, -1);
      blob(x, floor - 16 - up, 4, 3.6, claw);
      rect(x, floor - 20 - up, 1, 4, ink);
    }
  }

  void _beetle() {
    final a = step == 1 ? 1 : 0, b = step == 2 ? 1 : 0;
    _train(24, floor - 9);
    _tail(28, floor - 5);
    for (final (x, up) in [(12, a), (18, b), (24, a)]) {
      rect(x, floor - 2 - up, 2, 2, o.coat.legs ?? _eye);
    }
    if (p.mane != null) blob(11, floor - 7, 4, 6.4, p.mane!);
    blob(20, floor - 8, 9, 7, c, coat);
    for (var y = 0; y < 7; y++) {
      rect(20 + y * .4, floor - 15 + y, 1, 1, mix(c, ink, .7));
    }
    _back(21, floor - 14, 7);
    blob(9.5, floor - 6, 4, 4, headColor);
    rect(7, floor - 13, 1, 4, _eye);
    rect(11, floor - 13, 1, 4, _eye);
    rect(6, floor - 14, 2, 1, _eye);
    rect(11, floor - 14, 2, 1, _eye);
    _headBits(9.5, floor - 7, 3.4);
    rect(7, floor - 7, 2, 2, _white);
    rect(7, floor - 7, 1, 2, _eye);
    _claws(5, floor - 2);
  }

  void _moth() {
    final flap = step > 0 ? 1.4 : 0.0, y = floor - 16 - (step == 1 ? 1 : 0);
    final a = c, b = belly;
    final paint = o.coat.marks == Marks.none ? null : coat;
    _train(25, y + 4);
    blob(12, y - 4, 5 - flap, 6.6, mix(a, ink, .2));
    blob(25.5 - flap, y - 4, 7.6 - flap, 8, a, paint);
    blob(26 - flap, y - 4.5, 4 - flap, 4.4, b);
    blob(24.5 - flap, y + 6.5, 5.4 - flap, 5, a, paint);
    blob(24.5 - flap, y + 6.5, 2.6 - flap, 2.4, b);
    if (p.shell != null || p.quills != null || p.fin != null || p.sail != null) _back0(20, y + 2, 5);
    blob(17, y + 4, 2.2, 7, o.coat.legs ?? mix(c, ink, .55));
    _tail(19, y + 9);
    if (p.mane != null) blob(16.4, y - 4, 4.4, 4.4, p.mane!);
    blob(15.6, y - 4, 3.2, 3, headColor);
    rect(13, y - 11, 1, 4, _eye);
    rect(12, y - 12, 1, 1, _eye);
    rect(17, y - 11, 1, 4, _eye);
    rect(18, y - 12, 1, 1, _eye);
    _headBits(15.6, y - 4, 2.6);
    rect(14, y - 5, 1, 2, _eye);
    _claws(11, y + 3);
  }

  /// A manta, seen from the front with its wings spread.
  void _ray() {
    final beat = step == 1 ? -.12 : (step == 2 ? .2 : 0.0), y = floor - 13;
    const cx = 20;
    _train(cx + 1, y);
    if (p.tail == Tail.none || p.tail == Tail.train) {
      for (var i = 0; i < 9; i++) {
        rect(cx + 4 + i, y - 4 - i * .7, i < 4 ? 2 : 1, 1, c, -1);
      }
    } else {
      _tail(cx + 6, y - 3);
    }
    for (var i = -17; i <= 17; i++) {
      final u = i.abs() / 17, half = 6.4 * pow(1 - u, .75) + .6, mid = y - 5 * u * u + (u * u) * beat * 40;
      for (var j = -half; j <= half; j++) {
        final low = j > half * .35;
        dot(cx + i, mid + j, low ? belly : coat(cx + i, (mid + j).round(), i / 17, j / half * .5) ?? c, j < -half * .4 ? 1 : (low && u > .5 ? -1 : 0));
      }
    }
    _back(cx, y - 5, 6);
    if (p.mane != null) blob(cx, y, 6, 6, p.mane!);
    blob(cx, y + 1.4, 5, 4.4, headColor);
    for (final side in [-1, 1]) {
      rect(cx + side * 5 - (side > 0 ? 1 : 0), y + 3, 2, 5, headColor, side < 0 ? 0 : -1);
      rect(cx + side * 5 - (side > 0 ? 1 : 0), y + 1, 1, 2, _eye);
    }
    rect(cx - 3, y + 4, 7, 2, mix(belly, 0xFF2A1838, .55));
    _ears(cx, y, 4);
    _horns(cx, y, 4);
    _claws(cx - 12, y + 7);
  }

  /// A puffed-up fish.
  void _ball() {
    final flick = step > 0 ? 1 : 0, y = floor - 11;
    const cx = 18;
    _train(24, y);
    if (p.tail == Tail.none || p.tail == Tail.train) {
      rect(27, y - 1, 4, 3, c, -1);
      blob(32, y - 1 + flick, 2.4, 4, p.fan ?? c);
    } else {
      _tail(29, y);
    }
    if (p.mane != null) blob(cx - 1, y, 11, 10.4, p.mane!);
    for (var i = 0; i < 18; i++) {
      final a = 2 * pi * i / 18;
      if (cos(a) > .9) continue;
      for (var j = 0; j < 3; j++) {
        dot(cx + cos(a) * (9.6 + j), y + sin(a) * (8.4 + j), p.quills ?? dark, j == 2 ? 1 : 0);
      }
    }
    blob(cx, y, 9.6, 8.6, c, (a, b, u, v) => v > .3 ? belly : coat(a, b, u, v));
    if (p.shell != null || p.fin != null || p.sail != null || p.hump != null) _back0(cx + 2, y - 7, 6);
    blob(23, y + 2 + flick, 2.4, 2, p.fan ?? mix(c, _white, .35));
    blob(12.4, y - 2, 2.4, 2.4, _white);
    rect(11, y - 3, 2, 3, _eye);
    rect(7, y + 2, 3, 2, mix(c, 0xFFE4607A, .5));
    _headBits(13, y - 4, 4);
    _claws(8, y + 9);
  }

  void _seahorse() {
    final sway = step == 1 ? 1 : 0;
    _train(24, floor - 14);
    // the tail curls forward under the body
    for (var i = 0; i < 22; i++) {
      final a = i < 9 ? 0.0 : (i - 9) * .42, down = min(i, 9);
      final x = 20 - down * .1 - sin(a) * 3.6, y = floor - 11 + down - (1 - cos(a)) * 2.6;
      final r = i < 9 ? 2.5 - i * .1 : max(.8, 1.7 - (i - 9) * .08);
      blob(x, y - 1, r, r, i % 3 == 0 ? dark : c);
    }
    blob(20, floor - 16, 5, 6.6, c, (a, b, u, v) => u < -.25 ? belly : (b % 3 == 0 ? dark : coat(a, b, u, v)));
    for (var j = 0; j < 5; j++) {
      rect(24 + (j - 2).abs() * -.6, floor - 19 + j * 2, 2, 1, p.crest ?? dark);
    }
    blob(26.4, floor - 15 + sway, 2.4, 2.8, p.fan ?? mix(c, _white, .4));
    _back(22, floor - 19, 5);
    for (var j = 0; j < 7; j++) {
      rect(17.4 - j * .25, floor - 27 + j, 4, 1, c, j.isEven ? 1 : 0);
    }
    if (p.mane != null) blob(17, floor - 27, 6, 5.4, p.mane!);
    blob(15.6, floor - 28, 4, 3.6, headColor);
    rect(7, floor - 28, 6, 2, headColor, 1);
    rect(6, floor - 29, 2, 4, headColor);
    for (final (x, y) in const [(14, 33), (17, 33), (19, 31)]) {
      rect(x, floor - y, 1, 2, p.crest ?? dark, 1);
    }
    _headBits(15.6, floor - 28, 3.4);
    rect(14, floor - 29, 1, 2, _eye);
    _claws(10, floor - 13);
  }

  void _octopus() {
    _train(20, floor - 13);
    _tail(28, floor - 6);
    for (final (side, i, reach) in [for (final s in [-1, 1]) for (final (n, r) in const [(0, 13), (1, 9), (2, 5), (3, 2)]) (s, n, r)]) {
      final lift = (i + (side > 0 ? 1 : 0)).isEven == (step == 1) && step > 0 ? 1 : 0;
      for (var j = 0; j <= 10; j++) {
        final u = j / 10, x = 20 + side * (2 + reach * u), y = floor - 9 + 8 * sin(u * 1.5) - lift;
        rect(x - 1, y, u > .8 ? 2 : 3, 2, c, i.isEven ? 0 : -1);
        if (j.isOdd) dot(x, y + 1, belly);
      }
      rect(20 + side * (3 + reach) - 1, floor - 3 - lift, 2, 2, c, 1);
    }
    if (p.mane != null) blob(20, floor - 15, 10, 10, p.mane!);
    blob(20, floor - 18, 8, 9, c, (a, b, u, v) => v > .7 ? null : coat(a, b, u, v));
    blob(20, floor - 11, 6.4, 4, c);
    _back(21, floor - 25, 6);
    for (final x in [16, 23]) {
      blob(x + .5, floor - 13, 2, 2.2, _white);
      rect(x, floor - 14, 1, 3, _eye);
    }
    rect(19, floor - 10, 3, 1, dark);
    _ears(20, floor - 21, 5);
    _horns(20, floor - 22, 4);
    if (p.comb != null) rect(19, floor - 29, 3, 3, p.comb!);
    if (p.cap != null) rect(17, floor - 27, 6, 2, p.cap!);
    _claws(6, floor - 9);
  }
}
