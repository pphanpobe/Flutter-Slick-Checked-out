import 'dart:math';
import 'dart:ui';

import 'pixels.dart';

/// Colour, sun and lamps over the zoo at one moment of the day.
class Daylight {
  Daylight.at(double hour)
      : tint = _blend(hour, _tints),
        glare = _blend(hour, _glares),
        shade = _level(hour, _shades),
        lamps = _level(hour, _lamps),
        step = (hour * 6).floor();

  /// Everything is multiplied with this.
  final Color tint;

  /// Added on top while the sun burns.
  final Color glare;

  /// How dark shadows are, from 0 to 1.
  final double shade;

  /// How brightly the lamps burn, from 0 to 1.
  final double lamps;

  /// Counts every ten minutes, when shadows move on.
  final int step;

  /// How far a shadow reaches to the right for each pixel of height: the sun
  /// crosses the sky from left to right between six and six.
  double get _reach {
    final height = pi * (step / 6 - 6) / 12;
    return height <= .1 || height >= pi - .1 ? 0 : (cos(height) / sin(height)).clamp(-1.5, 1.5);
  }

  static const _tints = [
    (7.0, Color(0xFFF2C4C0)),
    (8.0, Color(0xFFFFDDB8)),
    (9.5, Color(0xFFFFF3DC)),
    (11.0, Color(0xFFFFFFFF)),
    (14.5, Color(0xFFFFFFFF)),
    (16.0, Color(0xFFFFE9C4)),
    (17.3, Color(0xFFFFBE86)),
    (18.3, Color(0xFFD48A94)),
    (19.2, Color(0xFF7F74B4)),
    (20.0, Color(0xFF5A629E)),
  ];
  static const _glares = [
    (9.0, Color(0xFF000000)),
    (11.5, Color(0xFF17110A)),
    (14.0, Color(0xFF17110A)),
    (16.0, Color(0xFF000000)),
  ];
  static const _shades = [(7.0, .45), (9.0, .8), (11.0, 1.0), (14.5, 1.0), (16.5, .75), (18.0, .35), (18.6, .0)];
  static const _lamps = [(17.6, .0), (19.0, 1.0)];

  static T _find<T>(double hour, List<(double, T)> stops, T Function(T, T, double) between) {
    if (hour <= stops.first.$1) return stops.first.$2;
    for (var i = 1; i < stops.length; i++) {
      final (from, a) = stops[i - 1];
      final (to, b) = stops[i];
      if (hour < to) return between(a, b, (hour - from) / (to - from));
    }
    return stops.last.$2;
  }

  static Color _blend(double hour, List<(double, Color)> stops) => _find(hour, stops, (a, b, t) => Color.lerp(a, b, t)!);

  static double _level(double hour, List<(double, double)> stops) => _find(hour, stops, (a, b, t) => a + (b - a) * t);
}

/// The outline of something upright, which throws a shadow.
class Silhouette {
  /// Takes the solid pixels of [pix], which touches the ground at ([footX],
  /// [footY]).
  Silhouette.of(Pix pix, int footX, int footY) {
    for (var y = 0; y <= min(footY, pix.height - 1); y++) {
      int? from;
      for (var x = 0; x <= pix.width; x++) {
        final solid = x < pix.width && pix.isSolidAt(x, y);
        if (solid) {
          from ??= x;
        } else if (from != null) {
          _runs.add((footY - y, from - footX, x - footX));
          from = null;
        }
      }
    }
  }

  /// Height above the ground, start and end of each row of pixels.
  final _runs = <(int, int, int)>[];
  final _cast = <bool, (int, Path)>{};

  /// The shadow on the ground around the foot, for the thing itself or its
  /// mirror image.
  Path shadow(Daylight light, {bool mirrored = false}) {
    if (_cast[mirrored] case (final step, final path) when step == light.step) return path;
    final path = Path(), reach = light._reach;
    for (final (up, from, to) in _runs) {
      // Reach on to the next row's shadow, so that a thin pole stays whole.
      final a = up * reach, b = (up + 1) * reach, y = (up * .28).floorToDouble() + 1;
      path.addRect(Rect.fromLTRB((mirrored ? -to : from) + min(a, b).roundToDouble(), y,
          (mirrored ? -from : to) + max(a, b).roundToDouble(), y + 1));
    }
    _cast[mirrored] = (light.step, path);
    return path;
  }
}
