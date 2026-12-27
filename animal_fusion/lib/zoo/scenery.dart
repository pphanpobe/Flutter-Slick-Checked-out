import 'dart:math';

import 'buildings.dart';
import 'pixels.dart';
import 'staff.dart';
import 'traits.dart';
import 'walker.dart';
import 'zoo.dart';

/// Ground colours of a zone: main, patch, blades of grass, specks.
const _ground = {
  Zone.farm: (0xFF8FCE6A, 0xFF9DD97A, 0xFF6CB24F, 0xFFF7F3B0),
  Zone.savanna: (0xFFECD07C, 0xFFF3DC92, 0xFFCDA651, 0xFFFBEEB8),
  Zone.jungle: (0xFF57A85C, 0xFF66B768, 0xFF37803F, 0xFF8DD07A),
  Zone.forest: (0xFF7DB565, 0xFF8CC273, 0xFF5D9850, 0xFFCFE39A),
  Zone.snow: (0xFFE6F1F8, 0xFFF5FAFD, 0xFFC3DBE9, 0xFFFFFFFF),
  Zone.lake: (0xFFF0DFA6, 0xFFF7EABC, 0xFFD9BF7C, 0xFFFFF6D8),
  Zone.plaza: (0xFF9AD27A, 0xFFA9DC8A, 0xFF74B85C, 0xFFFFD0E2),
};

/// Path colours: main, speckle, edge.
const _path = {
  Zone.savanna: (0xFFF6E8C6, 0xFFE6D2A4, 0xFFA9803F),
  Zone.jungle: (0xFFD8BB88, 0xFFC2A06C, 0xFF6D6A3C),
  Zone.lake: (0xFFCF9D66, 0xFFB98450, 0xFF7A5232),
  Zone.snow: (0xFFCFDAE4, 0xFFB9C8D6, 0xFF8AA3B8),
  Zone.forest: (0xFFDCC290, 0xFFC6A672, 0xFF6F7A48),
  Zone.farm: (0xFFE9CF9C, 0xFFD3B27C, 0xFFB8945C),
  Zone.plaza: (0xFFD9DCE6, 0xFFC4C9D8, 0xFF8F97AE),
};

const _leaves = [0xFF8DDC66, 0xFF55B04B, 0xFF358A45];
const _jungleLeaves = [0xFF5FC25A, 0xFF2F8F4A, 0xFF1C6A40];
const _dryLeaves = [0xFFC5CF5B, 0xFF93A53C, 0xFF6B7F2F];
const _bark = 0xFF4A3126;

bool _tuft(int x, int y) {
  final cx = (x / 15).floor(), cy = (y / 15).floor();
  if (noise(cx, cy, 1) > .42) return false;
  final u = x - cx * 15 - 2 - (noise(cx, cy, 2) * 9).floor(), v = y - cy * 15 - 2 - (noise(cx, cy, 3) * 10).floor();
  return switch (v) {
    0 => u == 0 || u == 4,
    1 => u == 0 || u == 1 || u == 3 || u == 4,
    2 => u >= 1 && u <= 3,
    _ => false,
  };
}

bool _speck(int x, int y, int cell, double density, int k) {
  final cx = (x / cell).floor(), cy = (y / cell).floor();
  if (noise(cx, cy, k) > density) return false;
  final u = x - cx * cell - (noise(cx, cy, k + 1) * (cell - 3)).floor();
  final v = y - cy * cell - (noise(cx, cy, k + 2) * (cell - 2)).floor();
  return v >= 0 && v < 2 && u >= 0 && u < 3 - v;
}

void _paintGround(Pix p, Zone zone, [int k = 0]) {
  final (main, patch, blade, speck) = _ground[zone]!;
  for (var y = 0; y < p.height; y++) {
    for (var x = 0; x < p.width; x++) {
      final a = x + k * 61, b = y + k * 37;
      p.dot(_tuft(a, b) ? blade : (_speck(a, b, 24, .25, 9) ? speck : (softNoise(a, b, 26, 13, 3) > .56 ? patch : main)), x, y);
    }
  }
}

/// Water with a sandy edge.
void pool(Pix p, int cx, int cy, int rx, int ry) {
  for (var j = -ry - 3; j <= ry + 3; j++) {
    for (var i = -rx - 3; i <= rx + 3; i++) {
      final wobble = 1 + (noise((i / 7).floor(), (j / 5).floor(), 3) - .5) * .12;
      bool within(int a, int b) => i * i / (a * a) + j * j / (b * b) <= wobble;
      if (within(rx, ry)) {
        p.dot(
            within(rx - 3, ry - 3) ? (softNoise(cx + i, cy + j, 17, 5, 8) > .6 ? 0xFF7CC7F0 : 0xFF5FB4E8) : 0xFF3F8ECB,
            cx + i,
            cy + j);
      } else if (within(rx + 2, ry + 2)) {
        p.dot(0xFFFFF3C9, cx + i, cy + j);
      }
    }
  }
}

