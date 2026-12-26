import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'creature.dart';
import 'soft_canvas.dart';
import 'species.dart';

const _ink = Color(0xFF2B2630);

Color _shade(Color c, double amount) =>
    Color.lerp(c, amount < 0 ? const Color(0xFF1D1830) : Colors.white, amount.abs())!;

/// Where the other parts attach to each kind of body, on a 200x200 canvas.
class _Rig {
  const _Rig(this.rect, this.head, this.tail, this.back);
  final Rect rect;
  final Offset head;
  final Offset tail;
  final Offset back;
}

const _rigs = <BodyKind, _Rig>{
  BodyKind.quad: _Rig(Rect.fromLTWH(38, 96, 100, 62), Offset(134, 84), Offset(44, 116), Offset(80, 100)),
  BodyKind.tall: _Rig(Rect.fromLTWH(38, 106, 86, 52), Offset(136, 58), Offset(42, 124), Offset(74, 110)),
  BodyKind.low: _Rig(Rect.fromLTWH(30, 118, 112, 54), Offset(140, 112), Offset(38, 148), Offset(82, 124)),
  BodyKind.upright: _Rig(Rect.fromLTWH(58, 98, 84, 84), Offset(100, 74), Offset(68, 160), Offset(100, 126)),
  BodyKind.bird: _Rig(Rect.fromLTWH(42, 92, 92, 66), Offset(128, 78), Offset(50, 122), Offset(84, 106)),
  BodyKind.fish: _Rig(Rect.fromLTWH(28, 92, 120, 70), Offset(132, 100), Offset(36, 126), Offset(80, 98)),
  BodyKind.snake: _Rig(Rect.fromLTWH(36, 126, 118, 54), Offset(112, 70), Offset(44, 160), Offset(108, 100)),
  BodyKind.tentacles: _Rig(Rect.fromLTWH(58, 100, 84, 50), Offset(100, 78), Offset(62, 126), Offset(100, 112)),
};

class CreaturePainter extends CustomPainter {
  CreaturePainter(this.creature);

  final Creature creature;

  Look get _head => creature.head.look;
  Look get _coat => creature.coat.look;
  Look get _mark => creature.mark.look;

  late SoftCanvas _c;

