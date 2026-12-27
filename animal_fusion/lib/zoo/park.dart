import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'buildings.dart';
import 'crowd.dart';
import 'daylight.dart';
import 'icons.dart';
import 'pix_cache.dart';
import 'pixels.dart';
import 'scenery.dart';
import 'shops.dart';
import 'sprites.dart';
import 'staff.dart';
import 'team.dart';
import 'walker.dart';
import 'zoo.dart';

/// The zoo with everything that moves in it.
class Park extends ChangeNotifier {
  Park(this.zoo, {Random? random}) : _random = random ?? Random();

  final Zoo zoo;
  final Random _random;
  late final crowds = {for (final z in Zone.values) z: Crowd(zoo, z, _random)};
  late final team = Team(zoo, crowds, _random);
  final _strollers = <Pen, List<Stroller>>{};

  /// The zone on screen.
  final shown = ValueNotifier(Zone.values.first);

  /// Seconds of animation shown so far.
  double time = 0;

  void step(double dt) {
    time += dt;
    zoo.pass(dt);
    for (final pen in zoo.filled) {
      for (final s in strollersIn(pen)) {
        s.step(dt, _random, asleep: pen.sleepsAt(zoo.hour));
      }
    }
    for (final c in crowds.values) {
      c.step(dt);
    }
    team.step(dt);
    notifyListeners();
  }

  /// The two animals of a pen.
  List<Stroller> strollersIn(Pen pen) => _strollers.putIfAbsent(pen, () => [Stroller(0), Stroller(1)..rest = 1.5]);

  @override
  void dispose() {
    shown.dispose();
    super.dispose();
  }
}

/// Keeps the park moving while [child] is on screen.
class ParkTicker extends StatefulWidget {
  const ParkTicker({super.key, required this.park, required this.child});

  final Park park;
  final Widget child;

  @override
  State<ParkTicker> createState() => _ParkTickerState();
}

class _ParkTickerState extends State<ParkTicker> with SingleTickerProviderStateMixin {
  static const _frame = Duration(milliseconds: 50);

