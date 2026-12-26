import 'dart:math';
import 'dart:typed_data';

const _degree = pi / 180;

/// Which country and which kind of ground every spot of the earth has.
class WorldMap {
  /// Both maps are runs of a value and its length, west to east and north to
  /// south. A length above 127 takes two bytes.
  factory WorldMap(Uint8List land, Uint8List terrain) =>
      WorldMap._(_unpack(land, width * height), _unpack(terrain, _coarseWidth * _coarseHeight));

  WorldMap._(this._land, this._terrain) {
    // The coarser terrain map puts parts of the coast in the sea. They get the
    // most common ground of their country.
    final counts = Uint32List(256 * 16);
    for (var y = 0; y < _coarseHeight; y += 2) {
      for (var x = 0; x < _coarseWidth; x += 2) {
        final country = _land[(y * width + x) * _ratio], ground = _terrain[y * _coarseWidth + x];
        if (country > 0 && ground > _shallow) counts[country * 16 + ground]++;
      }
    }
    for (var country = 0; country < 256; country++) {
      var best = _grass;
      for (var ground = _grass; ground < 16; ground++) {
        if (counts[country * 16 + ground] > counts[country * 16 + best]) best = ground;
      }
      _usual[country] = best;
    }
  }

  static const width = 4096;
  static const height = 2048;
  static const _ratio = 4;
  static const _coarseWidth = width ~/ _ratio;
  static const _coarseHeight = height ~/ _ratio;
  static const _shallow = 2;
  static const _grass = 3;

  final Uint8List _land;
  final Uint8List _terrain;
  final _usual = Uint8List(256);

  /// Number of the country at a place, 0 for the sea.
  int countryAt(double lat, double lon) {
    final x = ((lon + 180) / 360 * width).floor() % width, y = ((90 - lat) / 180 * height).floor();
    return _land[y.clamp(0, height - 1) * width + x];
  }

  static Uint8List _unpack(Uint8List runs, int size) {
    final out = Uint8List(size);
    var at = 0;
    for (var i = 0; i < runs.length;) {
      final value = runs[i++];
      var length = runs[i++];
      if (length > 127) length = (length & 127) << 8 | runs[i++];
      out.fillRange(at, at += length, value);
    }
    return out;
  }
}

/// Where the globe is looked at from: the place in the middle, and how much
/// larger than the whole globe it is seen.
class Camera {
  const Camera(this.lat, this.lon, this.zoom);

  static const minZoom = 1.0;
  static const maxZoom = 18.0;

  /// Radius of the globe at zoom 1, in globe pixels.
  static const _radius = 90.0;

  final double lat;
  final double lon;
  final double zoom;

  double get radius => _radius * zoom;

  Camera copyWith({double? lat, double? lon, double? zoom}) => Camera(
      (lat ?? this.lat).clamp(-85.0, 85.0), lon ?? this.lon, (zoom ?? this.zoom).clamp(minZoom, maxZoom));

  /// Degrees around the globe from this view's middle to [lon], the short way.
  double turnTo(double lon) => ((lon - this.lon) % 360 + 540) % 360 - 180;

  /// Rough distance in degrees from the middle of the view.
  double distanceTo(double lat, double lon) {
    final x = turnTo(lon) * cos(lat * _degree), y = lat - this.lat;
    return sqrt(x * x + y * y);
  }

  /// Position of a place from the middle of the view in globe pixels, down and
  /// right positive. It is on the far side when [Spot.facing] is negative.
  Spot spot(double lat, double lon) {
    final f = lat * _degree, l = (lon - this.lon) * _degree, a = this.lat * _degree;
    return Spot(radius * cos(f) * sin(l), -radius * (cos(a) * sin(f) - sin(a) * cos(f) * cos(l)),
        sin(a) * sin(f) + cos(a) * cos(f) * cos(l));
  }

  /// The place seen at ([x], [y]) from the middle, or null beside the globe.
  (double lat, double lon)? placeAt(double x, double y) {
    final u = x / radius, v = -y / radius, r = u * u + v * v;
    if (r > 1) return null;
    final z = sqrt(1 - r), a = lat * _degree;
    return (
      asin(v * cos(a) + z * sin(a)) / _degree,
      lon + atan2(u, z * cos(a) - v * sin(a)) / _degree,
    );
  }

