import 'dart:math';
import 'dart:typed_data';

/// Dark outline used all over the zoo.
const ink = 0xFF35264A;

/// Blends [a] towards [b]; [k] runs from 0 to 1.
int mix(int a, int b, double k) {
  int part(int shift) {
    final x = a >> shift & 255, y = b >> shift & 255;
    return (x + (y - x) * k).round() << shift;
  }

  return 0xFF000000 | part(16) | part(8) | part(0);
}

/// Repeatable noise from 0 to 1.
double noise(num x, num y, [num k = 0]) {
  final n = sin(x * 127.1 + y * 311.7 + k * 74.7) * 43758.5453;
  return n - n.floorToDouble();
}

/// Smooth [noise] with cells of [a] by [b] pixels.
double softNoise(num x, num y, num a, num b, num k) {
  final i = (x / a).floor(), j = (y / b).floor();
  double ease(double t) => t * t * (3 - 2 * t);
  final u = ease(x / a - i), v = ease(y / b - j);
  return (noise(i, j, k) * (1 - u) + noise(i + 1, j, k) * u) * (1 - v) +
      (noise(i, j + 1, k) * (1 - u) + noise(i + 1, j + 1, k) * u) * v;
}

/// A small picture painted pixel by pixel. Colours are 0xAARRGGBB.
class Pix {
  Pix(this.width, this.height) : _data = Uint8List(width * height * 4);

  /// Draws text art: one row per string, colours looked up in [palette].
  factory Pix.art(List<String> rows, Map<String, int> palette) {
    final p = Pix(rows.first.length, rows.length);
    for (final (y, row) in rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        final c = palette[row[x]];
        if (c != null) p.dot(c, x, y);
      }
    }
    return p;
  }

  final int width;
  final int height;
  final Uint8List _data;

  /// Premultiplied RGBA bytes.
  Uint8List get bytes => _data;

  bool isEmptyAt(int x, int y) => _data[(y * width + x) * 4 + 3] == 0;

  /// Whether the pixel is part of a thing rather than of its soft shadow.
  bool isSolidAt(int x, int y) => _data[(y * width + x) * 4 + 3] > 200;

  void dot(int c, int x, int y) {
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    final i = (y * width + x) * 4, a = c >>> 24;
    final under = 255 - a;
    _data[i] = ((c >> 16 & 255) * a + _data[i] * under) ~/ 255;
    _data[i + 1] = ((c >> 8 & 255) * a + _data[i + 1] * under) ~/ 255;
    _data[i + 2] = ((c & 255) * a + _data[i + 2] * under) ~/ 255;
    _data[i + 3] = a + _data[i + 3] * under ~/ 255;
  }

  void rect(int c, num x, num y, num w, num h) {
    final x0 = x.round(), y0 = y.round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        dot(c, x0 + i, y0 + j);
      }
    }
  }

  void draw(Pix from, int x, int y) {
    for (var j = 0; j < from.height; j++) {
      for (var i = 0; i < from.width; i++) {
        final s = (j * from.width + i) * 4, d = from._data;
        if (d[s + 3] == 255) dot(0xFF000000 | d[s] << 16 | d[s + 1] << 8 | d[s + 2], x + i, y + j);
      }
    }
  }

  void ellipse(int c, num x, num y, int rx, int ry) {
    for (var j = -ry; j <= ry; j++) {
      for (var i = -rx; i <= rx; i++) {
        if (i * i / (rx * rx) + j * j / (ry * ry) <= 1) dot(c, x.round() + i, y.round() + j);
      }
    }
  }

  void shadow(num x, num y, int rx, int ry) => ellipse(0x401E2828, x, y, rx, ry);

  /// Overlapping circles `(x, y, radius)` lit from the top left, in the three
  /// tones of [tones], with an outline.
  void balls(num cx, num cy, List<(int, int, int)> circles, List<int> tones, int outline) {
    final light = <(int, int), double>{};
    for (final (bx, by, r) in circles) {
      for (var j = -r; j <= r; j++) {
        for (var i = -r; i <= r; i++) {
          if (i * i + j * j > r * r + r * .6) continue;
          light[(bx + i, by + j)] = -(i * .5 + j) / r + (noise((bx + i) >> 1, (by + j) >> 1, 5) - .5) * .5;
        }
      }
    }
    final x0 = cx.round(), y0 = cy.round();
    for (final (x, y) in light.keys) {
      for (final (a, b) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        if (!light.containsKey((x + a, y + b))) dot(outline, x0 + x + a, y0 + y + b);
      }
    }
    light.forEach((at, d) => dot(tones[d > .45 ? 0 : (d > -.25 ? 1 : 2)], x0 + at.$1, y0 + at.$2));
  }
}
