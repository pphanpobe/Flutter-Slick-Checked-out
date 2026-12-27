import 'pixels.dart';
import 'scenery.dart';
import 'shops.dart';
import 'staff.dart';
import 'walker.dart';
import 'zoo.dart';

/// Colours for a shop: main, light, dark.
const shopPaints = [
  (0xFFEF4766, 0xFFFF8F9C, 0xFFB52A50),
  (0xFFF08A3C, 0xFFFFB878, 0xFFC0622A),
  (0xFFFFC83D, 0xFFFFE08A, 0xFFE09A1E),
  (0xFF58B368, 0xFF9ADB92, 0xFF2F8049),
  (0xFF4F9FE0, 0xFF9CD0F6, 0xFF2F6CB0),
  (0xFFB07ADB, 0xFFD8B2F2, 0xFF7D4CAE),
];

const _tones = {
  'k': ink,
  'w': 0xFFFFFFFF,
  'W': 0xFFE3E8EE,
  'r': 0xFFEF4766,
  'R': 0xFFFF8F9C,
  'd': 0xFFB52A50,
  'y': 0xFFFFC83D,
  'Y': 0xFFFFE08A,
  'o': 0xFFF08A3C,
  'O': 0xFFFFB878,
  'g': 0xFF58B368,
  'G': 0xFF9ADB92,
  'b': 0xFF4F9FE0,
  'B': 0xFF9CD0F6,
  'p': 0xFFFF9EC4,
  'P': 0xFFFFD0E2,
  'u': 0xFFB07ADB,
  'n': 0xFFB98352,
  'N': 0xFF8A5A3A,
  's': 0xFFF7EBD3,
  'S': 0xFFDCC7A4,
  'e': 0xFFA9B2BA,
  'E': 0xFF6B7480,
  'c': 0xFF7A4A30,
};

void _art(Pix p, int x, int y, List<String> rows) => p.draw(Pix.art(rows, _tones), x, y);

/// Awning with stripes in the colour of the shop.
void _awning(Pix p, int x, int y, int w, int h, (int, int, int) paint) {
  final (main, light, dark) = paint;
  p.rect(ink, x, y, w, h - 1);
  for (var i = 0; i < w - 2; i++) {
    final stripe = (i ~/ 6).isEven, end = i % 6 == 0 || i % 6 == 5;
    final foot = h - (end ? 3 : 2);
    p.rect(stripe ? main : 0xFFFFFFFF, x + 1 + i, y + 1, 1, foot);
    p.rect(stripe ? light : 0xFFFFFFFF, x + 1 + i, y + 1, 1, 2);
    p.rect(stripe ? dark : 0xFFD9DEE8, x + 1 + i, y + foot - 1, 1, 2);
    p.rect(ink, x + 1 + i, y + foot + 1, 1, 1);
  }
}

/// An open stall: a dark room behind a counter, under an awning.
void _stall(Pix p, int x, int y, (int, int, int) paint, int room, void Function() goods, ShopKind kind) {
  p.shadow(x, y, 25, 3);
  p.rect(ink, x - 23, y - 31, 47, 32);
  p.rect(room, x - 22, y - 31, 45, 31);
  p.rect(mix(room, 0xFF000000, .22), x - 22, y - 25, 45, 3);
  goods();
  for (final post in [x - 22, x + 20]) {
    p.rect(0xFFD9A873, post, y - 28, 3, 28);
    p.rect(ink, post + (post < x ? 3 : -1), y - 28, 1, 17);
  }
  // The counter.
  p.rect(ink, x - 24, y - 13, 49, 14);
  p.rect(0xFFF7EBD3, x - 23, y - 12, 47, 2);
  p.rect(0xFFB98352, x - 22, y - 9, 45, 9);
  for (var i = 0; i < 45; i += 9) {
    p.rect(0xFFD9A873, x - 22 + i, y - 9, 1, 9);
    p.rect(0xFF8A5A3A, x - 14 + i, y - 9, 1, 9);
  }
  _awning(p, x - 25, y - 38, 51, 13, paint);
  _sign(p, x, y - 38, kind, paint);
}