void _plant(Pix p, Zone zone, int x, int y) {
  switch (zone) {
    case Zone.farm || Zone.plaza:
      p.shadow(x, y, 11, 4);
      p.rect(_bark, x - 4, y - 9, 8, 10);
      p.rect(0xFF8A5A3A, x - 3, y - 9, 6, 9);
      p.rect(0xFFA87449, x - 3, y - 9, 2, 9);
      p.balls(x, y - 20, const [(-7, 3, 7), (7, 3, 7), (0, -4, 9), (0, 4, 8)], _leaves, 0xFF1F4A35);
    case Zone.savanna:
      p.shadow(x, y, 14, 4);
      for (var i = 0; i < 20; i++) {
        final lean = i > 10 ? (i - 10) * .5 : 0;
        p.rect(_bark, x - 3 + lean, y - i, 6, 1);
        p.rect(0xFF94663F, x - 2 + lean, y - i, 4, 1);
        if (i > 9) p.rect(0xFF5F4030, x - 2 - (i - 9) * .9, y - i, 2, 1);
      }
      p.balls(x, y - 26, const [(-14, 2, 5), (-7, 0, 6), (0, -2, 7), (8, 0, 6), (15, 2, 5)], _dryLeaves, 0xFF4B4A25);
    case Zone.jungle:
      p.shadow(x, y, 13, 4);
      p.rect(0xFF3B2A24, x - 5, y - 16, 10, 17);
      p.rect(0xFF7A5138, x - 4, y - 16, 8, 16);
      p.rect(0xFF96683F, x - 4, y - 16, 3, 16);
      p.balls(x, y - 30, const [(-10, 4, 9), (10, 4, 9), (0, -6, 11), (0, 4, 10), (-6, -3, 8), (7, -3, 8)],
          _jungleLeaves, 0xFF123F30);
      for (final i in const [-9, 3, 11]) {
        p.rect(0xFF2F8F4A, x + i, y - 20, 1, 9);
      }
    case Zone.forest || Zone.snow:
      final snow = zone == Zone.snow;
      p.shadow(x, y, 10, 3);
      p.rect(_bark, x - 3, y - 6, 6, 7);
      p.rect(0xFF8A5A3A, x - 2, y - 6, 4, 6);
      for (final (up, wide) in const [(-5, 11), (-13, 9), (-21, 7)]) {
        for (var j = 0; j < 11; j++) {
          final q = (wide * j / 10).round(), row = y + up - 11 + j;
          p.rect(0xFF1D4A45, x - q - 1, row, 2 * q + 3, 1);
          if (q == 0) continue;
          p.rect(0xFF2F7A63, x - q, row, 2 * q + 1, 1);
          p.rect(snow ? 0xFFF4FBFF : 0xFF58A878, x - q, row, (q * (snow ? 1.3 : .8)).ceil(), 1);
        }
      }
    case Zone.lake:
      p.shadow(x, y, 9, 3);
      for (var i = 0; i < 24; i++) {
        p.rect(_bark, x - 3 + i * .2, y - i, 6, 1);
        p.rect(i % 4 == 0 ? 0xFF8A6238 : 0xFFB98A55, x - 2 + i * .2, y - i, 4, 1);
      }
      for (final side in const [-1, 1]) {
        for (final (a, b) in const [(1, .2), (.8, -.6), (.7, .9)]) {
          for (var t = 0; t < 16; t++) {
            final fx = x + 5 + side * t * a, fy = y - 25 + b * t * .5 + t * t * .045;
            p.rect(0xFF1F5A3A, fx, fy - 1, 2, 5);
            p.rect(t % 3 == 0 ? 0xFF7ED45F : 0xFF4FB556, fx, fy, 2, 3);
          }
        }
      }
  }
}

/// Kinds of things that stand about in the park.
enum Kind {
  plant, bush, rock, lamp, //
  ball, flowers, log, mushroom, house, swing, slide, fountain, tent, windmill, balloons, basket, snowman, statue,
}

/// Something in the park and the spot on the ground where it stands.
typedef Thing = ({Kind kind, int x, int y});

/// What stands in a pen, back to front.
List<Thing> thingsIn(Pen pen) {
  final zone = pen.zone, lake = zone == Zone.lake;
  // Room for decoration at the left, in the middle and at the right.
  final spots = {
    0: lake ? (x: 15, y: 26) : (x: 16, y: 37),
    1: lake ? (x: 40, y: 25) : (x: 39, y: 32),
    2: lake ? (x: 65, y: 26) : (x: 63, y: 34),
  };
  final decor = <Thing>[];
  for (final d in pen.shownDecor) {
    final kind = kindOf(d);
    if (kind == null) continue;
    final wishes = switch (d) {
      Decor.tree => lake ? const [2, 0, 1] : const [0, 2, 1],
      Decor.toy => lake ? const [0, 1, 2] : const [2, 1, 0],
      _ => const [1, 2, 0],
    };
    final free = wishes.firstWhere(spots.containsKey), spot = spots.remove(free)!;
    decor.add(switch ((kind, zone, free)) {
      (Kind.plant, Zone.lake, 2) => (kind: kind, x: 70, y: 37),
      (Kind.plant, Zone.jungle, _) => (kind: kind, x: spot.x, y: spot.y + 5),
      _ => (kind: kind, x: spot.x, y: spot.y),
    });
  }
  return [
    if (spots.containsKey(2)) (kind: Kind.rock, x: 69, y: 25),
    ...decor..sort((a, b) => a.y.compareTo(b.y)),
    if (!lake && zone != Zone.snow) (kind: Kind.bush, x: 9, y: 50),
  ];
}

/// How a decoration looks, or null for a pond, which is part of the ground.
Kind? kindOf(Decor d) => switch (d) {
      Decor.pond => null,
      Decor.tree => Kind.plant,
      Decor.toy => Kind.ball,
      Decor.flowers => Kind.flowers,
      Decor.log => Kind.log,
      Decor.mushroom => Kind.mushroom,
      Decor.house => Kind.house,
      Decor.swing => Kind.swing,
      Decor.slide => Kind.slide,
      Decor.fountain => Kind.fountain,
      Decor.tent => Kind.tent,
      Decor.windmill => Kind.windmill,
      Decor.balloons => Kind.balloons,
      Decor.basket => Kind.basket,
      Decor.snowman => Kind.snowman,
      Decor.statue => Kind.statue,
    };

/// The trees behind a zone's first row of pens.
final backTrees = <Thing>[
  for (final x in const [-40, -14, 10, 34, 60, 86, 112, 138, 164, 186, 210, 236]) (kind: Kind.plant, x: x, y: -4 - x % 4),
];

/// Lamp posts at the crossings of the central path.
final lampPosts = <Thing>[
  for (var row = 0; row < 4; row++)
    for (final x in const [83, 108]) (kind: Kind.lamp, x: x, y: penTop(row * 2) + penHeight + 2),
];

/// Height of a lamp's light above the ground.
const lampHeight = 23;