  Paint _fill(Color c) => Paint()..color = c;

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    _c = SoftCanvas(canvas);
    canvas.save();
    final s = size.shortestSide / 200;
    canvas.translate((size.width - 200 * s) / 2, (size.height - 200 * s) / 2);
    canvas.scale(s);
    final kind = creature.body.look.body;
    final rig = _rigs[kind]!;
    canvas.drawOval(const Rect.fromLTWH(34, 178, 128, 14), _fill(const Color(0x22000000)));
    _paintBackBehind(rig);
    _paintTail(rig);
    _paintBody(kind, rig);
    _paintBackFront(kind, rig);
    _paintHead(rig.head);
    canvas.restore();
  }

  // ---- body ----

  void _paintBody(BodyKind kind, _Rig rig) {
    final base = _coat.base;
    final far = _shade(base, -0.16);
    final own = creature.body.look;
    final r = rig.rect;
    final body = Path();
    switch (kind) {
      case BodyKind.quad:
        _leg(56, 140, 14, 178, far);
        _leg(112, 140, 14, 178, far);
        body.addRRect(RRect.fromRectAndRadius(r, const Radius.circular(30)));
        body.addPath(_legPath(44, 136, 17, 184), Offset.zero);
        body.addPath(_legPath(102, 136, 17, 184), Offset.zero);
      case BodyKind.tall:
        _leg(54, 140, 10, 178, far);
        _leg(104, 140, 10, 178, far);
        body.addRRect(RRect.fromRectAndRadius(r, const Radius.circular(24)));
        body.addPath(_legPath(43, 136, 12, 186), Offset.zero);
        body.addPath(_legPath(94, 136, 12, 186), Offset.zero);
        body.addPolygon(const [Offset(92, 124), Offset(122, 62), Offset(146, 66), Offset(123, 138)], true);
      case BodyKind.low:
        for (final x in [52.0, 112.0]) {
          _c.drawOval(Rect.fromCenter(center: Offset(x + 12, 170), width: 30, height: 18), _fill(far));
        }
        body.addOval(r);
        for (final x in [54.0, 108.0]) {
          body.addOval(Rect.fromCenter(center: Offset(x, 174), width: 32, height: 20));
        }
      case BodyKind.upright:
        for (final x in [78.0, 122.0]) {
          _c.drawOval(Rect.fromCenter(center: Offset(x, 180), width: 36, height: 17), _fill(far));
        }
        body.addOval(r);
      case BodyKind.bird:
        final leg = _stroke(own.beakColor, 5);
        for (final x in [80.0, 100.0]) {
          _c.drawLine(Offset(x, 150), Offset(x, 182), leg);
          _c.drawLine(Offset(x, 182), Offset(x + 11, 184), leg);
        }
        body.addOval(r);
        body.addPolygon(const [Offset(96, 104), Offset(108, 76), Offset(146, 82), Offset(130, 136)], true);
      case BodyKind.fish:
        final fin = Path()
          ..moveTo(98, 148)
          ..quadraticBezierTo(92, 182, 64, 184)
          ..quadraticBezierTo(66, 164, 74, 148)
          ..close();
        _c.drawPath(fin, _fill(far));
        body.moveTo(30, 126);
        body.quadraticBezierTo(62, 86, 112, 88);
        body.quadraticBezierTo(158, 92, 152, 128);
        body.quadraticBezierTo(142, 166, 96, 164);
        body.quadraticBezierTo(54, 160, 30, 126);
      case BodyKind.snake:
        _c.drawOval(Rect.fromLTWH(36, 142, 118, 42), _fill(far));
        body.addOval(const Rect.fromLTWH(48, 124, 94, 40));
        body.addPath(
            Path()
              ..moveTo(96, 146)
              ..quadraticBezierTo(78, 108, 98, 74)
              ..lineTo(126, 74)
              ..quadraticBezierTo(116, 110, 134, 142)
              ..close(),
            Offset.zero);
      case BodyKind.tentacles:
        for (var i = 0; i < 6; i++) {
          final x = 66.0 + i * 13.6;
          final out = (i - 2.5) * 13;
          final p = Path()
            ..moveTo(x, 122)
            ..cubicTo(x + out * .2, 160, x + out * .6, 184, x + out, 178)
            ..quadraticBezierTo(x + out * 1.4, 172, x + out * 1.25, 164);
          _c.drawPath(p, _stroke(i.isEven ? far : base, 14));
        }
        body.addOval(r);
    }
    _c.lit = false;
    _c.drawPath(body, _fill(base));
    _c.save();
    _c.clipPath(body);
    _paintPattern(r.inflate(kind == BodyKind.tall || kind == BodyKind.snake || kind == BodyKind.bird ? 14 : 4), kind);
    _c.lit = true;
    _c.restore();
    _c.glaze(body, body.getBounds());
    _c.shadow(body, rig.head.translate(-3, 13), 46);
    if (kind == BodyKind.upright) {
      final armColor = _pattern == Pattern.twoTone ? _patternColor : far;
      for (final side in [-1.0, 1.0]) {
        _c.save();
        _c.translate(100 + side * 38, 128);
        _c.rotate(side * -0.45);
        _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -16, 18, 44), const Radius.circular(9)), _fill(armColor));
        _c.restore();
      }
    }
  }

  Path _legPath(double x, double top, double w, double bottom) =>
      Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x, top, x + w, bottom), Radius.circular(w * .45)));

  void _leg(double x, double top, double w, double bottom, Color c) => _c.drawPath(_legPath(x, top, w, bottom), _fill(c));

  /// The pattern comes from the mark species; if that one is plain, the coat's
  /// own pattern is redrawn in the mark species' colour so both still show.
  Pattern get _pattern {
    if (_mark.pattern != Pattern.none) return _mark.pattern;
    if (_coat.pattern != Pattern.none) return _coat.pattern;
    return Pattern.belly;
  }

  Color get _patternColor {
    if (creature.mark == creature.coat) {
      return _pattern == Pattern.belly ? _coat.accent : _coat.mark;
    }
    final c = _mark.pattern == Pattern.none
        ? _mark.base
        : _pattern == Pattern.belly
            ? _mark.accent
            : _mark.mark;
    // Keep the markings visible when both species share a colour.
    if ((c.computeLuminance() - _coat.base.computeLuminance()).abs() > 0.06) return c;
    return _shade(c, _coat.base.computeLuminance() > 0.4 ? -0.4 : 0.45);
  }

  void _paintPattern(Rect r, BodyKind kind) {
    final p = _fill(_patternColor);
    switch (_pattern) {
      case Pattern.none:
        break;
      case Pattern.belly:
        _c.drawOval(
            kind == BodyKind.upright
                ? Rect.fromCenter(center: r.center.translate(0, 8), width: r.width * .66, height: r.height * .8)
                : Rect.fromLTWH(r.left + r.width * .12, r.top + r.height * .62, r.width * .84, r.height * .6),
            p);
      case Pattern.spots:
        for (final (x, y, s) in const [(.16, .3, 5.0), (.34, .16, 6.0), (.3, .56, 7.0), (.52, .36, 5.5), (.66, .16, 6.0), (.72, .54, 7.0), (.52, .78, 5.0), (.88, .3, 5.0), (.12, .66, 5.0), (.9, .72, 5.0)]) {
          _c.drawCircle(Offset(r.left + r.width * x, r.top + r.height * y), s, p);
        }
      case Pattern.rosettes:
        final ring = _stroke(_patternColor, 3.6);
        for (final (x, y) in const [(.16, .3), (.36, .2), (.28, .56), (.5, .46), (.62, .18), (.72, .52), (.5, .82), (.86, .28), (.1, .66), (.9, .74)]) {
          final o = Offset(r.left + r.width * x, r.top + r.height * y);
          _c.drawArc(Rect.fromCircle(center: o, radius: 6), x * 9, 4.4, false, ring);
          _c.drawCircle(o, 1.6, p);
        }
      case Pattern.stripes:
        for (var i = 0; i < 7; i++) {
          final x = r.left + r.width * (.1 + i * .14);
          final len = r.height * (i.isEven ? .78 : .58);
          _c.drawPath(
              Path()
                ..moveTo(x - 5, r.top - 2)
                ..quadraticBezierTo(x + 5, r.top + len * .5, x - 2, r.top + len)
                ..quadraticBezierTo(x + 11, r.top + len * .5, x + 5, r.top - 2)
                ..close(),
              p);
        }
        for (final y in [160.0, 172.0]) {
          _c.drawRect(Rect.fromLTWH(20, y, 160, 4), p);
        }
        if (kind == BodyKind.tall) _neckBars(p);
      case Pattern.patches:
        for (final (x, y, s) in const [(.12, .3, 10.0), (.34, .22, 11.0), (.24, .66, 11.0), (.5, .62, 12.0), (.6, .2, 11.0), (.78, .5, 11.0), (.94, .22, 9.0), (.94, .8, 9.0), (.42, .98, 8.0)]) {
          _blob(Offset(r.left + r.width * x, r.top + r.height * y), s, p);
        }
        if (kind == BodyKind.tall) {
          _blob(const Offset(112, 104), 8, p);
          _blob(const Offset(126, 90), 8, p);
          _blob(const Offset(120, 74), 7, p);
        }
      case Pattern.bands:
        for (var i = 0; i < 3; i++) {
          final x = r.left + r.width * (.2 + i * .27);
          _c.drawPath(
              Path()
                ..moveTo(x, r.top - 4)
                ..quadraticBezierTo(x + 14, r.center.dy, x, r.bottom + 30)
                ..lineTo(x + 12, r.bottom + 30)
                ..quadraticBezierTo(x + 26, r.center.dy, x + 12, r.top - 4)
                ..close(),
              p);
        }
        if (kind == BodyKind.tall) _neckBars(p);
      case Pattern.skunk:
        _c.drawOval(Rect.fromLTWH(r.left - 6, r.top - r.height * .1, r.width + 12, r.height * .46), p);
      case Pattern.twoTone:
        _c.drawRect(Rect.fromLTWH(0, r.top - 20, 200, 20 + r.height * (kind == BodyKind.upright ? .42 : .24)), p);
        _c.drawRect(const Rect.fromLTWH(0, 160, 200, 40), p);
    }
  }

  void _neckBars(Paint p) {
    for (final y in [78.0, 92.0, 106.0]) {
      _c.drawRect(Rect.fromLTWH(90, y, 60, 6), p);
    }
  }

  void _blob(Offset o, double s, Paint p) {
    _c.drawPath(
        Path()
          ..addPolygon([
            for (var i = 0; i < 6; i++) o + Offset.fromDirection(i * math.pi / 3 + o.dx, s * (i.isEven ? 1 : .82)),
          ], true),
        p);
  }

  // ---- tail ----

  void _paintTail(_Rig rig) {
    final look = creature.tail.look;
    final base = _shade(_coat.base, -0.08);
    _c.save();
    _c.translate(rig.tail.dx, rig.tail.dy);
    switch (look.tail) {
      case Tail.none:
        break;
      case Tail.tuft:
        _c.drawPath(Path()..moveTo(4, 0)..quadraticBezierTo(-22, 2, -20, 30), _stroke(base, 6));
        _c.drawOval(Rect.fromCenter(center: const Offset(-20, 36), width: 15, height: 22), _fill(look.mark));
      case Tail.puff:
        for (final o in const [Offset(-4, 0), Offset(-10, -6), Offset(-10, 6)]) {
          _c.drawCircle(o, 9, _fill(look.pattern == Pattern.twoTone ? look.base : _shade(look.base, .15)));
        }
      case Tail.curl:
        _c.drawPath(Path()..moveTo(6, 4)..cubicTo(-34, 14, -34, -22, -14, -30), _stroke(base, 10));
        _c.drawPath(Path()..moveTo(-20, -26)..lineTo(-14, -30), _stroke(look.mark, 10));
      case Tail.bushy:
      case Tail.ringed:
        final p = Path()
          ..moveTo(8, 6)
          ..cubicTo(-30, 20, -46, -14, -26, -52)
          ..cubicTo(-10, -44, -2, -24, 8, -10)
          ..close();
        _c.drawPath(p, _fill(look.base));
        _c.save();
        _c.clipPath(p);
        if (look.tail == Tail.ringed) {
          for (final y in [-46.0, -28.0, -10.0, 8.0]) {
            _c.drawOval(Rect.fromCenter(center: Offset(-20, y), width: 60, height: 9), _fill(look.mark));
          }
        } else {
          _c.drawOval(Rect.fromCenter(center: const Offset(-26, -50), width: 40, height: 34), _fill(look.accent));
        }
        _c.restore();
      case Tail.fluke:
        _c.drawPath(
            Path()
              ..moveTo(10, -6)
              ..quadraticBezierTo(-8, -10, -24, -32)
              ..quadraticBezierTo(-32, -10, -18, 0)
              ..quadraticBezierTo(-32, 12, -22, 32)
              ..quadraticBezierTo(-6, 12, 10, 8)
              ..close(),
            _fill(_shade(look.base, -0.1)));
      case Tail.fan:
        for (var i = 0; i < 9; i++) {
          final a = math.pi * (.62 + i * .108);
          final tip = Offset.fromDirection(a, 62) + const Offset(26, -12);
          _c.drawLine(const Offset(26, -6), tip, _stroke(i.isEven ? look.mark : _shade(look.mark, .2), 15));
          _c.drawCircle(tip, 9, _fill(look.accent));
          _c.drawCircle(tip, 5, _fill(look.base));
        }
      case Tail.reptile:
        _c.drawPath(
            Path()
              ..moveTo(16, -16)
              ..quadraticBezierTo(-16, -8, -34, 22)
              ..quadraticBezierTo(-6, 28, 20, 16)
              ..close(),
            _fill(base));
      case Tail.feathers:
        for (final a in [2.75, 3.05, 3.35]) {
          _c.drawLine(const Offset(8, 0), Offset.fromDirection(a, 36), _stroke(_shade(look.base, a == 3.05 ? .12 : -.1), 13));
        }
      case Tail.paddle:
        _c.save();
        _c.rotate(.35);
        final r = RRect.fromRectAndRadius(const Rect.fromLTWH(-46, -13, 56, 26), const Radius.circular(13));
        _c.drawRRect(r, _fill(look.mark));
        _c.clipRRect(r);
        for (var x = -44.0; x < 8; x += 10) {
          _c.drawLine(Offset(x, -14), Offset(x + 12, 14), _stroke(_shade(look.mark, .2), 1.6));
          _c.drawLine(Offset(x + 12, -14), Offset(x, 14), _stroke(_shade(look.mark, .2), 1.6));
        }
        _c.restore();
      case Tail.thick:
        _c.drawPath(Path()..moveTo(12, -2)..quadraticBezierTo(-18, 26, -44, 18), _stroke(base, 17));
    }
    _c.restore();
  }

  // ---- back ----

  void _paintBackBehind(_Rig rig) {
    final look = creature.back.look;
    final o = rig.back;
    if (look.back == Back.wings) {
      _wing(o.translate(16, 0), _shade(look.base, -.2), .35);
    } else if (look.back == Back.fin) {
      _c.drawPath(
          Path()
            ..moveTo(o.dx - 20, o.dy + 14)
            ..quadraticBezierTo(o.dx - 14, o.dy - 26, o.dx - 24, o.dy - 40)
            ..quadraticBezierTo(o.dx + 14, o.dy - 32, o.dx + 24, o.dy + 14)
            ..close(),
          _fill(look.mark.computeLuminance() > .8 ? _shade(look.base, -.12) : look.mark));
    } else if (look.back == Back.hump) {
      _c.drawOval(Rect.fromCenter(center: o.translate(12, 4), width: 74, height: 52), _fill(look.mark));
    } else if (look.back == Back.hood) {
      final h = rig.head;
      final hood = Rect.fromCenter(center: h.translate(0, 12), width: 104, height: 96);
      _c.drawOval(hood, _fill(_shade(look.base, -.12)));
      _c.drawOval(hood.deflate(9), _fill(look.accent));
    } else if (look.back == Back.spikes) {
      final r = rig.rect;
      for (var i = 0; i < 9; i++) {
        final t = i / 8;
        final x = r.left + r.width * (.02 + t * .74);
        final y = r.top + r.height * (.5 - .5 * math.sin(math.pi * (t * .72 + .16)));
        _c.drawPath(
            Path()
              ..moveTo(x - 7, y + 14)
              ..lineTo(x - 7 + (t - .7) * 14, y - 17)
              ..lineTo(x + 11, y + 12)
              ..close(),
            _fill(look.mark));
      }
    }
  }

  void _paintBackFront(BodyKind kind, _Rig rig) {
    final look = creature.back.look;
    final o = rig.back;
    if (look.back == Back.wings) {
      _wing(o.translate(kind == BodyKind.upright || kind == BodyKind.tentacles ? -30 : -6, 8), look.base, 0);
    } else if (look.back == Back.shell) {
      final r = kind == BodyKind.upright || kind == BodyKind.tentacles
          ? Rect.fromCenter(center: rig.rect.center.translate(0, 6), width: 66, height: 62)
          : Rect.fromCenter(center: o.translate(-4, 8), width: 98, height: 58);
      final shell = Path()..addOval(r);
      _c.drawPath(shell, _fill(look.mark));
      _c.save();
      _c.clipPath(shell);
      final plate = _fill(_shade(look.mark, .28));
      for (final (x, y, s) in const [(.5, .42, 13.0), (.22, .4, 10.0), (.78, .4, 10.0), (.36, .82, 9.0), (.64, .82, 9.0), (.36, .04, 9.0), (.64, .04, 9.0)]) {
        _c.drawPath(
            Path()
              ..addPolygon([
                for (var i = 0; i < 6; i++)
                  Offset(r.left + r.width * x, r.top + r.height * y) + Offset.fromDirection(i * math.pi / 3, s),
              ], true),
            plate);
      }
      _c.restore();
    } else if (look.back == Back.spikes && creature.back.id == 'hedgehog') {
      // A coat of quills rather than a single ridge.
      final r = rig.rect;
      final quill = _stroke(look.mark, 3.4);
      for (var row = 0; row < 3; row++) {
        for (var i = 0; i < 7; i++) {
          final p = Offset(r.left + r.width * (.1 + i * .1 + row * .03), r.top + r.height * (.16 + row * .17));
          _c.drawLine(p, p.translate(-7, -10), quill);
        }
      }
    }
  }

  void _wing(Offset o, Color c, double turn) {
    _c.save();
    _c.translate(o.dx, o.dy);
    _c.rotate(turn);
    for (final (a, len, i) in const [(3.0, 34.0, 0), (3.25, 44.0, 1), (3.5, 52.0, 0), (3.75, 56.0, 1)]) {
      final end = Offset.fromDirection(a, len);
      _c.drawLine(Offset.zero, end, _stroke(i == 0 ? _shade(c, -.14) : _shade(c, .1), 18));
    }
    _c.drawCircle(Offset.zero, 15, _fill(c));
    _c.restore();
  }

  // ---- head ----

  void _paintHead(Offset o) {
    _c.save();
    _c.translate(o.dx, o.dy);
    final base = _coat.base;
    final h = _head;
    if (h.mane) {
      for (var i = 0; i < 14; i++) {
        _c.drawCircle(Offset.fromDirection(i * math.pi / 7, 35), 12, _fill(i.isEven ? h.mark : _shade(h.mark, .1)));
      }
    }
    _paintEars(h, base);
    _paintHorns(h);
    final octopus = h.body == BodyKind.tentacles;
    final headRect = octopus
        ? const Rect.fromLTRB(-39, -52, 39, 33)
        : Rect.fromCenter(center: Offset.zero, width: h.snout == Snout.longMuzzle ? 64 : 74, height: 66);
    final head = Path()..addOval(headRect);
    _c.lit = false;
    _c.drawPath(head, _fill(base));
    _c.save();
    _c.clipPath(head);
    if (octopus) {
      for (final (x, y) in const [(-18.0, -38.0), (4.0, -44.0), (22.0, -30.0)]) {
        _c.drawCircle(Offset(x, y), 5, _fill(h.mark));
      }
    }
    _paintMask(h);
    _c.lit = true;
    _c.restore();
    _c.glaze(head, headRect);
    final eyeY = h.snout == Snout.jaws || h.snout == Snout.bigBeak ? -11.0 : -5.0;
    final eyeX = h.snout == Snout.longMuzzle ? 16.0 : 17.0;
    for (final side in [-1.0, 1.0]) {
      final e = Offset(side * eyeX, eyeY);
      _c.drawCircle(e, 9, _fill(Colors.white));
      _c.lit = false;
      _c.drawCircle(e.translate(0, .4), 7.4, _fill(_ink));
      _c.drawOval(Rect.fromCenter(center: e.translate(0, 4), width: 8, height: 5), _fill(const Color(0x55A9C8FF)));
      _c.drawCircle(e.translate(-2.4, -2.6), 2.7, _fill(Colors.white));
      _c.drawCircle(e.translate(2.8, 2.2), 1.2, _fill(Colors.white));
      _c.lit = true;
      _c.drawOval(Rect.fromCenter(center: Offset(side * 27, 9), width: 10, height: 6), _fill(const Color(0x55FF6B81)));
    }
    _paintSnout(h);
    if (h.horn == Horn.nose) {
      _c.drawPath(Path()..moveTo(-9, 10)..quadraticBezierTo(-4, -8, 3, -20)..quadraticBezierTo(8, -4, 9, 10)..close(), _fill(const Color(0xFFF2EAD8)));
      _c.drawPath(Path()..moveTo(-5, -10)..lineTo(1, -27)..lineTo(6, -10)..close(), _fill(const Color(0xFFDCD0B8)));
    }
    if (h.horn == Horn.tusks) {
      for (final side in [-1.0, 1.0]) {
        _c.drawPath(
            Path()
              ..moveTo(side * 9, 16)
              ..quadraticBezierTo(side * 13, 34, side * 15, 42)
              ..quadraticBezierTo(side * 21, 28, side * 18, 15)
              ..close(),
            _fill(const Color(0xFFFFF8E6)));
      }
    }
    _c.restore();
  }

  void _paintEars(Look h, Color base) {
    final inner = _shade(h.accent, -.08);
    for (final side in [-1.0, 1.0]) {
      _c.save();
      _c.scale(side, 1);
      switch (h.ears) {
        case Ears.none:
          break;
        case Ears.round:
          final dark = h.mask == Mask.eyePatch;
          _c.drawCircle(const Offset(26, -25), 13, _fill(dark ? h.mark : _shade(base, -.06)));
          if (!dark) _c.drawCircle(const Offset(26, -24), 7, _fill(inner));
        case Ears.pointed:
          _c.drawPath(Path()..moveTo(8, -26)..lineTo(30, -56)..lineTo(36, -12)..close(), _fill(base));
          _c.drawPath(Path()..moveTo(16, -27)..lineTo(28, -47)..lineTo(31, -20)..close(), _fill(h.mark));
        case Ears.long:
          _c.save();
          _c.translate(17, -28);
          _c.rotate(.22);
          _c.drawOval(const Rect.fromLTWH(-10, -36, 20, 50), _fill(base));
          _c.drawOval(const Rect.fromLTWH(-5, -29, 10, 36), _fill(inner));
          _c.restore();
        case Ears.floppy:
          _c.drawOval(const Rect.fromLTWH(18, -34, 46, 62), _fill(_shade(base, -.08)));
          _c.drawOval(const Rect.fromLTWH(26, -25, 30, 44), _fill(inner));
        case Ears.side:
          _c.save();
          _c.translate(32, -14);
          _c.rotate(-.35);
          _c.drawOval(const Rect.fromLTWH(-6, -9, 32, 18), _fill(base));
          _c.drawOval(const Rect.fromLTWH(1, -5, 20, 10), _fill(inner));
          _c.restore();
        case Ears.fluffy:
          for (final p in const [Offset(36, -20), Offset(28, -30), Offset(44, -28), Offset(44, -14)]) {
            _c.drawCircle(p, 12, _fill(base));
          }
          _c.drawCircle(const Offset(37, -21), 10, _fill(h.accent));
        case Ears.tufts:
          _c.drawPath(Path()..moveTo(8, -28)..quadraticBezierTo(26, -34, 34, -54)..quadraticBezierTo(38, -30, 32, -12)..close(), _fill(h.mark));
      }
      _c.restore();
    }
  }

  void _paintHorns(Look h) {
    const bone = Color(0xFFE6D3AE);
    if (h.horn == Horn.crest) {
      final peacock = h.pattern == Pattern.belly;
      for (final (a, len) in const [(-2.15, 26.0), (-1.85, 32.0), (-1.55, 34.0), (-1.25, 30.0)]) {
        final from = const Offset(0, -24);
        final to = from + Offset.fromDirection(a, len);
        _c.drawLine(from, to, _stroke(h.mark, peacock ? 3 : 9));
        if (peacock) _c.drawCircle(to, 5, _fill(h.accent));
      }
    } else if (h.horn == Horn.plume) {
      for (final o in const [Offset(-10, -32), Offset(0, -38), Offset(10, -32)]) {
        _c.drawCircle(o, 10, _fill(h.pattern == Pattern.twoTone ? _shade(h.mark, .1) : h.base));
      }
    }
    for (final side in [-1.0, 1.0]) {
      _c.save();
      _c.scale(side, 1);
      switch (h.horn) {
        case Horn.antlers:
          final p = Path()
            ..moveTo(12, -26)
            ..quadraticBezierTo(18, -46, 34, -58)
            ..moveTo(17, -39)
            ..lineTo(12, -56)
            ..moveTo(24, -49)
            ..lineTo(40, -46);
          _c.drawPath(p, _stroke(const Color(0xFFC9A271), 6));
        case Horn.palmate:
          _c.drawLine(const Offset(12, -24), const Offset(30, -38), _stroke(bone, 8));
          _c.drawPath(
              Path()
                ..moveTo(24, -34)
                ..lineTo(28, -60)
                ..lineTo(36, -48)
                ..lineTo(44, -62)
                ..lineTo(48, -46)
                ..lineTo(60, -50)
                ..quadraticBezierTo(58, -26, 30, -28)
                ..close(),
              _fill(bone));
        case Horn.buffalo:
          _c.drawPath(
              Path()
                ..moveTo(20, -30)
                ..quadraticBezierTo(48, -26, 44, -54)
                ..quadraticBezierTo(64, -20, 28, -12)
                ..close(),
              _fill(bone));
        case Horn.ossicones:
          _c.drawLine(const Offset(10, -26), const Offset(14, -48), _stroke(h.base, 7));
          _c.drawCircle(const Offset(14, -49), 6.5, _fill(h.mark));
        case Horn.none || Horn.nose || Horn.crest || Horn.plume || Horn.tusks:
          break;
      }
      _c.restore();
    }
  }

  void _paintMask(Look h) {
    switch (h.mask) {
      case Mask.none:
        break;
      case Mask.eyePatch:
        for (final side in [-1.0, 1.0]) {
          _c.save();
          _c.translate(side * 18, -3);
          _c.rotate(side * .5);
          _c.drawOval(Rect.fromCenter(center: Offset.zero, width: 23, height: 29), _fill(h.mark));
          _c.restore();
        }
      case Mask.bandit:
        _c.drawOval(const Rect.fromLTWH(-40, 4, 80, 40), _fill(h.accent));
        for (final side in [-1.0, 1.0]) {
          _c.drawOval(Rect.fromCenter(center: Offset(side * 20, -3), width: 34, height: 24), _fill(h.mark));
        }
      case Mask.stripes:
        for (final x in [-13.0, 0.0, 13.0]) {
          _c.drawPath(Path()..moveTo(x - 4, -36)..lineTo(x * .7, -15)..lineTo(x + 4, -36)..close(), _fill(h.mark));
        }
        for (final side in [-1.0, 1.0]) {
          _c.drawPath(Path()..moveTo(side * 40, 0)..lineTo(side * 26, 6)..lineTo(side * 40, 9)..close(), _fill(h.mark));
        }
      case Mask.lightFace:
        _c.drawOval(const Rect.fromLTWH(-30, -20, 34, 34), _fill(h.accent));
        _c.drawOval(const Rect.fromLTWH(-4, -20, 34, 34), _fill(h.accent));
        _c.drawOval(const Rect.fromLTWH(-24, -4, 48, 36), _fill(h.accent));
      case Mask.whiteFace:
        for (final side in [-1.0, 1.0]) {
          _c.drawOval(Rect.fromCenter(center: Offset(side * 27, 14), width: 36, height: 34), _fill(h.accent));
        }
        _c.drawOval(const Rect.fromLTWH(-15, 10, 30, 28), _fill(h.accent));
    }
  }

  void _paintSnout(Look h) {
    final ink = _stroke(_ink, 2.4);
    void nose([double y = 9, double w = 11]) =>
        _c.drawOval(Rect.fromCenter(center: Offset(0, y), width: w, height: w * .7), _fill(_ink));
    void smile(double y, [double w = 7]) {
      _c.drawArc(Rect.fromLTWH(-w, y - 4, w, 8), 0, math.pi, false, ink);
      _c.drawArc(Rect.fromLTWH(0, y - 4, w, 8), 0, math.pi, false, ink);
    }

    final beak = _fill(h.beakColor);
    final beakDark = _fill(_shade(h.beakColor, -.22));
    switch (h.snout) {
      case Snout.cat:
        _c.drawCircle(const Offset(-7, 15), 9.5, _fill(h.accent));
        _c.drawCircle(const Offset(7, 15), 9.5, _fill(h.accent));
        _c.drawPath(Path()..moveTo(-6, 7)..lineTo(6, 7)..lineTo(0, 13)..close(), _fill(const Color(0xFFC9566B)));
        smile(16);
        for (final side in [-1.0, 1.0]) {
          _c.drawLine(Offset(side * 15, 14), Offset(side * 35, 11), _stroke(const Color(0x882B2630), 1.4));
          _c.drawLine(Offset(side * 15, 18), Offset(side * 34, 20), _stroke(const Color(0x882B2630), 1.4));
        }
      case Snout.muzzle:
        _c.drawOval(const Rect.fromLTWH(-15, 3, 30, 25), _fill(h.accent));
        nose();
        smile(16, 6);
      case Snout.longMuzzle:
        final dark = h.mask == Mask.stripes;
        _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-19, 6, 38, 34), const Radius.circular(17)), _fill(dark ? h.mark : h.accent));
        final n = _fill(dark ? h.accent : _ink);
        _c.drawOval(Rect.fromCenter(center: const Offset(-8, 20), width: 5, height: 7), n);
        _c.drawOval(Rect.fromCenter(center: const Offset(8, 20), width: 5, height: 7), n);
        _c.drawArc(const Rect.fromLTWH(-7, 25, 14, 8), 0, math.pi, false, _stroke(dark ? h.accent : _ink, 2.2));
      case Snout.trunk:
        final p = Path()
          ..moveTo(0, 8)
          ..cubicTo(0, 36, -4, 56, 16, 54)
          ..quadraticBezierTo(26, 52, 25, 43);
        _c.drawPath(p, _stroke(_shade(_coat.base, -.14), 17));
        for (final y in [18.0, 27.0, 36.0]) {
          _c.drawLine(Offset(-6, y), Offset(6, y), _stroke(_shade(_coat.base, -.3), 1.8));
        }
      case Snout.beak:
        _c.drawPath(Path()..moveTo(-11, 7)..quadraticBezierTo(0, 1, 11, 7)..lineTo(0, 24)..close(), beak);
        _c.drawLine(const Offset(-8, 11), const Offset(8, 11), _stroke(beakDark.color, 1.8));
      case Snout.hookBeak:
        _c.drawPath(Path()..moveTo(-10, 6)..quadraticBezierTo(0, -4, 10, 6)..quadraticBezierTo(10, 18, 0, 28)..quadraticBezierTo(-10, 18, -10, 6)..close(), beak);
        _c.drawCircle(const Offset(-4, 7), 1.6, beakDark);
        _c.drawCircle(const Offset(4, 7), 1.6, beakDark);
      case Snout.bigBeak:
        _c.drawPath(Path()..moveTo(-16, 4)..cubicTo(-6, -12, 58, -8, 58, 34)..quadraticBezierTo(30, 26, -10, 24)..close(), beak);
        _c.drawPath(Path()..moveTo(46, 8)..quadraticBezierTo(58, 18, 58, 34)..quadraticBezierTo(48, 30, 40, 29)..close(), _fill(_ink));
        _c.drawPath(Path()..moveTo(-12, 14)..quadraticBezierTo(24, 14, 42, 22), _stroke(beakDark.color, 2));
      case Snout.longBeak:
        _c.drawPath(Path()..moveTo(-7, 6)..quadraticBezierTo(30, 14, 52, 52)..quadraticBezierTo(22, 32, -4, 20)..close(), beak);
      case Snout.duckBill:
        _c.drawOval(const Rect.fromLTWH(-25, 6, 50, 25), beak);
        _c.drawArc(const Rect.fromLTWH(-19, 10, 38, 15), .25, math.pi - .5, false, _stroke(beakDark.color, 2.4));
        _c.drawCircle(const Offset(-5, 12), 1.8, beakDark);
        _c.drawCircle(const Offset(5, 12), 1.8, beakDark);
      case Snout.jaws:
        _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-30, 1, 60, 33), const Radius.circular(16)), _fill(_shade(_coat.base, .1)));
        _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-24, 13, 48, 15), const Radius.circular(8)), _fill(const Color(0xFF8E2F44)));
        for (var i = 0; i < 6; i++) {
          final x = -21.0 + i * 7;
          _c.drawPath(Path()..moveTo(x, 13)..lineTo(x + 7, 13)..lineTo(x + 3.5, 21)..close(), _fill(Colors.white));
        }
        _c.drawCircle(const Offset(-6, 7), 2, _fill(_ink));
        _c.drawCircle(const Offset(6, 7), 2, _fill(_ink));
      case Snout.bigNose:
        _c.drawOval(const Rect.fromLTWH(-17, 0, 34, 29), _fill(h.accent));
        _c.drawOval(const Rect.fromLTWH(-8.5, -2, 17, 19), _fill(_ink));
        _c.drawArc(const Rect.fromLTWH(-7, 16, 14, 8), 0.2, math.pi - .4, false, ink);
      case Snout.smile:
        _c.drawPath(Path()..moveTo(-22, 11)..quadraticBezierTo(0, 28, 22, 11), ink);
        _c.drawCircle(const Offset(-4, 6), 1.6, _fill(_ink));
        _c.drawCircle(const Offset(4, 6), 1.6, _fill(_ink));
      case Snout.teeth:
        _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-7, 18, 14, 14), const Radius.circular(3)), _fill(const Color(0xFFFFC27A)));
        _c.drawLine(const Offset(0, 20), const Offset(0, 31), _stroke(const Color(0xFFC98A45), 1.4));
        _c.drawOval(const Rect.fromLTWH(-17, 3, 34, 19), _fill(h.accent));
        nose();
      case Snout.simple:
        _c.drawArc(const Rect.fromLTWH(-8, 6, 16, 13), 0.1, math.pi - .2, false, ink);
    }
  }

  @override
  bool shouldRepaint(CreaturePainter old) => old.creature != creature;
}

class CreatureView extends StatelessWidget {
  const CreatureView(this.creature, {super.key, this.size, this.silhouette = false});

  final Creature creature;
  final double? size;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    Widget view = RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: CreaturePainter(creature)));
    if (silhouette) {
      view = ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFFB9C4B8), BlendMode.srcIn), child: view);
    }
    return Semantics(
      image: true,
      label: silhouette ? 'สัตว์ที่ยังไม่เจอ' : creature.name,
      child: SizedBox(width: size, height: size, child: view),
    );
  }
}