/// A round board with what is sold on it.
void _sign(Pix p, int x, int y, ShopKind kind, (int, int, int) paint) {
  final icon = kind.icon.paint();
  p.ellipse(ink, x, y + 3, 9, 8);
  p.ellipse(0xFFFFF6DF, x, y + 3, 8, 7);
  p.draw(icon, x - icon.width ~/ 2, y + 3 - icon.height ~/ 2);
}

void _juice(Pix p, int x, int y, (int, int, int) paint) => _stall(p, x, y, paint, 0xFF7C5B7E, () {
      const bottle = ['.kk.', '.kk.', 'kXxk', 'kXxk', 'kXxk', 'kxxk', 'kkkk'];
      for (final (i, (light, main)) in const [(0xFFFFB878, 0xFFF08A3C), (0xFF9ADB92, 0xFF58B368), (0xFFFF8F9C, 0xFFEF4766), (0xFFFFE08A, 0xFFFFC83D), (0xFFD8B2F2, 0xFFB07ADB)].indexed) {
        p.draw(Pix.art(bottle, {'k': ink, 'X': light, 'x': main}), x - 17 + i * 7, y - 20);
      }
      for (final (a, c) in const [(-16, 0xFFF08A3C), (13, 0xFF9ADB92), (17, 0xFFF08A3C)]) {
        p.balls(x + a, y - 14, const [(0, 0, 2)], [0xFFFFE08A, c, c], ink);
      }
    }, ShopKind.juice);

void _icecream(Pix p, int x, int y, (int, int, int) paint) => _stall(p, x, y, paint, 0xFFFFD0E2, () {
      const scoops = [(0xFFFFFFFF, 0xFFFFF0D0), (0xFFFFD0E2, 0xFFFF9EC4), (0xFFB98352, 0xFF7A4A30), (0xFFC9F2DC, 0xFF7FD0A8), (0xFFFFF3B0, 0xFFFFD75E)];
      for (final (i, (light, main)) in scoops.indexed) {
        final left = x - 17 + i * 7;
        p.balls(left + 3, y - 16, const [(0, 0, 3)], [light, main, main], ink);
        p.rect(ink, left - 1, y - 15, 8, 3);
        p.rect(0xFFE3E8EE, left, y - 15, 6, 2);
      }
    }, ShopKind.icecream);

void _souvenir(Pix p, int x, int y, (int, int, int) paint) => _stall(p, x, y, paint, 0xFFE8C48C, () {
      const plush = ['kk...kk', 'kXk.kXk', '.kXXXk.', 'kXkXkXk', 'kXxkxXk', 'kXxxxXk', '.kkkkk.'];
      for (final (i, (fur, snout)) in const [(0xFFB98352, 0xFFF7EBD3), (0xFFFFFFFF, 0xFFE3E8EE), (0xFFF08A3C, 0xFFFFFFFF), (0xFFFF9EC4, 0xFFFFD0E2), (0xFFA9B2BA, 0xFFE3E8EE)].indexed) {
        p.draw(Pix.art(plush, {'k': ink, 'X': fur, 'x': snout}), x - 18 + i * 7 + i ~/ 2, y - 20);
      }
    }, ShopKind.souvenir);

void _game(Pix p, int x, int y, (int, int, int) paint) => _stall(p, x, y, paint, 0xFF8FCBEF, () {
      for (final a in const [-13, 0, 13]) {
        for (final (r, c) in const [(6, ink), (5, 0xFFEF4766), (3, 0xFFFFFFFF), (1, 0xFFEF4766)]) {
          p.ellipse(c, x + a, y - 19, r, r);
        }
      }
      for (final (a, c) in const [(-7, 0xFFFFC83D), (6, 0xFF58B368)]) {
        p.balls(x + a, y - 14, const [(0, 0, 1)], [c, c, c], ink);
      }
    }, ShopKind.game);