  /// This view after dragging the globe by ([dx], [dy]) globe pixels.
  Camera dragged(double dx, double dy) => copyWith(
      lat: lat + dy / radius / _degree, lon: lon - dx / radius / _degree / max(.3, cos(lat * _degree)));

  /// A view on the way to [to]; [t] runs from 0 to 1.
  Camera towards(Camera to, double t) =>
      Camera(lat + (to.lat - lat) * t, lon + turnTo(to.lon) * t, zoom * pow(to.zoom / zoom, t));
}

class Spot {
  const Spot(this.x, this.y, this.facing);
  final double x;
  final double y;
  final double facing;
}

/// Turns 0xRRGGBB into a pixel of an RGBA picture, [k] times as bright.
int _tone(int rgb, [double k = 1]) {
  int part(int shift) => min(255, ((rgb >> shift & 255) * k).toInt());
  return 0xFF000000 | part(0) << 16 | part(8) << 8 | part(16);
}

/// Base, light and dark colour of each ground: deep, middle and shallow sea,
/// grass, forest, rainforest, savanna, desert, tundra, ice, mountain.
const _grounds = [
  [0x3F86D8, 0x4A92E2, 0x377BCB],
  [0x55A3E8, 0x62AFEF, 0x4A96DC],
  [0x7FC6F2, 0x93D3F7, 0x6FB8E8],
  [0x8FCE6A, 0xA3DC7E, 0x75B855],
  [0x63AD5E, 0x78BF6C, 0x4A9150],
  [0x3F9A5A, 0x54AE66, 0x2C7D4A],
  [0xDCCB72, 0xE8DA8C, 0xC2AD57],
  [0xF0D58C, 0xF8E4A8, 0xD8B96C],
  [0xB9C6A8, 0xCCD8BC, 0xA0AE92],
  [0xEEF5FA, 0xFFFFFF, 0xD3E2EE],
  [0xB39A80, 0xD8C8B4, 0x8E765F],
];

/// Brightness from the night side to the day side.
const _shades = [.5, .72, .88, 1.0];

/// Colour of a ground (times 12), its base, light or dark (times 4) and shade.
final _palette = Uint32List.fromList([
  for (final tones in _grounds)
    for (final tone in tones)
      for (final shade in _shades) _tone(tone, shade),
]);

/// Border colour of a ground (times 4) and shade.
final _borders = Uint32List.fromList([
  for (final (i, tones) in _grounds.indexed)
    for (final shade in _shades) _tone(tones[2], i <= WorldMap._shallow ? shade : shade * .62),
]);

double _noise(int x, int y) {
  final n = sin(x * 127.1 + y * 311.7) * 43758.5453;
  return n - n.floorToDouble();
}

/// 0, 1 or 2 for each of 64 by 64 patches: which of the three tones they show.
final _speckle = Uint8List.fromList([
  for (var y = 0; y < 64; y++)
    for (var x = 0; x < 64; x++)
      switch (_noise(x, y)) { > .8 => 1, < .14 => 2, _ => 0 },
]);

/// Angle of the point ([y], [x]) like [atan2], quick enough for every pixel.
/// Off by less than a tenth of a globe pixel at the largest zoom.
@pragma('vm:prefer-inline')
double _angle(double y, double x) {
  final ax = x.abs(), ay = y.abs(), steep = ay > ax;
  final t = steep ? ax / ay : (ax == 0 ? 0.0 : ay / ax), s = t * t;
  // Abramowitz and Stegun 4.4.49
  var r = ((((((((.0028662257 * s - .0161657367) * s + .0429096138) * s - .0752896400) * s + .1065626393) * s -
                                  .1420889944) *
                              s +
                          .1999355085) *
                      s -
                  .3333314528) *
              s +
          1) *
      t;
  if (steep) r = pi / 2 - r;
  if (x < 0) r = pi - r;
  return y < 0 ? -r : r;
}