  late final Ticker _ticker = createTicker(_tick)..start();
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker;
  }

  void _tick(Duration now) {
    final passed = now - _last;
    if (passed < _frame) return;
    _last = now;
    // A long gap means the park was off screen: pick up where it was.
    widget.park.step(min(passed.inMicroseconds / 1e6, .1));
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// How a zone page fits a screen: whole pens, with more ground around them
/// where the screen has a different shape.
class PageFit {
  const PageFit._(this.scale, this.width, this.height, this.left, this.top);

  factory PageFit(Size size) {
    final scale = min(size.width / pageWidth, size.height / (pageHeight + _margin));
    final width = size.width / scale, height = size.height / scale;
    return PageFit._(
        scale, width.ceil(), height.ceil(), (width - pageWidth) ~/ 2, min(height - pageHeight, 28).floor());
  }

  /// Room above the first pens for the buttons in the corners.
  static const _margin = 14;

  /// The page with a wide border of ground, for looking at one pen.
  const PageFit.closeUp(this.scale) : width = pageWidth + 80, height = pageHeight + 60, left = 40, top = 30;

  Size get size => Size(width * scale, height * scale);

  /// Screen points per zoo pixel.
  final double scale;
  final int width;
  final int height;
  final int left;
  final int top;

  Rect penRect(int index) => Rect.fromLTWH(
      (left + penLeft(index)) * scale, (top + penTop(index)) * scale, penWidth * scale, penHeight * scale);
}

/// Paints a zone and its crowd.
class ZonePainter extends CustomPainter {
  ZonePainter(this.park, this.zone, this.fit) : super(repaint: Listenable.merge([park, PixCache.instance]));

  final Park park;
  final Zone zone;
  final PageFit fit;

  static final _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  static final _people = Expando<Map<(Facing, int), ui.Image>>();
  static final _shapes = <Object, Silhouette>{};
  static final _standing = <Zone, (Object, Path)>{};

  PixCache get _cache => PixCache.instance;
  double get _time => park.time;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.scale(fit.scale);
    _draw(canvas, _cache.image((zone, fit.width, fit.height), () => paintZone(zone, fit.width, fit.height, fit.left, fit.top)), 0, 0);
    canvas.translate(fit.left.toDouble(), fit.top.toDouble());
    final zoo = park.zoo, crowd = park.crowds[zone]!, pens = zoo.pensIn(zone), light = Daylight.at(zoo.hour);
    final lots = zone == Zone.plaza ? zoo.lots : const <Lot>[];
    for (final lot in lots) {
      final look = ('lot', lot.index, lot.shownShop == null, lot.shownDecor.toList().indexOf(Decor.pond));
      _draw(canvas, _cache.image(look, () => paintLot(lot)), penLeft(lot.index), penTop(lot.index));
    }
    for (final pen in pens) {
      final look = (zone, pen.index, pen.locked, pen.shownDecor.map((d) => d.index).join(' '));
      _draw(canvas, _cache.image(look, () => paintPen(pen)), penLeft(pen.index), penTop(pen.index));
    }
    if (light.shade > 0) {
      canvas.drawPath(_shadowsOfThings(pens, lots, light), _shadowPaint(light));
    }
    for (final pen in pens) {
      _pen(canvas, pen, light);
    }
    for (final lot in lots) {
      _lot(canvas, lot);
    }
    for (final m in zoo.litter[zone]!) {
      _draw(canvas, _cache.image(m.kind, () => paintTrash(m.kind)), m.x - 4, m.y - 6);
    }
    final people = [...crowd.visitors, ...park.team.workersIn(zone)]..sort((a, b) => a.y.compareTo(b.y));
    for (final t in lampPosts) {
      _draw(canvas, _cache.image((zone, t.kind), () => paintThing(zone, t.kind)), t.x - thingFoot.x, t.y - thingFoot.y);
    }
    for (final w in people) {
      _person(canvas, w, light);
    }
    _shine(canvas, light);
    for (final pen in pens.where((p) => p.sleepsAt(park.zoo.hour))) {
      final beat = (_time * .8 + pen.index * .37) % 2;
      _draw(canvas, _cache.image(('sleep', beat < 1), () => _paintSleep(beat < 1)), penLeft(pen.index) + 34,
          penTop(pen.index) + 14 - (beat * 2).floor());
    }
    for (final v in crowd.visitors) {
      if (v.moodTime > 0) _thought(canvas, v);
    }
    for (final p in crowd.pops) {
      _draw(canvas, _cache.image(('pop', p.coins), () => _paintPop(p.coins)), p.x + 4, p.y - 11 - p.age * 8);
    }
  }

  void _draw(Canvas canvas, ui.Image? image, num x, num y) {
    if (image == null) return;
    canvas.drawImage(image, Offset(x.roundToDouble(), y.roundToDouble()), _paint);
  }

  static Paint _shadowPaint(Daylight light) => Paint()
    ..isAntiAlias = false
    ..color = Color.fromRGBO(30, 34, 62, .34 * light.shade);

  /// Shadows of everything that stands still, in one piece so that they do not
  /// darken each other.
  Path _shadowsOfThings(List<Pen> pens, List<Lot> lots, Daylight light) {
    String items(Plot p) => p.shownDecor.map((d) => d.index).join(' ');
    final key = (light.step, [
      for (final p in pens) p.locked ? '-' : items(p),
      for (final l in lots) '${l.shownShop?.index} ${items(l)}',
    ].join(','));
    if (_standing[zone] case (final known, final path) when known == key) return path;
    final all = Path();
    void cast(Thing t, [int x = 0, int y = 0]) {
      final shape = _shapes[(zone, t.kind)] ??= Silhouette.of(paintThing(zone, t.kind), thingFoot.x, thingFoot.y);
      all.addPath(shape.shadow(light), Offset(x + t.x + .0, y + t.y + .0));
    }

    backTrees.forEach(cast);
    for (final pen in pens.where((p) => !p.locked)) {
      for (final t in thingsIn(pen)) {
        cast(t, penLeft(pen.index), penTop(pen.index));
      }
    }
    for (final lot in lots) {
      final x = penLeft(lot.index), y = penTop(lot.index);
      for (final t in thingsBeside(lot)) {
        cast(t, x, y);
      }
      if (lot.shownShop case final kind?) {
        final shape = _shapes[kind] ??= Silhouette.of(paintShop(kind, 0), thingFoot.x, thingFoot.y);
        all.addPath(shape.shadow(light), Offset(x + shopFoot.x + .0, y + shopFoot.y + .0));
      }
    }
    lampPosts.forEach(cast);
    _standing[zone] = (key, all);
    return all;
  }

  /// Throws the shadow of a shape standing at ([x], [y]).
  void _shadow(Canvas canvas, Daylight light, Object key, Silhouette Function() shape, num x, num y,
      {bool mirrored = false}) {
    if (light.shade == 0) return;
    final path = (_shapes[key] ??= shape()).shadow(light, mirrored: mirrored);
    canvas
      ..save()
      ..translate(x.roundToDouble(), y.roundToDouble())
      ..drawPath(path, _shadowPaint(light))
      ..restore();
  }

  /// Colours the finished scene by the time of day and lights the lamps.
  void _shine(Canvas canvas, Daylight light) {
    final page = Rect.fromLTWH(-fit.left - 1, -fit.top - 1, fit.width + 2, fit.height + 2);
    canvas.drawRect(
        page,
        Paint()
          ..color = light.glare
          ..blendMode = BlendMode.plus);
    if (light.lamps == 0) {
      canvas.drawRect(
          page,
          Paint()
            ..color = light.tint
            ..blendMode = BlendMode.multiply);
      return;
    }
    final lit = Paint()
      ..filterQuality = FilterQuality.none
      ..color = Color.fromRGBO(255, 255, 255, light.lamps);
    void onLamps(Paint paint, ui.Image? image) {
      if (image == null) return;
      for (final t in lampPosts) {
        canvas.drawImage(image, Offset(t.x + .0 - image.width ~/ 2, t.y + .0 - lampHeight - image.height ~/ 2), paint);
      }
    }

    canvas.saveLayer(page, Paint()..blendMode = BlendMode.multiply);
    canvas.drawRect(page, Paint()..color = light.tint);
    canvas.translate(0, lampHeight - 6);
    onLamps(Paint.from(lit)..blendMode = BlendMode.plus, _cache.image('glow', paintGlow));
    canvas.restore();
    onLamps(lit, _cache.image('lamp light', paintLampLight));
  }

  void _lot(Canvas canvas, Lot lot) {
    final x = penLeft(lot.index), y = penTop(lot.index);
    if (lot.shownShop case final kind?) {
      final turning = kind == ShopKind.carousel && lot.isOpen && park.zoo.isOpen;
      final frame = turning ? (_time * 4).floor() % carouselFrames : 0;
      _draw(canvas, _cache.image((kind, lot.colour, frame), () => paintShop(kind, lot.colour, frame)),
          x + shopFoot.x - thingFoot.x, y + shopFoot.y - thingFoot.y);
      if (lot.isDirty) {
        final rising = (_time * 2).floor().isEven;
        _draw(canvas, _cache.image(('stench', rising), () => paintStench(rising)), x + 27, y + 15);
      }
    } else {
      _draw(canvas, _cache.icon(PixIcon.plus), x + 35, y + 22 - (_time * 2).floor() % 2);
    }
    if (lot.shownDecor.isNotEmpty) {
      final key = ('beside', lot.shownDecor.map((d) => d.index).join(' '));
      _draw(canvas, _cache.image(key, () => paintBeside(lot)), x - 20, y - 10);
    }
  }

  void _pen(Canvas canvas, Pen pen, Daylight light) {
    final x = penLeft(pen.index), y = penTop(pen.index), lake = zone == Zone.lake;
    if (pen.animal case final animal?) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(x + 3, y + 1, penWidth - 6, penHeight - 1), doAntiAlias: false);
      for (final (i, s) in park.strollersIn(pen).indexed) {
        final sea = animal.isSea && lake;
        final frame = s.walking ? 1 + (_time * 5 + i).floor() % 2 : (animal.isSea ? (_time * 2).floor() % 2 : 0);
        final hop = pen.performs && !pen.sleepsAt(park.zoo.hour) ? _hop(pen.index * .9 + i * 2.3) : 0;
        final foot = y + (lake ? const [40, 49] : const [42, 49])[i], bob = sea ? (_time * 1.5 + i).floor() % 2 : 0;
        if (!lake) {
          _draw(canvas, _cache.image('shadow', () => Pix(21, 7)..shadow(10, 3, 10, 3)), x + s.x - 9, foot - 4);
          _shadow(canvas, light, (animal.id, frame),
              () => Silhouette.of(drawSprite(lookOf(animal), frame), spriteWidth ~/ 2, spriteHeight - 1), x + s.x, foot,
              mirrored: s.facingRight);
        }
        final image = _cache.sprite(animal, frame);
        if (image != null) {
          canvas.save();
          canvas.translate((x + s.x).roundToDouble(), (foot + bob - hop).toDouble());
          if (s.facingRight) canvas.scale(-1, 1);
          // Land animals stand a little way into the water.
          final visible = spriteHeight - (lake && !sea ? 4.0 : 1.0);
          canvas.drawImageRect(image, Rect.fromLTWH(0, 0, spriteWidth + 0.0, visible),
              Rect.fromLTWH(-spriteWidth / 2, 1 - visible, spriteWidth + 0.0, visible), _paint);
          canvas.restore();
        }
        if (lake) {
          final still = (_time * 2).floor().isEven;
          _draw(canvas, _cache.image(('ripple', sea, still), () => _paintRipple(sea ? 24 : 18, still)),
              x + s.x - (sea ? 12 : 9), foot - (sea ? 5 : 0));
        }
      }
      canvas.restore();
    } else {
      _draw(canvas, _cache.icon(pen.locked ? PixIcon.lock : PixIcon.plus), x + 35,
          y + 13 - (pen.locked ? 0 : (_time * 2).floor() % 2));
    }
    final glass = lake || zone == Zone.snow;
    _draw(canvas, _cache.image(('fence', glass), () => paintFence(glass: glass)), x, y + penHeight - 12);
    if (pen.animal case final animal? when park.zoo.hasSign(animal)) {
      _draw(canvas, _cache.icon(PixIcon.sign), x + penWidth - 14, y + penHeight - 9);
    }
  }

  /// Height of a clever animal's jump, two in a row every few seconds.
  int _hop(double offset) {
    final t = (_time + offset) % 5;
    return t < 1 ? (sin(t * 2 * pi).abs() * 6).round() : 0;
  }

  void _person(Canvas canvas, Walker w, Daylight light) {
    final look = w.look, step = w.route.isEmpty ? 0 : 1 + (_time * 5 + w.phase).floor() % 2, left = w.facing == Facing.left;
    final image = _poses(look)[(left ? Facing.right : w.facing, step)];
    if (image == null) return;
    _draw(canvas, _cache.image('small shadow', () => Pix(11, 5)..shadow(5, 2, 5, 2)), w.x - 5, w.y - 3);
    _shadow(canvas, light, ('visitor', look.child), () {
      final shape = paintVisitor(look, Facing.front, 0);
      return Silhouette.of(shape, 6, shape.height - 1);
    }, w.x, w.y - 1);
    final x = w.x.roundToDouble(), y = w.y.roundToDouble() - image.height;
    void mirrored(ui.Image? image, double dx, double dy) {
      canvas.save();
      canvas.translate(x + 1, y);
      if (left) canvas.scale(-1, 1);
      _draw(canvas, image, dx, dy);
      canvas.restore();
    }

    left ? mirrored(image, -6, 0) : _draw(canvas, image, x - 6, y);
    switch (w) {
      case final Worker worker when !worker.atCounter && w.facing != Facing.back:
        final job = worker.person.job, tool = _cache.image(('tool', job), () => paintTool(job)), side = w.facing != Facing.front;
        final swing = worker.sweeping ? (_time * 4).floor() % 2 * 3 : 0;
        switch (job) {
          case Job.cleaner:
            mirrored(tool, 3.0 - swing + (side ? 1 : 0), 4);
          case Job.photo:
            mirrored(tool, side ? 1 : -4, 10);
          case _:
            mirrored(tool, side ? 1 : -5, 9);
        }
      case Visitor(:final taste):
        final sway = (_time * 1.5 + w.phase).floor() % 2;
        if (taste.nation case final nation?) {
          _draw(canvas, _cache.image(nation, () => paintFlag(nation)), x + 4, y - 4 + sway);
        } else if (look.balloon case final balloon?) {
          _draw(canvas, _cache.image(('balloon', balloon), () => paintBalloon(balloon)), x + 4, y - 6 + sway);
        }
      case _:
    }
  }

  /// All pictures of one visitor. They are asked for together, so nobody
  /// flickers on turning round, and kept with the visitor so that they go when
  /// the visitor does.
  Map<(Facing, int), ui.Image> _poses(VisitorLook look) {
    final known = _people[look] ??= {};
    if (known.length == 9) return known;
    for (final facing in const [Facing.front, Facing.back, Facing.right]) {
      for (var step = 0; step < 3; step++) {
        if (known.containsKey((facing, step))) continue;
        final key = (look, facing, step);
        final ready = _cache.image(key, () => paintVisitor(look, facing, step));
        if (ready == null) continue;
        known[(facing, step)] = ready;
        _cache.drop(key);
      }
    }
    return known;
  }

  void _thought(Canvas canvas, Visitor v) {
    final (:icon, :mood) = v.thought!;
    final rise = v.moodTime > 2.8 ? 0 : 2;
    final bubble = _cache.image(('thought', icon, mood), () => _paintThought(icon.paint(), mood));
    _draw(canvas, bubble, v.x - 8, v.y - (v.look.child ? 36 : 38) - rise);
  }

  /// A bubble with what they think about, and a heart or a broken one for how
  /// they like it.
  static Pix _paintThought(Pix icon, Mood mood) {
    const w = 17, h = 18;
    final p = Pix(w + 4, h), fill = const {
      Mood.love: 0xFFFFEEF2,
      Mood.okay: 0xFFFFFFFF,
      Mood.dislike: 0xFFDDE5F6,
    }[mood]!;
    p.rect(ink, 1, 3, w - 2, 13);
    p.rect(ink, 0, 4, w, 11);
    p.rect(fill, 1, 4, w - 2, 11);
    p.rect(ink, 6, 16, 4, 1);
    p.rect(fill, 7, 15, 2, 1);
    p.rect(ink, 7, 17, 2, 1);
    p.draw(icon, (w - icon.width) ~/ 2, 4 + (11 - icon.height) ~/ 2);
    if (mood != Mood.okay) p.draw((mood == Mood.love ? PixIcon.heart : PixIcon.broken).paint(), w - 3, 0);
    return p;
  }

  /// One or two letters Z.
  static Pix _paintSleep(bool one) {
    final p = Pix(14, 13);
    void z(int x, int y, int size) {
      for (final (c, grow) in const [(ink, 1), (0xFFFFFFFF, 0)]) {
        for (var i = 0; i < size; i++) {
          for (final (a, b) in [(i, 0), (i, size - 1), (size - 1 - i, i)]) {
            p.rect(c, x + a - grow, y + b - grow, 1 + 2 * grow, 1 + 2 * grow);
          }
        }
      }
    }

    z(1, 8, 4);
    if (!one) z(8, 1, 5);
    return p;
  }

  static Pix _paintRipple(int width, bool wide) {
    final p = Pix(width, 3), o = wide ? 0 : 1;
    p.rect(0xFFE9F8FF, o, 0, width - 2 * o, 1);
    p.rect(0xFFA5DCF8, 4 - o, 2, width - 8 + 2 * o, 1);
    return p;
  }

  static const _digits = [
    ['###', '#.#', '#.#', '#.#', '###'],
    ['.#.', '##.', '.#.', '.#.', '###'],
    ['##.', '..#', '.#.', '#..', '###'],
    ['##.', '..#', '.#.', '..#', '##.'],
    ['#.#', '#.#', '###', '..#', '..#'],
    ['###', '#..', '##.', '..#', '##.'],
    ['.##', '#..', '###', '#.#', '###'],
    ['###', '..#', '.#.', '.#.', '.#.'],
    ['###', '#.#', '###', '#.#', '###'],
    ['###', '#.#', '###', '..#', '##.'],
  ];

  /// "+" and the number of coins.
  static Pix _paintPop(int coins) {
    final rows = ['...', '.#.', '###', '.#.', '...'];
    for (final digit in '$coins'.split('')) {
      for (var y = 0; y < 5; y++) {
        rows[y] += '.${_digits[int.parse(digit)][y]}';
      }
    }
    final text = Pix.art(rows, const {'#': 0xFFFFD75E}), p = Pix(text.width + 2, 7);
    for (var y = 0; y < text.height; y++) {
      for (var x = 0; x < text.width; x++) {
        if (!text.isEmptyAt(x, y)) p.rect(ink, x, y, 3, 3);
      }
    }
    return p..draw(text, 1, 1);
  }

  @override
  bool shouldRepaint(ZonePainter old) =>
      old.park != park || old.zone != zone || old.fit.width != fit.width || old.fit.height != fit.height || old.fit.scale != fit.scale;
}