/// A booth with a painted landscape to stand in front of, and the camera.
void _photo(Pix p, int x, int y, (int, int, int) paint) {
  final (main, light, dark) = paint;
  p.shadow(x, y, 25, 3);
  p.rect(ink, x - 23, y - 31, 47, 32);
  p.rect(0xFF9CD0F6, x - 22, y - 31, 45, 31);
  p.rect(0xFFCDEBFF, x - 22, y - 16, 45, 6);
  p.balls(x + 9, y - 19, const [(0, 0, 3)], const [0xFFFFF3B0, 0xFFFFD75E, 0xFFFFC83D], 0xFFF0A53C);
  for (var i = -22; i < 23; i++) {
    final hill = 10 + (4 * noise(i ~/ 6, 1, 2)).round() + (i.abs() < 8 ? 2 : 0);
    p.rect(0xFF7CC56A, x + i, y - hill, 1, hill);
    p.rect(0xFFA8E08C, x + i, y - hill, 1, 1);
  }
  // An elephant on the canvas.
  _art(p, x - 11, y - 14, const [
    '.kkkkkkk..kkk.',
    'keeeeeeekkeeek',
    'keeeeeeekeekek',
    'keeeeeeekeeeek',
    'keeeeeeeekkkek',
    'keekkkeek..kek',
    'keek.keek..kk.',
    'kkkk.kkkk.....',
  ]);
  p.rect(0xFFD9A873, x - 22, y - 3, 45, 3);
  p.rect(ink, x - 22, y - 4, 45, 1);
  // Curtains.
  for (var i = 0; i < 9; i++) {
    final h = 26 - (i > 5 ? (i - 5) * 3 : 0);
    for (final side in [x - 22 + i, x + 22 - i]) {
      p.rect(i % 3 == 0 ? dark : (i % 3 == 1 ? light : main), side, y - 27, 1, h);
      p.rect(ink, side, y - 27 + h, 1, 1);
    }
  }
  _awning(p, x - 25, y - 38, 51, 12, paint);
  _sign(p, x, y - 38, ShopKind.photo, paint);
  _art(p, x + 11, y - 13, const [
    '..kkk....',
    'kkkkkkkk.',
    'kEEEEEkek',
    'kEEEEEkek',
    'kkkkkkkk.',
    '...kk....',
    '..k.kk...',
    '..k..k...',
    '.k...kk..',
    '.k....k..',
    'k.....k..',
    'k......k.',
  ]);
}

void _toilet(Pix p, int x, int y, (int, int, int) paint) {
  final (main, light, dark) = paint;
  p.shadow(x, y, 25, 3);
  p.rect(ink, x - 23, y - 30, 47, 31);
  p.rect(0xFFF4F8FB, x - 22, y - 30, 45, 30);
  for (var j = 0; j < 30; j += 5) {
    p.rect(0xFFD5E3EC, x - 22, y - 30 + j, 45, 1);
    for (var i = (j ~/ 5).isEven ? 0 : 4; i < 45; i += 8) {
      p.rect(0xFFD5E3EC, x - 22 + i, y - 30 + j, 1, 5);
    }
  }
  p.rect(main, x - 22, y - 5, 45, 5);
  p.rect(light, x - 22, y - 5, 45, 1);
  for (final (at, door, shade, figure) in [
    (x - 17, 0xFF4F9FE0, 0xFF2F6CB0, const ['.www.', '.www.', 'wwwww', 'wwwww', '.www.', '.w.w.', '.w.w.']),
    (x + 5, 0xFFF07AA8, 0xFFC04E80, const ['.www.', '.www.', '.www.', 'wwwww', 'wwwww', '.w.w.', '.w.w.']),
  ]) {
    p.rect(ink, at - 1, y - 21, 14, 22);
    p.rect(door, at, y - 20, 12, 20);
    p.rect(shade, at + 10, y - 20, 2, 20);
    p.rect(0xFFFFE08A, at + 9, y - 10, 1, 2);
    _art(p, at + 3, y - 17, figure);
  }
  // A flat roof with a rim.
  p.rect(ink, x - 25, y - 36, 51, 8);
  p.rect(main, x - 24, y - 35, 49, 6);
  p.rect(light, x - 24, y - 35, 49, 2);
  p.rect(dark, x - 24, y - 30, 49, 1);
  _sign(p, x, y - 38, ShopKind.toilet, paint);
}