/// Stands a thing on the ground at ([x], [y]).
void putThing(Pix p, Zone zone, Kind kind, int x, int y) {
  switch (kind) {
    case Kind.plant:
      _plant(p, zone, x, y);
    case Kind.bush:
      _bush(p, x, y, zone == Zone.savanna ? _dryLeaves : _leaves);
    case Kind.rock:
      p.shadow(x, y, 9, 3);
      p.balls(x, y - 4, const [(-4, 0, 5), (4, 1, 4), (0, -2, 5)], const [0xFFDFE3E6, 0xFFA9B2BA, 0xFF7F8A95], 0xFF444C58);
    case Kind.ball:
      _ball(p, x, y);
    case Kind.flowers:
      _flowers(p, x, y);
    case Kind.log:
      _log(p, x, y);
    case Kind.mushroom:
      _mushroom(p, x, y);
    case Kind.house:
      _house(p, x, y);
    case Kind.swing:
      _swing(p, x, y);
    case Kind.slide:
      _slide(p, x, y);
    case Kind.fountain:
      _fountain(p, x, y);
    case Kind.tent:
      _tent(p, x, y);
    case Kind.windmill:
      _windmill(p, x, y);
    case Kind.balloons:
      _balloons(p, x, y);
    case Kind.basket:
      _basket(p, x, y);
    case Kind.snowman:
      _snowman(p, x, y);
    case Kind.statue:
      _statue(p, x, y);
    case Kind.lamp:
      p.shadow(x, y, 4, 1);
      p.rect(ink, x - 1, y - 19, 3, 20);
      p.rect(0xFF6B6F8A, x, y - 19, 1, 19);
      p.rect(ink, x - 2, y - 2, 5, 3);
      p.rect(0xFF6B6F8A, x - 1, y - 2, 3, 2);
      p.rect(ink, x - 3, y - 26, 7, 7);
      p.rect(0xFFCFE3EC, x - 2, y - 25, 5, 5);
      p.rect(0xFFFFFFFF, x - 2, y - 25, 2, 2);
      p.rect(ink, x - 1, y - 28, 3, 2);
  }
}

/// Where a thing stands in the picture made by [paintThing].
const thingFoot = (x: 28, y: 48);

/// One thing on its own.
Pix paintThing(Zone zone, Kind kind) {
  final p = Pix(56, 52);
  putThing(p, zone, kind, thingFoot.x, thingFoot.y);
  return p;
}

/// Lamplight on the ground, fading outwards in steps.
Pix paintGlow() {
  const rx = 50, ry = 40;
  final p = Pix(2 * rx, 2 * ry);
  for (var y = 0; y < p.height; y++) {
    for (var x = 0; x < p.width; x++) {
      final u = (x + .5 - rx) / rx, v = (y + .5 - ry) / ry;
      final d = sqrt(u * u + v * v) + ((x + y).isOdd ? .03 : -.03);
      final k = d < .34 ? .95 : (d < .52 ? .7 : (d < .7 ? .44 : (d < .85 ? .24 : (d < 1 ? .1 : 0))));
      if (k > 0) p.dot(mix(0xFF000000, 0xFFFFD48C, k.toDouble()), x, y);
    }
  }
  return p;
}

/// The burning light of a lamp post with a halo around it.
Pix paintLampLight() {
  final p = Pix(15, 15);
  p.ellipse(0x30FFD98A, 7, 7, 7, 7);
  p.ellipse(0x50FFE3A0, 7, 7, 5, 5);
  p.rect(0xFFFFE9A0, 5, 5, 5, 5);
  p.rect(0xFFFFFFFF, 6, 6, 3, 3);
  return p;
}

void _bush(Pix p, int x, int y, [List<int> tones = _leaves]) {
  p.shadow(x, y, 8, 2);
  p.balls(x, y - 5, const [(-5, 0, 4), (5, 0, 4), (0, -2, 5)], tones, 0xFF1F4A35);
}

void _ball(Pix p, int x, int y) {
  p.shadow(x, y, 7, 2);
  p.balls(x, y - 5, const [(0, 0, 5)], const [0xFFFF8F9C, 0xFFEF4766, 0xFFB52A50], ink);
  p.rect(0xFFFFFFFF, x - 5, y - 6, 11, 2);
  p.rect(0xFFFFC83D, x - 1, y - 10, 2, 10);
}

void _lily(Pix p, int x, int y) {
  p.ellipse(0xFF2F8440, x, y, 7, 3);
  p.ellipse(0xFF6CC558, x, y, 6, 2);
  p.rect(0xFFFF9EC4, x + 1, y - 3, 4, 3);
  p.rect(0xFFFFE27A, x + 2, y - 2, 2, 1);
}

const _toyTones = {
  'k': ink,
  'w': 0xFFFFFFFF,
  'r': 0xFFEF4766,
  'R': 0xFFFF8F9C,
  'd': 0xFFB52A50,
  'y': 0xFFFFC83D,
  'Y': 0xFFFFE08A,
  'o': 0xFFE09A1E,
  'g': 0xFF55B04B,
  'G': 0xFF8DDC66,
  'l': 0xFF358A45,
  'b': 0xFFB98352,
  'B': 0xFFD9A873,
  'n': 0xFF8A5A3A,
  'N': 0xFF5F4030,
  'c': 0xFF5FB4E8,
  'C': 0xFFA5DCF8,
  's': 0xFFF7EBD3,
  'S': 0xFFDCC7A4,
  'e': 0xFFA9B2BA,
  'E': 0xFFDFE3E6,
  'f': 0xFF7F8A95,
  'p': 0xFFFF9EC4,
  'u': 0xFF9A6CC8,
};

/// Stands text art on the ground with the middle of its last row at ([x], [y]).
void _stand(Pix p, int x, int y, List<String> rows) {
  final art = Pix.art(rows, _toyTones);
  p.draw(art, x - art.width ~/ 2, y - art.height + 1);
}

void _flowers(Pix p, int x, int y) {
  p.shadow(x, y, 12, 2);
  _stand(p, x, y, const [
    '........kkk............',
    '.......krrrk...........',
    '..kkk.krryrrk...kkk....',
    '.kpppk.krrrk...kyyyk...',
    'kppYppk.kkk...kyyoyyk..',
    '.kpppk...g.kkk.kyyyk...',
    '..kkk.Gg.gkuuukGkkk....',
    '...g..Ggg.uuYuuk.g.G...',
    '...gG..gg.kuuukGgggG...',
    '.kkkkkkkkkkkkkkkkkkkkk.',
    '.kBBBBBBBBBBBBBBBBBBBk.',
    '.kbbbbbnbbbbbbnbbbbbbk.',
    '.kbbbbbnbbbbbbnbbbbbbk.',
    '.kkkkkkkkkkkkkkkkkkkkk.',
  ]);
}

