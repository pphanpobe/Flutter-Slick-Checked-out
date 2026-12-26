import 'dart:ui';

import 'package:material_ui/material_ui.dart' show HSLColor;

/// Draws flat-coloured shapes as if they were soft, lit 3D forms: light from
/// the upper left, a deeper and slightly warmer tone underneath.
class SoftCanvas {
  SoftCanvas(this.raw);

  final Canvas raw;

  /// Off while drawing markings, which get the shading of the shape under them.
  bool lit = true;

  void save() => raw.save();
  void restore() => raw.restore();
  void translate(double x, double y) => raw.translate(x, y);
  void rotate(double a) => raw.rotate(a);
  void scale(double x, [double? y]) => raw.scale(x, y);
  void clipPath(Path p) => raw.clipPath(p);
  void clipRRect(RRect r) => raw.clipRRect(r);

  static Color lighter(Color c) {
    final h = HSLColor.fromColor(c);
    return h.withLightness(h.lightness + (1 - h.lightness) * .32).toColor();
  }

  static Color deeper(Color c) {
    final h = HSLColor.fromColor(c);
    // Whites shade towards cool grey instead of picking up a yellow cast.
    if (h.lightness > .88) return Color.lerp(c, const Color(0xFF8E97CC), .38)!;
    final deep = h.withLightness(h.lightness * .78).withSaturation((h.saturation * 1.2).clamp(0, 1)).toColor();
    return Color.lerp(deep, const Color(0xFFA5386F), .12)!;
  }

  Paint _light(Paint p, Rect bounds) {
    if (!lit || p.color.a < 1 || bounds.shortestSide < 6) return p;
    final c = p.color;
    return Paint()
      ..style = p.style
      ..strokeWidth = p.strokeWidth
      ..strokeCap = p.strokeCap
      ..strokeJoin = p.strokeJoin
      ..shader = Gradient.radial(
        bounds.topLeft + Offset(bounds.width * .34, bounds.height * .2),
        bounds.longestSide * .92,
        [lighter(c), c, deeper(c)],
        const [0, .42, 1],
      );
  }

  void drawPath(Path path, Paint p) => raw.drawPath(path, _light(p, path.getBounds().inflate(p.strokeWidth / 2)));
  void drawOval(Rect r, Paint p) => raw.drawOval(r, _light(p, r));
  void drawRRect(RRect r, Paint p) => raw.drawRRect(r, _light(p, r.outerRect));
  void drawRect(Rect r, Paint p) => raw.drawRect(r, _light(p, r));
  void drawCircle(Offset o, double r, Paint p) => raw.drawCircle(o, r, _light(p, Rect.fromCircle(center: o, radius: r)));
  void drawArc(Rect r, double a, double b, bool center, Paint p) => raw.drawArc(r, a, b, center, p);

  void drawLine(Offset a, Offset b, Paint p) =>
      raw.drawLine(a, b, p.strokeWidth < 5 ? p : _light(p, Rect.fromPoints(a, b).inflate(p.strokeWidth / 2)));

  /// Shades [path], markings included, over [bounds] and adds a soft highlight.
  void glaze(Path path, Rect bounds) {
    raw.save();
    raw.clipPath(path);
    raw.drawRect(
      bounds.inflate(40),
      Paint()
        ..shader = Gradient.radial(
          bounds.topLeft + Offset(bounds.width * .4, bounds.height * .22),
          bounds.longestSide * .78,
          const [Color(0x00501A4A), Color(0x04501A4A), Color(0x47501A4A)],
          const [0, .45, 1],
        ),
    );
    final glow = Rect.fromCenter(
        center: bounds.topLeft + Offset(bounds.width * .36, bounds.height * .2), width: bounds.width * .6, height: bounds.height * .42);
    raw.save();
    raw.translate(glow.center.dx, glow.center.dy);
    raw.scale(1, glow.height / glow.width);
    raw.drawCircle(
      Offset.zero,
      glow.width / 2,
      Paint()..shader = Gradient.radial(Offset.zero, glow.width / 2, const [Color(0x73FFFFFF), Color(0x00FFFFFF)]),
    );
    raw.restore();
    raw.restore();
  }

  /// A blurred shadow cast on whatever is inside [on].
  void shadow(Path on, Offset center, double radius) {
    raw.save();
    raw.clipPath(on);
    raw.drawCircle(center, radius,
        Paint()..shader = Gradient.radial(center, radius, const [Color(0x4D401040), Color(0x40401040), Color(0x00401040)], const [0, .7, 1]));
    raw.restore();
  }
}