void _restaurant(Pix p, int x, int y, (int, int, int) paint) {
  final (main, light, dark) = paint;
  p.shadow(x, y, 25, 3);
  // The chimney.
  p.rect(ink, x + 11, y - 43, 8, 14);
  p.rect(0xFFC9795A, x + 12, y - 42, 6, 13);
  p.rect(0xFFA85A42, x + 12, y - 39, 6, 1);
  p.rect(0xFFA85A42, x + 12, y - 35, 6, 1);
  p.rect(ink, x - 22, y - 23, 45, 24);
  p.rect(0xFFFFF0D2, x - 21, y - 23, 43, 23);
  p.rect(0xFFEBD3A4, x - 21, y - 23, 43, 3);
  for (final beam in [x - 21, x + 20]) {
    p.rect(0xFFB98352, beam, y - 23, 2, 23);
  }
  p.rect(0xFFB98352, x - 21, y - 3, 43, 3);
  for (final side in [x - 17, x + 7]) {
    p.rect(ink, side, y - 17, 11, 11);
    p.rect(0xFFFFD75E, side + 1, y - 16, 9, 9);
    p.rect(0xFFFFF3B0, side + 1, y - 16, 4, 4);
    p.rect(ink, side + 5, y - 16, 1, 9);
    p.rect(ink, side + 1, y - 12, 9, 1);
    p.rect(ink, side - 1, y - 6, 13, 3);
    p.rect(main, side, y - 5, 11, 1);
  }
  p.rect(ink, x - 5, y - 16, 11, 17);
  p.rect(0xFF8A5A3A, x - 4, y - 15, 9, 15);
  p.rect(0xFFB98352, x - 4, y - 15, 9, 1);
  p.rect(0xFFFFE9A0, x - 2, y - 13, 5, 5);
  p.rect(0xFFFFE08A, x + 3, y - 6, 1, 2);
  // A roof of tiles.
  for (var i = 0; i < 15; i++) {
    final w = 14 + (i * .85).round();
    p.rect(ink, x - w - 1, y - 37 + i, 2 * w + 3, 1);
    for (var j = -w; j <= w; j++) {
      final edge = i % 4 == 3, seam = (j + (i ~/ 4).isOdd.toInt * 3) % 6 == 0;
      p.dot(edge || seam ? dark : (i % 4 == 0 ? light : main), x + j, y - 37 + i);
    }
  }
  p.rect(ink, x - 15, y - 38, 31, 1);
  p.rect(ink, x - 27, y - 22, 55, 1);
  _sign(p, x, y - 34, ShopKind.food, paint);
}

extension on bool {
  int get toInt => this ? 1 : 0;
}

const _horse = [
  '......kk..',
  '.....kXXk.',
  'k....kXkXk',
  'xk.kkxXXkk',
  'xkkXXXXk..',
  '.kXXXXXk..',
  '..kXkkXk..',
  '..kk..kk..',
];

/// Frames in which the horses go round.
const carouselFrames = 6;

void _carousel(Pix p, int x, int y, (int, int, int) paint, int frame) {
  final (main, light, dark) = paint;
  p.shadow(x, y, 25, 4);
  p.ellipse(ink, x, y - 4, 25, 5);
  p.ellipse(dark, x, y - 5, 24, 4);
  p.ellipse(0xFFF7EBD3, x, y - 6, 23, 3);
  p.rect(ink, x - 5, y - 29, 11, 23);
  p.rect(0xFFFFE08A, x - 4, y - 29, 9, 23);
  p.rect(0xFFFFFFFF, x - 2, y - 29, 2, 23);
  const coats = [(0xFFFFFFFF, 0xFFFFC83D), (0xFFD9A873, 0xFF7A4A30), (0xFFC9D3E0, 0xFF4F9FE0), (0xFFFFD0E2, 0xFFEF4766)];
  for (final (i, (coat, mane)) in coats.indexed) {
    // Sixteen steps from left to right, then out of sight round the back.
    final at = (i * 14 + frame * 14 / carouselFrames) % 56 - 27;
    if (at < -22 || at > 18) continue;
    final bob = ((frame + i * 2) % carouselFrames < carouselFrames / 2 ? 0 : 1), left = (x + at).round();
    p.rect(ink, left + 4, y - 28, 1, 22);
    p.rect(0xFFFFE9A0, left + 5, y - 28, 1, 22);
    p.draw(Pix.art(_horse, {'k': ink, 'X': coat, 'x': mane}), left, y - 17 + bob);
  }
  // The canopy.
  for (var i = 0; i < 12; i++) {
    final w = 3 + i * 2;
    p.rect(ink, x - w - 1, y - 40 + i, 2 * w + 3, 1);
    for (var j = -w; j <= w; j++) {
      final stripe = ((j / (w + 1)) * 3.5 + 3.5).floor().isEven;
      p.dot(stripe ? (i < 3 ? light : main) : 0xFFFFFFFF, x + j, y - 40 + i);
    }
  }
  p.rect(ink, x - 26, y - 28, 53, 5);
  for (var i = 0; i < 51; i++) {
    p.rect((i ~/ 3).isEven ? 0xFFFFE08A : dark, x - 25 + i, y - 27, 1, 3);
  }
  p.balls(x, y - 42, const [(0, 0, 2)], const [0xFFFFF3B0, 0xFFFFC83D, 0xFFE09A1E], ink);
}