void _log(Pix p, int x, int y) {
  p.shadow(x, y, 13, 3);
  _stand(p, x, y, const [
    '.....kk.....kk..........',
    '....kGGk...kGgk.........',
    '.....kGgk.kGgk..........',
    '......kggkggk...........',
    '.kkkkkkkggkkkkkkkkkk....',
    'kbBBBBBBBBBBBBBBBBBskk..',
    'kbbbnbbbbbbnbbbbbbssssk.',
    'knbbbbbbbbbbbbbbbsssSSsk',
    'kbbbbbnnbbbbbbnbbssSbSsk',
    'knnbbbbbbbbnbbbbbsssSSsk',
    'kNNnnnnnnnnnnnnnnnssssk.',
    '.kkkkkkkkkkkkkkkkkkkkk..',
  ]);
}

void _mushroom(Pix p, int x, int y) {
  p.shadow(x, y, 9, 3);
  _stand(p, x, y, const [
    '.......kkkkkkk.......',
    '.....kkRRRRRrrkk.....',
    '...kkRRRwwwrrrrrkk...',
    '..kRRRRwwwwwrrrrrrk..',
    '.kRRrrrrwwwrrrrwwrrk.',
    '.kRrrrrrrrrrrrrwwwrk.',
    'kRrwwwrrrrrrrrrrwwrrk',
    'kRwwwwwrrrrwwrrrrrrdk',
    'krrwwwrrrrwwwwrrrrddk',
    'kddrrrrrrrrwwrrrdddwk',
    '.kkdddddddddddddddkk.',
    '...kkkksssssSSkkkk...',
    '......ksssssSk.......',
    '......ksssssSk.......',
    '......kssssSSk.......',
    '.....ksssssSSSk......',
    '.....ksssssSSSk......',
    '......kkkkkkkk.......',
  ]);
}

void _house(Pix p, int x, int y) {
  p.shadow(x, y, 13, 3);
  p.rect(ink, x - 9, y - 12, 19, 13);
  p.rect(0xFFB98352, x - 8, y - 12, 17, 12);
  for (var i = 0; i < 12; i += 3) {
    p.rect(0xFFD9A873, x - 8, y - 12 + i, 17, 1);
    p.rect(0xFF8A5A3A, x - 8, y - 10 + i, 17, 1);
  }
  p.rect(ink, x - 4, y - 9, 9, 9);
  p.rect(ink, x - 3, y - 10, 7, 1);
  p.rect(0xFF5F4030, x - 3, y - 9, 7, 9);
  p.rect(0xFF3F2C24, x - 3, y - 9, 7, 3);
  for (var i = 0; i < 11; i++) {
    final w = 1 + i;
    p.rect(ink, x - w - 1, y - 23 + i, 2 * w + 3, 1);
    p.rect(i % 3 == 2 ? 0xFFB52A50 : 0xFFEF4766, x - w, y - 23 + i, 2 * w + 1, 1);
    p.rect(0xFFFF8F9C, x - w, y - 23 + i, 2, 1);
  }
  p.rect(ink, x, y - 24, 1, 1);
  p.rect(ink, x - 12, y - 12, 25, 1);
  p.rect(0xFFFFE08A, x - 1, y - 17, 3, 3);
}

void _swing(Pix p, int x, int y) {
  p.shadow(x, y, 13, 2);
  for (final side in const [-1, 1]) {
    for (var i = 0; i < 22; i++) {
      final at = x + side * (8 + i * .18);
      p.rect(ink, at - 1, y - 21 + i, 4, 1);
      p.rect(side < 0 ? 0xFFD9A873 : 0xFFB98352, at, y - 21 + i, 2, 1);
    }
  }
  p.rect(ink, x - 11, y - 24, 24, 4);
  p.rect(0xFFD9A873, x - 10, y - 23, 22, 1);
  p.rect(0xFFB98352, x - 10, y - 22, 22, 1);
  p.rect(0xFFF7EBD3, x, y - 20, 1, 7);
  for (var j = -5; j <= 5; j++) {
    for (var i = -5; i <= 5; i++) {
      final d = i * i + j * j;
      if (d <= 27 && d >= 4) {
        p.dot(d >= 19 || d < 6 ? ink : (j < 0 ? 0xFF75718F : 0xFF55506B), x + i, y - 8 + j);
      }
    }
  }
}

void _slide(Pix p, int x, int y) {
  p.shadow(x, y, 13, 3);
  // The ladder.
  p.rect(ink, x - 12, y - 20, 7, 21);
  p.rect(0xFF5FB4E8, x - 11, y - 19, 1, 19);
  p.rect(0xFF3F8ECB, x - 7, y - 19, 1, 19);
  for (var i = 3; i < 19; i += 4) {
    p.rect(0xFFFFE08A, x - 10, y - 19 + i, 3, 2);
  }
  // The chute.
  for (var i = 0; i < 19; i++) {
    final down = i < 3 ? 0 : (i > 15 ? 13 : i - 3 + (i - 3) * .05);
    p.rect(ink, x - 6 + i, y - 17 + down, 1, 6);
    p.rect(0xFFFF8F9C, x - 6 + i, y - 16 + down, 1, 1);
    p.rect(0xFFEF4766, x - 6 + i, y - 15 + down, 1, 2);
    p.rect(0xFFB52A50, x - 6 + i, y - 13 + down, 1, 1);
  }
  p.rect(ink, x + 12, y - 4, 1, 5);
  p.rect(ink, x + 1, y - 4, 3, 5);
  p.rect(0xFF3F8ECB, x + 2, y - 4, 1, 4);
}

void _fountain(Pix p, int x, int y) {
  p.shadow(x, y, 13, 3);
  _stand(p, x, y, const [
    '......CC..w..CC......',
    '.....C..C.w.C..C.....',
    '....C....CwC....C....',
    '...C...C.CwC.C...C...',
    '...C..C.kkwkk.C..C...',
    '..C...C.kEEek.C...C..',
    '..C..kkkkkkkkkkk..C..',
    '..C..kEEEEEeeeek..C..',
    '......kkkEEekkk......',
    '..w.....kEek.....w...',
    '.kkkkkkkkEekkkkkkkkk.',
    'kEcCCcwcckkkccwcCCcek',
    'kEEccccCCcccCCcccceek',
    'kEEEEEEEEeeeeeeeeeffk',
    '.kEEEeEEEEeeeefeeffk.',
    '..kkkkkkkkkkkkkkkkk..',
  ]);
}