/// Paints the globe in space as RGBA pixels.
class GlobePainter {
  GlobePainter(this.map, this.width, this.height)
      : pixels = Uint32List(width * height),
        _sky = Uint32List(width * height),
        _above = Uint8List(width) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final star = _noise(x, y);
        final cloudy = _noise(x >> 4, y >> 4) + _noise(x >> 1, y >> 1) * .5 > 1.25;
        _sky[y * width + x] = _tone(star > .9965
            ? 0xFFF3C9
            : star > .992
                ? 0x8F88D8
                : cloudy
                    ? 0x2B2559
                    : 0x241F4D);
      }
    }
  }

  final WorldMap map;
  final int width;
  final int height;

  /// The latest picture.
  final Uint32List pixels;
  final Uint32List _sky;
  final Uint8List _above;

  static final _halo = _tone(0x88C8F0);
  static final _haze = _tone(0x5078B0);

  /// Paints what [camera] sees, with country number [focus] lit up.
  void paint(Camera camera, {int focus = 0}) {
    final radius = camera.radius, tilt = camera.lat * _degree, ct = cos(tilt), st = sin(tilt);
    final turn = (camera.lon % 360 + 540) / 360 * WorldMap.width;
    final land = map._land, terrain = map._terrain, usual = map._usual, sky = _sky, out = pixels, above = _above;
    final palette = _palette, borders = _borders, speckle = _speckle;
    const aroundWidth = WorldMap.width / (2 * pi), downHeight = WorldMap.height / pi;
    // Patches of the ground keep about the same size on screen at every zoom.
    final patch = (log(WorldMap.width / (2 * pi * radius) * 2.4) / ln2).round().clamp(0, 5);
    final halo = pow(1 + 2 / radius, 2), haze = pow(1 + 4 / radius, 2), edgeInSight = radius < 260;
    above.fillRange(0, width, 0);
    var i = 0;
    for (var y = 0; y < height; y++) {
      final v = (height / 2 - y - .5) / radius, vv = v * v, vct = v * ct, vst = v * st;
      var left = 0;
      for (var x = 0; x < width; x++, i++) {
        final u = (x + .5 - width / 2) / radius, r = u * u + vv;
        if (r >= 1) {
          out[i] = !edgeInSight || r >= haze
              ? sky[i]
              : r < halo
                  ? _halo
                  : (x + y).isOdd
                      ? _haze
                      : sky[i];
          left = above[x] = 0;
          continue;
        }
        final z = sqrt(1 - r), up = vct + z * st, ahead = z * ct - vst;
        final mapX = (turn + _angle(u, ahead) * aroundWidth).toInt() & (WorldMap.width - 1);
        final mapY = min(WorldMap.height - 1,
            max(0, (WorldMap.height / 2 - _angle(up, sqrt(u * u + ahead * ahead)) * downHeight).toInt()));
        final country = land[mapY * WorldMap.width + mapX];
        var ground = terrain[(mapY ~/ WorldMap._ratio) * WorldMap._coarseWidth + mapX ~/ WorldMap._ratio];
        if (country > 0) {
          if (ground <= WorldMap._shallow) ground = usual[country];
        } else if (ground > WorldMap._shallow) {
          ground = WorldMap._shallow;
        }
        // The sun is up on the left; the checkered step hides the seams.
        final light = z * .72 - u * .5 + v * .5 + ((x + y).isOdd ? .03 : -.03);
        final shade = light < .02 ? 0 : (light < .26 ? 1 : (light < .46 ? 2 : 3));
        final border = country != left && x > 0 || country != above[x] && y > 0;
        left = above[x] = country;
        if (border) {
          out[i] = borders[(country > 0 ? ground : WorldMap._shallow) * 4 + shade];
        } else {
          final tone = speckle[(mapX >> patch & 63) + ((mapY >> patch & 63) << 6)];
          out[i] = focus > 0 && country == focus
              ? palette[ground * 12 + (tone == 2 ? 0 : 4) + 3]
              : palette[ground * 12 + tone * 4 + shade];
        }
      }
    }
  }
}