/// A shop on its own, standing at [thingFoot].
Pix paintShop(ShopKind kind, int colour, [int frame = 0]) {
  final p = Pix(56, 52), paint = shopPaints[colour];
  final (:x, :y) = thingFoot;
  switch (kind) {
    case ShopKind.toilet:
      _toilet(p, x, y, paint);
    case ShopKind.juice:
      _juice(p, x, y, paint);
    case ShopKind.icecream:
      _icecream(p, x, y, paint);
    case ShopKind.souvenir:
      _souvenir(p, x, y, paint);
    case ShopKind.photo:
      _photo(p, x, y, paint);
    case ShopKind.game:
      _game(p, x, y, paint);
    case ShopKind.food:
      _restaurant(p, x, y, paint);
    case ShopKind.carousel:
      _carousel(p, x, y, paint, frame);
  }
  return p;
}

/// Where the shop stands on its lot.
const shopFoot = (x: 40, y: 47);

/// The decorations beside a shop.
List<Thing> thingsBeside(Lot lot) {
  const spots = [(x: 10, y: 50), (x: 70, y: 50)];
  return [
    for (final (i, d) in lot.shownDecor.indexed)
      if (kindOf(d) case final kind?) (kind: kind, x: spots[i].x, y: spots[i].y),
  ];
}

/// The paved ground of a lot with what stands on it, except for the shop.
Pix paintLot(Lot lot) {
  final p = Pix(penWidth, penHeight);
  for (var y = 0; y < penHeight; y++) {
    for (var x = 0; x < penWidth; x++) {
      final row = y ~/ 6, brick = (x + (row.isOdd ? 6 : 0)) ~/ 12, seam = y % 6 == 0 || (x + (row.isOdd ? 6 : 0)) % 12 == 0;
      final tone = noise(brick, row, lot.index + 3);
      p.dot(seam ? 0xFFCFA98C : (tone > .7 ? 0xFFF2D6B8 : (tone < .2 ? 0xFFE0BC9C : 0xFFEACBAB)), x, y);
    }
  }
  p.rect(0xFFB48A70, 0, 0, penWidth, 1);
  p.rect(0xFFB48A70, 0, 0, 1, penHeight);
  p.rect(0xFFB48A70, penWidth - 1, 0, 1, penHeight);
  for (final (i, d) in lot.shownDecor.indexed) {
    if (d == Decor.pond) pool(p, i == 0 ? 12 : 67, 45, 9, 4);
  }
  if (lot.shownShop == null) {
    // Marked out for a shop.
    for (var i = 0; i < 48; i += 6) {
      p.rect(0xFFFFFFFF, 16 + i, 12, 4, 1);
      p.rect(0xFFFFFFFF, 16 + i, 47, 4, 1);
    }
    for (var i = 0; i < 36; i += 6) {
      p.rect(0xFFFFFFFF, 16, 12 + i, 1, 4);
      p.rect(0xFFFFFFFF, 64, 12 + i, 1, 4);
    }
  }
  return p;
}

/// Decorations in front of the shop's corners.
Pix paintBeside(Lot lot) {
  final p = Pix(penWidth + 40, penHeight + 10);
  for (final t in thingsBeside(lot)) {
    putThing(p, Zone.plaza, t.kind, t.x + 20, t.y + 10);
  }
  return p;
}