void _tent(Pix p, int x, int y) {
  p.shadow(x, y, 14, 3);
  for (var i = 0; i < 19; i++) {
    final w = (1 + i * .62).round();
    p.rect(ink, x - w - 1, y - 19 + i, 2 * w + 3, 1);
    for (var j = -w; j <= w; j++) {
      final stripe = ((j / (w + 1)) * 2.5 + 2.5).floor().isEven;
      p.dot(stripe ? (j < 0 ? 0xFFFFC83D : 0xFFE09A1E) : (j < 0 ? 0xFFFFFFFF : 0xFFF7EBD3), x + j, y - 19 + i);
    }
    if (i > 6) p.rect(i < 9 ? ink : 0xFF5F4030, x - (i - 6) * .32, y - 19 + i, (i - 6) * .64 + 1, 1);
  }
  p.rect(ink, x - 13, y, 27, 1);
  p.rect(ink, x, y - 24, 1, 5);
  p.rect(0xFFEF4766, x + 1, y - 24, 4, 3);
}

void _windmill(Pix p, int x, int y) {
  p.shadow(x, y, 5, 2);
  p.rect(ink, x - 1, y - 15, 3, 16);
  p.rect(0xFFF7EBD3, x, y - 15, 1, 15);
  _stand(p, x, y - 7, const [
    '..kkkk.......kk..',
    '.kRrrrk.....kYk..',
    'kRrrrrrk...kYyk..',
    'krrrrrrk..kYyyk..',
    '.kkkkrrrkkyyyyyk.',
    '.....kkrkkyyyyyyk',
    '.......kkwkyyyyyk',
    '......kkwwwkkkkk.',
    '.kkkkkkkwkk......',
    'kcccccckkGkk.....',
    'kccccccCkggGkkkk.',
    '.kccccCkkggggGGGk',
    '..kcccCk..kggggGk',
    '..kccCk...kgggggk',
    '..kcCk.....kgggk.',
    '..kkk.......kkk..',
  ]);
}

void _balloons(Pix p, int x, int y) {
  p.shadow(x, y, 5, 2);
  _stand(p, x, y, const [
    '........kkkk........',
    '.......kYYyyk.......',
    '..kkkkkYwyyyyk......',
    '.kRRrrkYwyyyykkkkk..',
    'kRwrrrrkyyyyokCCcck.',
    'kRwrrrrkyyyyokwcccck',
    'krrrrrdkyyyokCwcccck',
    'krrrrrdkkook.kcccck.',
    '.krrrdk..kk..kccccck',
    '..krdk...k....kccck.',
    '...kk....k.....kkk..',
    '....k....k.....k....',
    '.....k...k....k.....',
    '......k..k...k......',
    '.......k.k..k.......',
    '........kk.k........',
    '.........kk.........',
    '.........kk.........',
    '.......kkkkkk.......',
    '.......kuuuuk.......',
    '......kuuuuuuk......',
    '......kkkkkkkk......',
  ]);
}

void _basket(Pix p, int x, int y) {
  p.shadow(x, y, 11, 2);
  _stand(p, x, y, const [
    '........l............',
    '....kkk.lG...kkkk....',
    '...kyyykkkkkkgGGgk...',
    '..kyYyykRrrrkgGgggk..',
    '.kkkyyykrRrrrkggggkk.',
    'kookkykrrrrrrkgggkuuk',
    'koYookkrrrrrdkkkkuCuk',
    'kkkkkkkkkkkkkkkkkkkkk',
    'kBbBbBbBbBbBbBbBbBbbk',
    '.knbnbnbnbnbnbnbnbnk.',
    '.kbBbBbBbBbBbBbBbBbk.',
    '..knbnbnbnbnbnbnbnk..',
    '..kbbbbbbbbbbbbbbbk..',
    '...kkkkkkkkkkkkkkk...',
  ]);
}

void _snowman(Pix p, int x, int y) {
  p.shadow(x, y, 9, 3);
  _stand(p, x, y, const [
    '.....kkkkkk.....',
    '.....kccrrk.....',
    '.....kccrrk.....',
    '...kkkkkkkkkk...',
    '....kwwwwwEk....',
    '...kwkwwkwwEk...',
    '...kwwwoooowk...',
    '...kwwwwwwEEk...',
    '....kyyyyyyk....',
    '...kwyywwwEEk...',
    'kk.kwyywkwwEk.kk',
    '.kkwwyywwwwwEkk.',
    '..kwwwwwkwwwEk..',
    '..kwwwwwwwwEEk..',
    '..kwwwwwkwwEEk..',
    '...kEwwwwEEEk...',
    '....kkkkkkkk....',
  ]);
}

void _statue(Pix p, int x, int y) {
  p.shadow(x, y, 9, 3);
  _stand(p, x, y, const [
    '........k........',
    '.......kYk.......',
    '......kYYyk......',
    '......kYyyk......',
    '.kkkkkYYyyokkkkk.',
    'kYYYYYYyyyyyyyook',
    '.kYYYyyyyyyyyook.',
    '..kkYyyyyyyyokk..',
    '....kYyyyyook....',
    '....kYyyyyook....',
    '...kYyyookyyok...',
    '...kyookkkkyook..',
    '...kkkk...kkkk...',
    '....kkkkkkkkk....',
    '....kEEEEeeek....',
    '....kEEEeeefk....',
    '...kkkkkkkkkkk...',
    '...kEEEEEeeefk...',
    '..kkkkkkkkkkkkk..',
  ]);
}

/// Side of the square picture made by [paintDecor]; trees are bigger.
int decorIconSize(Decor decor) => decor == Decor.tree ? 49 : 31;

/// A decoration as shown on its button.
Pix paintDecor(Zone zone, Decor decor) {
  final size = decorIconSize(decor), p = Pix(size, size), kind = kindOf(decor);
  if (kind != null) {
    final low = zone == Zone.jungle || decor != Decor.tree ? 4 : 9;
    putThing(p, zone, kind, size ~/ 2, size - low);
  } else if (zone == Zone.lake) {
    pool(p, 15, 18, 12, 7);
    _lily(p, 15, 19);
  } else {
    pool(p, 15, 18, 12, 6);
  }
  return p;
}

