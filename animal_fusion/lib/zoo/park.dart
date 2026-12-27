import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'crowd.dart';
import 'daylight.dart';
import 'icons.dart';
import 'opinions.dart';
import 'pix_cache.dart';
import 'pixels.dart';
import 'scenery.dart';
import 'sprites.dart';
import 'zoo.dart';

/// The zoo with everything that moves in it.
class Park extends ChangeNotifier {
  Park(this.zoo, {Random? random}) {
    final r = random ?? Random();
    crowds = {for (final z in Zone.values) z: Crowd(zoo, z, r)};
  }

  final Zoo zoo;
  late final Map<Zone, Crowd> crowds;

  /// Seconds of animation shown so far.
  double time = 0;

  void step(double dt) {
    time += dt;
    zoo.pass(dt);
    for (final c in crowds.values) {
      c.step(dt);
    }
    notifyListeners();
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
    final scale = min(size.width / pageWidth, size.height / pageHeight);
    final width = size.width / scale, height = size.height / scale;
    return PageFit._(
        scale, width.ceil(), height.ceil(), (width - pageWidth) ~/ 2, min(height - pageHeight, 28).floor());
  }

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
    final crowd = park.crowds[zone]!, pens = park.zoo.pensIn(zone), light = Daylight.at(park.zoo.hour);
    for (final pen in pens) {
      final look = (zone, pen.index, pen.locked, pen.shownDecor.map((d) => d.index).join(' '));
      _draw(canvas, _cache.image(look, () => paintPen(pen)), penLeft(pen.index), penTop(pen.index));
    }
    if (light.shade > 0) {
      canvas.drawPath(_shadowsOfThings(pens, light), _shadowPaint(light));
    }
    for (final pen in pens) {
      _pen(canvas, crowd, pen, light);
    }
    final people = [...crowd.visitors]..sort((a, b) => a.y.compareTo(b.y));
    for (final t in lampPosts) {
      _draw(canvas, _cache.image((zone, t.kind), () => paintThing(zone, t.kind)), t.x - thingFoot.x, t.y - thingFoot.y);
    }
    for (final v in people) {
      _visitor(canvas, v, light);
    }
    _shine(canvas, light);
    for (final pen in pens.where((p) => p.sleepsAt(park.zoo.hour))) {
      final beat = (_time * .8 + pen.index * .37) % 2;
      _draw(canvas, _cache.image(('sleep', beat < 1), () => _paintSleep(beat < 1)), penLeft(pen.index) + 34,
          penTop(pen.index) + 14 - (beat * 2).floor());
    }
    for (final v in people) {
      if (v.moodTime > 0 && v.verdict != null) _thought(canvas, v, v.verdict!);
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
  Path _shadowsOfThings(List<Pen> pens, Daylight light) {
    final key = (light.step, [for (final p in pens) p.locked ? '-' : p.shownDecor.map((d) => d.index).join(' ')].join(','));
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

  void _pen(Canvas canvas, Crowd crowd, Pen pen, Daylight light) {
    final x = penLeft(pen.index), y = penTop(pen.index), lake = zone == Zone.lake;
    if (pen.animal case final animal?) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(x + 3, y + 1, penWidth - 6, penHeight - 1), doAntiAlias: false);
      for (final (i, s) in crowd.strollersIn(pen).indexed) {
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

  void _visitor(Canvas canvas, Visitor v, Daylight light) {
    final step = v.route.isEmpty ? 0 : 1 + (_time * 5 + v.id).floor() % 2;
    final facing = v.facing == Facing.left ? Facing.right : v.facing;
    final image = _poses(v.look)[(facing, step)];
    if (image == null) return;
    _draw(canvas, _cache.image('small shadow', () => Pix(11, 5)..shadow(5, 2, 5, 2)), v.x - 5, v.y - 3);
    _shadow(canvas, light, ('visitor', v.look.child), () {
      final shape = paintVisitor(v.look, Facing.front, 0);
      return Silhouette.of(shape, 6, shape.height - 1);
    }, v.x, v.y - 1);
    final x = v.x.roundToDouble(), y = v.y.roundToDouble() - image.height;
    if (v.facing == Facing.left) {
      canvas.save();
      canvas.translate(x + 7, y);
      canvas.scale(-1, 1);
      _draw(canvas, image, 0, 0);
      canvas.restore();
    } else {
      _draw(canvas, image, x - 6, y);
    }
    if (v.taste.nation case final nation?) {
      _draw(canvas, _cache.image(nation, () => paintFlag(nation)), x + 4, y - 4 + (_time * 1.5 + v.id).floor() % 2);
    } else if (v.look.balloon case final balloon?) {
      _draw(canvas, _cache.image(('balloon', balloon), () => paintBalloon(balloon)), x + 4,
          y - 6 + (_time * 1.5 + v.id).floor() % 2);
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

  void _thought(Canvas canvas, Visitor v, Verdict verdict) {
    final mood = verdict.mood, icon = verdict.mainTopic?.icon ?? PixIcon.dots, rise = v.moodTime > 2.8 ? 0 : 2;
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

  static Pix _paintPop(int coins) {
    final text = Pix.art(
        coins == 5
            ? const ['....###', '.#..#..', '###.##.', '.#....#', '....##.']
            : const ['....##.', '.#....#', '###..#.', '.#..#..', '....###'],
        const {'#': 0xFFFFD75E});
    final p = Pix(9, 7);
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