const _trash = {
  Trash.cup: ['.kkk..', 'kwrwkk', '.kwrwk', '..kkk.'],
  Trash.bottle: ['kk.....', 'kBbbkk.', 'kBbbbbk', '.kkkkk.'],
  Trash.peel: ['..kk...', '.kyyk..', 'kyYYyk.', 'kykYkyk', '.k.k.k.'],
  Trash.bag: ['.k.k...', 'kwkwk..', 'kWwwWk.', 'kwwWwk.', '.kkkk..'],
  Trash.paper: ['.kkkk.', 'kwwWwk', 'kWwwwk', '.kkkk.'],
};

/// A piece of litter; it lies in the middle of the bottom edge.
Pix paintTrash(Trash kind) {
  final art = Pix.art(_trash[kind]!, _tones), p = Pix(9, 7);
  p.shadow(4, 5, 4, 1);
  return p..draw(art, (9 - art.width) ~/ 2, 6 - art.height);
}

/// Bad air over a toilet that needs cleaning.
Pix paintStench(bool rising) {
  final p = Pix(26, 9);
  for (final (i, x) in const [3, 12, 21].indexed) {
    for (var y = 0; y < 8; y++) {
      final sway = ((y + (rising ? 2 : 0) + i) ~/ 2).isEven ? 0 : 1;
      p.rect(0xFF6E8A3A, x + sway, y, 2, 1);
      p.rect(0xFFB5D45A, x + sway, y, 1, 1);
    }
  }
  return p;
}

/// What an employee carries, seen from the front or the side, with the hand in
/// the middle.
Pix paintTool(Job job) => switch (job) {
      Job.cleaner => Pix.art(const [
          '...kk..',
          '...nk..',
          '...nk..',
          '...nk..',
          '...nk..',
          '...nk..',
          '...nk..',
          '...nk..',
          '...nk..',
          '..kkkk.',
          '.krrrrk',
          '.kyYyyk',
          'kyYyYyk',
          'kyYyYyk',
          'kkkkkkk',
        ], _tones),
      Job.photo => Pix.art(const ['..kkk....', 'kkkkkkkkk', 'kEEkBkEyk', 'kEEkbkEEk', 'kkkkkkkkk'], _tones),
      _ => Pix.art([
          ...switch (job) {
            Job.juice => const ['..k...k...k', '.kwk.kwk.kw', '.kok.kgk.kr', '.kok.kgk.kr'],
            Job.icecream => const ['.kkk.kkk.kk', 'kpPkkwskkcn', '.knk.knk.kn', '..k...k...k'],
            Job.souvenir => const ['kk.kk.kkkkk', 'knknk.krryk', 'knnnk.krryk', 'kknkk.kkkkk'],
            Job.game => const ['.kkk.kkk.kk', 'krRkkbBkkyY', 'krrkkbbkkyy', '.kkk.kkk.kk'],
            Job.carousel => const ['...........', '.kkkkkkkkk.', '.kYykYykYk.', '.kYykYykYk.'],
            _ => const ['...........', '.kkkk.kkkk.', 'krrrrkggggk', 'kwswskwswsk'],
          },
          'kkkkkkkkkkk',
          'kNnnnnnnnNk',
          '.kkkkkkkkk.',
        ], _tones),
    };

/// Shirt with its light side, cap and apron of each uniform.
const uniforms = {
  Job.cleaner: (0xFF3FA66B, 0xFF7FD39A, 0xFF2F8049, null),
  Job.juice: (0xFFF08A3C, 0xFFFFB878, 0xFFF08A3C, 0xFFFFFFFF),
  Job.icecream: (0xFFFF9EC4, 0xFFFFD0E2, 0xFFFF7FB0, 0xFFFFFFFF),
  Job.souvenir: (0xFF8E62C4, 0xFFC39AE6, 0xFF7D4CAE, 0xFFFFE08A),
  Job.game: (0xFF4F9FE0, 0xFF9CD0F6, 0xFFEF4766, 0xFFFFC83D),
  Job.carousel: (0xFFEF4766, 0xFFFF8F9C, 0xFFFFC83D, null),
  Job.photo: (0xFF4A5578, 0xFF7D8FB3, 0xFF35264A, null),
  Job.chef: (0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFE3E8EE),
};