/// A pen seen from above, without its front fence.
Pix paintPen(Pen pen) {
  final p = Pix(penWidth, penHeight), zone = pen.zone, lake = zone == Zone.lake;
  _paintGround(p, zone, zone.index * pensPerZone + pen.index);
  if (lake) {
    pool(p, 40, 37, 34, 12);
  } else if (pen.shownDecor.contains(Decor.pond)) {
    pool(p, 60, 42, 13, 5);
  }
  if (!lake && zone != Zone.snow) {
    final petals = zone == Zone.jungle ? 0xFFFF9EC4 : 0xFFFFFFFF;
    for (final (a, b) in const [(0, -1), (0, 1), (1, 0), (-1, 0)]) {
      p.rect(petals, 30 + a * 2, 39 + b * 2, 2, 2);
    }
    p.rect(0xFFFFE27A, 30, 39, 2, 2);
  }
  if (lake && pen.shownDecor.contains(Decor.pond)) {
    _lily(p, 22, 33);
    _lily(p, 58, 44);
  }
  for (final t in thingsIn(pen)) {
    putThing(p, zone, t.kind, t.x, t.y);
  }
  p.rect(ink, 0, 0, penWidth, 1);
  p.rect(ink, 0, 0, 1, penHeight);
  p.rect(ink, penWidth - 1, 0, 1, penHeight);
  for (final x in const [1, penWidth - 3]) {
    p.rect(0xFFB98352, x, 1, 2, penHeight);
    for (var y = 6; y < penHeight; y += 10) {
      p.rect(0xFF8A5A3A, x, y, 2, 2);
    }
  }
  if (pen.locked) {
    for (var y = 0; y < penHeight; y++) {
      for (var x = y & 1; x < penWidth; x += 2) {
        p.dot(0xFF5B6A90, x, y);
      }
    }
  }
  return p;
}

const fenceHeight = 14;

/// Front fence of a pen: glass at the water and in the cold, wood elsewhere.
Pix paintFence({required bool glass}) {
  final p = Pix(penWidth, fenceHeight);
  const y = 12, w = penWidth;
  if (glass) {
    p.rect(ink, 0, y - 9, w, 1);
    p.rect(0xFFD9F4FF, 0, y - 8, w, 1);
    p.rect(ink, 0, y - 1, w, 2);
    p.rect(0xFF8FB6CC, 0, y - 3, w, 2);
    for (var i = 0; i < w; i += 13) {
      p.rect(ink, i, y - 9, 3, 9);
      p.rect(0xFFE9F8FF, i + 1, y - 8, 1, 6);
    }
    for (var i = 6; i < w - 6; i += 26) {
      p.rect(0xFFD9F4FF, i, y - 6, 2, 2);
      p.rect(0xFFD9F4FF, i + 2, y - 7, 2, 2);
    }
    return p;
  }
  for (final o in const [-8, -4]) {
    p.rect(ink, 0, y + o - 1, w, 4);
    p.rect(0xFFC99560, 0, y + o, w, 2);
    p.rect(0xFFE3B780, 0, y + o, w, 1);
  }
  for (var i = 0; i < w; i += 13) {
    final q = min(i, w - 5);
    p.rect(ink, q, y - 11, 5, 12);
    p.rect(0xFFB98352, q + 1, y - 10, 3, 10);
    p.rect(0xFFE3B780, q + 1, y - 10, 1, 10);
  }
  return p;
}

/// Ground and paths of a zone. The page sits in a picture of [width] by
/// [height] pixels at ([left], [top]) so that every screen shape is filled.
Pix paintZone(Zone zone, int width, int height, int left, int top) {
  final p = Pix(width, height);
  final (main, speckle, edge) = _path[zone]!;
  _paintGround(p, zone, zone.index);
  bool across(int y) => y >= 0 && y < pageHeight && y % (pageHeight ~/ 4) >= penHeight;
  bool along(int x, int y) => x >= 86 && x < 106 && y >= -6;
  bool path(int x, int y) => across(y) || along(x, y);
  for (var j = 0; j < height; j++) {
    for (var i = 0; i < width; i++) {
      final x = i - left, y = j - top;
      if (!path(x, y)) continue;
      int c;
      if (!path(x + 1, y) || !path(x - 1, y) || !path(x, y + 1) || !path(x, y - 1)) {
        c = edge;
      } else if (zone == Zone.plaza) {
        // Flagstones, every other row half a stone along.
        final shift = (y ~/ 5).isOdd ? 5 : 0;
        c = y % 5 == 0 || (x + shift) % 10 == 0 ? speckle : (noise((x + shift) ~/ 10, y ~/ 5, 6) > .7 ? 0xFFE8EAF1 : main);
      } else if (zone == Zone.lake) {
        final up = along(x, y) && !across(y);
        c = (up ? y : x) % 7 == 0 ? edge : ((up ? x : y) % 9 < 4 ? main : 0xFFD8A970);
      } else {
        c = _speck(x, y, 12, .4, 1) ? speckle : (softNoise(x, y, 22, 9, 4) > .6 ? mix(main, 0xFFFFFFFF, .25) : main);
      }
      p.dot(c, i, j);
    }
  }
  for (final t in backTrees) {
    putThing(p, zone, t.kind, left + t.x, top + t.y);
  }
  return p;
}

/// A square of a zone's ground with its typical tree, used as its picture.
Pix paintZoneIcon(Zone zone) {
  const size = 18;
  if (zone == Zone.plaza) {
    final p = Pix(size, size);
    _paintGround(p, zone, 1);
    p.rect(0xFFD9DCE6, 0, 15, size, 3);
    p.rect(ink, 2, 7, 14, 9);
    p.rect(0xFFFFF0D2, 3, 7, 12, 8);
    p.rect(0xFF6B4A3A, 4, 8, 10, 4);
    p.rect(0xFFB98352, 3, 12, 12, 3);
    p.rect(ink, 0, 1, 18, 7);
    for (var i = 0; i < 16; i++) {
      p.rect((i ~/ 3).isEven ? 0xFFEF4766 : 0xFFFFFFFF, 1 + i, 2, 1, i % 3 == 1 ? 6 : 5);
    }
    return p;
  }
  final p = Pix(24, 24);
  _paintGround(p, zone, 1);
  if (zone == Zone.lake) pool(p, 14, 17, 12, 6);
  final tree = Pix(40, 40);
  _plant(tree, zone, 18, 38);
  // Every kind of tree has its crown at a different height.
  final drop = const {
    Zone.farm: -8,
    Zone.savanna: -6,
    Zone.jungle: 1,
    Zone.forest: -7,
    Zone.snow: -7,
    Zone.lake: -8,
  }[zone]!;
  p.draw(tree, zone == Zone.lake ? -9 : -6, drop);
  return Pix(size, size)..draw(p, -3, -1);
}

const _skin = [0xFFF7CFA4, 0xFFE0A878, 0xFFB97A50, 0xFF8A5A3C];
const _hair = [0xFF3A2A35, 0xFF6B4530, 0xFFA8622E, 0xFFD9A441, 0xFF55506B];
const _shirts = [
  (0xFFEF6A5A, 0xFFFF9A85),
  (0xFF4F8FD6, 0xFF86B8EE),
  (0xFFF0B23C, 0xFFFFD97A),
  (0xFF5AAE72, 0xFF8FD49A),
  (0xFF9A6CC8, 0xFFC39AE6),
  (0xFFF2F2F2, 0xFFFFFFFF),
  (0xFFE67FAE, 0xFFFFACCD),
];
const _trousers = [0xFF4A5578, 0xFF6B5A4A, 0xFF39455E, 0xFF7A4A5A];
const _bright = [0xFFEF4766, 0xFFFFC83D, 0xFF5FB4E8];

const _heads = {
  Facing.front: ['...kkkkk...', '..khhhhhk..', '.khhhhhhhk.', '.khsssssHk.', '.khskskshk.', '.ksssssssk.', '..ksssssk..'],
  Facing.back: ['...kkkkk...', '..khhhhhk..', '.khHhhhhhk.', '.khHhhhhhk.', '.khhhhhhhk.', '.khhhhhhhk.', '..khhhhhk..'],
  Facing.right: ['...kkkkk...', '..khhhhhk..', '.khhHhhhhk.', '.khhhhsssk.', '.khhhssksk.', '.khhsssssk.', '..khssssk..'],
};
const _bodies = {
  Facing.front: ['..ktttttk..', '.kstTTTtsk.', '.kstTTTtsk.', '..ktttttk..'],
  Facing.back: ['..ktttttk..', '.kstttttsk.', '.kstttttsk.', '..ktttttk..'],
  Facing.right: ['...ktTtk...', '...ktstk...', '...ktstk...', '...ktttk...'],
};
const _legs = [
  ['..klllllk..', '..kllkllk..', '..kkk.kkk..'],
  ['..klllllk..', '..kllkllk..', '..kkk......'],
  ['..klllllk..', '..kllkllk..', '......kkk..'],
];
const _sideLegs = [
  ['...klllk...', '...klllk...', '...kkkk....'],
  ['..klllllk..', '.kllk.kllk.', '.kkk...kkk.'],
  ['...klllk...', '..kllkllk..', '..kkk.kkk..'],
];

/// A visitor, seen from [facing]; left is the mirror image of right.
Pix paintVisitor(VisitorLook look, Facing facing, int step) {
  final side = facing == Facing.left ? Facing.right : facing;
  final body = _bodies[side]!, legs = (side == Facing.right ? _sideLegs : _legs)[step];
  final rows = [
    ..._heads[side]!,
    ...body.take(look.child ? 3 : 4),
    legs[0],
    if (!look.child) legs[1],
    ...legs.skip(1),
  ];
  final hair = _hair[look.hair];
  final uniform = uniforms[look.job];
  final (shirt, light) = uniform == null ? _shirts[look.shirt] : (uniform.$1, uniform.$2);
  final person = Pix.art(rows, {
    'k': ink,
    'h': hair,
    'H': mix(hair, 0xFFFFFFFF, .18),
    's': _skin[look.skin],
    't': shirt,
    'T': light,
    'l': _trousers[look.trousers],
  });
  final p = Pix(13, rows.length + 3)..draw(person, 1, 3);
  final right = side == Facing.right;
  if (uniform?.$4 case final apron? when side != Facing.back) {
    right ? p.rect(apron, 8, 10, 1, 5) : p.rect(apron, 4, 11, 5, 4);
  }
  if (look.job == Job.chef) {
    p.rect(ink, 3, 0, 7, 6);
    p.rect(ink, 2, 1, 9, 3);
    p.rect(0xFFFFFFFF, 3, 1, 7, 3);
    p.rect(0xFFFFFFFF, 4, 4, 5, 2);
    p.rect(0xFFDDE3EC, 4, 5, 5, 1);
  } else if (uniform?.$3 ?? (look.hat == null ? null : _bright[look.hat!]) case final cap?) {
    p.rect(ink, 3, 2, 7, 1);
    p.rect(cap, 3, 3, 7, 3);
    p.rect(ink, 2, 6, 9, 1);
    p.rect(cap, right ? 6 : 3, 5, right ? 6 : 7, 1);
  }
  if (look.longHair && side != Facing.right) {
    p.rect(hair, 2, 9, 1, 3);
    p.rect(hair, 10, 9, 1, 3);
    if (side == Facing.back) p.rect(hair, 4, 9, 5, 3);
  }
  return p;
}

Pix paintBalloon(int color) {
  final p = Pix(10, 18);
  p.rect(ink, 4, 8, 1, 9);
  p.balls(4, 4, const [(0, 0, 3)], [0xFFFFFFFF, _bright[color], _bright[color]], ink);
  return p;
}

const _flagColors = {
  'r': 0xFFE0394B,
  'w': 0xFFFFFFFF,
  'b': 0xFF2F55A4,
  's': 0xFF5FB4E8,
  'g': 0xFF2F8F4A,
  'y': 0xFFFFD23F,
  'o': 0xFFFF9A3C,
  'k': ink,
  'm': 0xFF8A2846,
};

/// The small flag a tourist waves.
Pix paintFlag(Nation nation) {
  final p = Pix(12, 18);
  p.rect(ink, 0, 0, 12, 8);
  p.rect(0xFFB98352, 0, 1, 1, 16);
  p.draw(Pix.art(nation.flag.split('/'), _flagColors), 2, 1);
  return p;
}

/// The way into the park on a sunny day, with room for a title on its sign. The
/// gate stands in the middle of the picture; the path from it leads down to
/// the lower edge.
Pix paintGate(int width, int height) {
  final p = Pix(width, height), mid = width ~/ 2, horizon = gateHeight - 16;
  for (final (i, c) in const [0xFF6FC3F2, 0xFF8AD0F5, 0xFFA8DEF8, 0xFFC9ECFA, 0xFFE6F7F5].indexed) {
    p.rect(c, 0, i * 24, width, horizon - i * 24);
  }
  const clouds = [0xFFFFFFFF, 0xFFFFFFFF, 0xFFDDF0FA];
  for (final (x, y) in const [(-70, 20), (64, 14), (-128, 40), (132, 46), (-210, 16), (214, 22), (-290, 44), (300, 40)]) {
    p.balls(mid + x, y, const [(-9, 2, 5), (0, -1, 7), (9, 2, 5)], clouds, 0xFFC4E4F5);
  }
  for (var x = -360; x <= 360; x += 72) {
    p.balls(mid + x + 20, horizon + 2, const [(-30, 6, 20), (2, 2, 22), (34, 8, 18)],
        const [0xFF9ED98B, 0xFF84C97C, 0xFF6DB56C], 0xFF5C9F62);
  }
  final ground = Pix(width, height - horizon);
  _paintGround(ground, Zone.farm, 2);
  p.draw(ground, 0, horizon);
  final (main, speckle, edge) = _path[Zone.farm]!;
  for (var y = horizon; y < height; y++) {
    // Wider the nearer it comes.
    final half = 26 + (y - horizon) * 30 ~/ (height - horizon);
    for (var x = mid - half; x < mid + half; x++) {
      final rim = x < mid - half + 2 || x >= mid + half - 2;
      p.dot(rim ? edge : (_speck(x, y, 12, .4, 1) ? speckle : main), x, y);
    }
  }
  for (final (x, y) in const [(-84, 4), (84, 4), (-118, 10), (120, 10), (-160, 3), (160, 3), (-204, 9), (206, 9), (-250, 4), (250, 4)]) {
    _plant(p, x.abs() < 100 ? Zone.farm : Zone.forest, mid + x, horizon + y);
  }
  for (final x in const [-66, 57]) {
    _gatePost(p, mid + x, 40, horizon + 4);
  }
  p.rect(ink, mid - 88, 34, 176, 34);
  p.rect(0xFFFFC83D, mid - 87, 35, 174, 32);
  p.rect(0xFFFFE9A0, mid - 87, 35, 174, 3);
  p.rect(0xFFE09A1E, mid - 87, 64, 174, 3);
  for (final x in const [-62, 62]) {
    _bush(p, mid + x, horizon + 12, _leaves);
  }
  for (final (x, y) in const [(-40, 14), (42, 15), (-76, 158), (-70, 226), (80, 204)]) {
    _flowers(p, mid + x, horizon + y);
  }
  _plant(p, Zone.farm, mid + 80, horizon + 188);
  _bush(p, mid - 80, horizon + 206, _leaves);
  return p;
}

/// Where the grass in front of the gate begins, and the room for a title.
const gateHeight = 132;
const gateSign = (top: 36, width: 168, height: 29);

/// One of the two posts that carry the sign, from [top] down to the ground.
void _gatePost(Pix p, int x, int top, int ground) {
  p.rect(ink, x - 1, top + 4, 12, ground - top - 4);
  p.rect(0xFFC4485A, x, top + 5, 10, ground - top - 6);
  p.rect(0xFFE8737A, x, top + 5, 3, ground - top - 6);
  p.rect(ink, x - 3, top, 16, 6);
  p.rect(0xFFFFC83D, x - 2, top + 1, 14, 4);
}

/// The park gate at dusk with room for a title on its sign.
Pix paintEvening() {
  final p = Pix(192, 132);
  for (final (i, c) in const [0xFF3B3A78, 0xFF5A4A94, 0xFF8C5DA6, 0xFFD8789A, 0xFFFFAB7A].indexed) {
    p.rect(c, 0, const [0, 22, 42, 60, 74][i], 192, 40);
  }
  for (final (x, y) in const [(20, 10), (52, 20), (88, 8), (130, 16), (168, 9), (108, 28)]) {
    p.rect(0xFFFFF3C9, x, y, 2, 2);
  }
  const hills = [0xFF5D4D8C, 0xFF5D4D8C, 0xFF4A3F78];
  p.balls(30, 104, const [(-30, 8, 20), (4, 4, 20), (36, 10, 18)], hills, 0xFF3F356A);
  p.balls(156, 104, const [(-34, 10, 18), (0, 2, 20), (34, 8, 20)], hills, 0xFF3F356A);
  p.rect(0xFF3F7A5C, 0, 100, 192, 32);
  for (var y = 100; y < 132; y++) {
    for (var x = 0; x < 192; x++) {
      if (softNoise(x, y, 24, 8, 3) > .6) p.dot(0xFF4A8A66, x, y);
    }
  }
  p.rect(0xFFC79A76, 70, 100, 52, 32);
  p.rect(0xFFA87C62, 68, 100, 2, 32);
  p.rect(0xFFA87C62, 122, 100, 2, 32);
  for (final x in const [52, 130]) {
    _gatePost(p, x, 48, 103);
  }
  p.rect(ink, 44, 34, 106, 16);
  p.rect(0xFFFFC83D, 45, 35, 104, 14);
  p.rect(0xFFFFE08A, 45, 35, 104, 3);
  for (final x in const [24, 170]) {
    p.rect(ink, x - 1, 74, 4, 30);
    p.rect(ink, x - 5, 64, 12, 11);
    p.rect(0xFFFFE9A0, x - 4, 65, 10, 9);
    p.rect(0xFFFFFFFF, x - 1, 67, 4, 5);
  }
  const dusk = [0xFF5AA577, 0xFF3F7A5C, 0xFF2E5C4C];
  _bush(p, 14, 112, dusk);
  _bush(p, 182, 112, dusk);
  return p;
}
