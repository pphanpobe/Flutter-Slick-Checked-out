import 'dart:math';
import 'dart:ui';

import '../species.dart';
import 'globe.dart';
import 'places.dart';

/// Something that gets a sign on the globe: a part of the world or a country.
class Place {
  Place._(this.name, this.species, this.lat, this.lon, this.zoom, {this.parent, this.mapNumber = 0});

  final String name;
  final List<Species> species;

  /// The view that shows it best.
  final double lat;
  final double lon;
  final double zoom;

  /// The part of the world a country belongs to.
  final Place? parent;

  /// Number of a country in the [WorldMap].
  final int mapNumber;

  bool get isCountry => parent != null;

  /// Countries sit a little below the middle, clear of the bar that names them.
  Camera get view => isCountry ? Camera(lat, lon, zoom).copyWith(lat: lat + _drop / zoom) : Camera(lat, lon, zoom);
  static const _drop = 20;
}

List<Species> _livingIn(bool Function(Country) where) => [for (final s in allSpecies) if (where(homes[s.id]!.country)) s];

final _byWorld = {
  for (final w in World.values) w: Place._(w.label, _livingIn((c) => c.world == w), w.lat, w.lon, w.zoom),
};

/// The parts of the world.
final worldPlaces = _byWorld.values.toList();

final countryPlaces = [for (final c in Country.values) _countryPlace(c)];

Place _countryPlace(Country country) {
  final species = _livingIn((c) => c == country), spots = [for (final s in species) homes[s.id]!];
  final lat = spots.fold(0.0, (sum, h) => sum + h.lat) / spots.length;
  final lon = spots.fold(0.0, (sum, h) => sum + h.lon) / spots.length;
  double shrink(double lat) => cos(lat * pi / 180);
  // Zoom in until the animals stand clear of each other...
  var gap = 99.0, spread = 0.0;
  for (final a in spots) {
    spread = max(spread, sqrt(pow(a.lat - lat, 2) + pow((a.lon - lon) * shrink(a.lat), 2)));
    for (final b in spots) {
      if (a != b) gap = min(gap, sqrt(pow((a.lat - b.lat) * 1.25, 2) + pow((a.lon - b.lon) * shrink(a.lat), 2)));
    }
  }
  const pointsPerDegree = pi / 180 * 90, sprite = 40, halfScreen = 80;
  var zoom = min(17.0, max(country.world.zoom * 1.8, sprite / (gap * pointsPerDegree)));
  // ...but keep all of a very wide country on screen.
  if (spread > 12) zoom = max(country.world.zoom * 1.15, halfScreen / (spread * pointsPerDegree));
  return Place._(country.label, species, lat, lon, zoom, parent: _byWorld[country.world], mapNumber: country.mapNumber);
}

/// How much of a sign is shown, depending on the room there is.
enum SignStyle {
  /// Animals, name and count.
  full,

  /// Just the count.
  brief,
  dot,

  /// Name and count written on the map, once the animals themselves are there.
  title,
}

typedef Sign = ({Place place, SignStyle style, Rect rect});

/// An animal on the globe and the point where its feet touch the ground.
typedef Standing = ({Species species, Offset foot});

/// What stands on the globe, in screen points.
class GlobeLayout {
  GlobeLayout._(this.here, this.signs, this.animals);

  /// Fits signs and animals on a screen of [size], [scale] points to a globe
  /// pixel. Nothing covers [taken]; [hereBar] is taken as well while there is
  /// a place to name in it. [nameWidth] is the room for an animal's name.
  factory GlobeLayout(Camera camera, Size size, double scale,
      {required Size Function(Place, SignStyle) measure,
      required double Function(Species) nameWidth,
      List<Rect> taken = const [], Rect hereBar = Rect.zero}) {
    final zoom = camera.zoom;
    double distance(Place p) => camera.distanceTo(p.isCountry ? p.lat + Place._drop / zoom : p.lat, p.lon);
    Place nearest(List<Place> places) => places.reduce((a, b) => distance(b) < distance(a) ? b : a);
    bool near(Place c) => zoom >= c.zoom * .75;
    final part = nearest(worldPlaces), country = nearest(countryPlaces);
    final here = near(country) && distance(country) < 50 / zoom
        ? country
        : zoom >= part.zoom * .72
            ? part
            : null;

    final used = [...taken, if (here != null) hereBar];
    final top = here == null ? 0.0 : hereBar.bottom;
    Offset? find(double lat, double lon, Rect within) {
      final s = camera.spot(lat, lon), at = Offset(size.width / 2 + s.x * scale, size.height / 2 + s.y * scale);
      return s.facing > .12 && within.contains(at) ? at : null;
    }

    final animals = <Standing>[];
    for (final place in countryPlaces.where(near)) {
      for (final s in place.species) {
        final home = homes[s.id]!;
        final foot = find(home.lat, home.lon, Rect.fromLTRB(-30, top + 48, size.width + 30, size.height + 30));
        if (foot == null) continue;
        animals.add((species: s, foot: foot));
        used
          ..add(Rect.fromLTRB(foot.dx - 30, foot.dy - 56, foot.dx + 30, foot.dy))
          ..add(Rect.fromCenter(center: foot.translate(0, 14), width: nameWidth(s), height: 26));
      }
    }
    animals.sort((a, b) => a.foot.dy.compareTo(b.foot.dy));

    final signs = <Sign>[], room = Rect.fromLTRB(10, top, size.width - 10, size.height - 6);
    void place(Iterable<Place> places, List<SignStyle> styles) {
      final found = [for (final p in places) if (find(p.lat, p.lon, room) case final at?) (p, at)]
        ..sort((a, b) => b.$1.species.length - a.$1.species.length);
      if (found.isEmpty) return;
      // Whatever is in the middle gets its sign first, then the places with
      // the most animals.
      final middle = found.reduce((a, b) => distance(b.$1) < distance(a.$1) ? b : a);
      found
        ..remove(middle)
        ..insert(0, middle);
      for (final (p, at) in found) {
        final sign = _fit(p, at, styles, size, measure, used, stay: p == here);
        if (sign == null) continue;
        signs.add(sign);
        used.add(sign.rect.inflate(3));
      }
    }

    place(countryPlaces.where(near), const [SignStyle.title]);
    place(countryPlaces.where((c) => !near(c) && zoom >= c.parent!.zoom * .72),
        const [SignStyle.full, SignStyle.brief, SignStyle.dot]);
    place(worldPlaces.where((w) => zoom < w.zoom * .72), const [SignStyle.full, SignStyle.brief, SignStyle.dot]);
    return GlobeLayout._(here, signs, animals);
  }

  /// Finds room for a sign near [at]. With [stay] it may not move sideways: the
  /// bar on top names that place already, and over a neighbour it would mislead.
  static Sign? _fit(Place place, Offset at, List<SignStyle> styles, Size size, Size Function(Place, SignStyle) measure,
      List<Rect> used, {bool stay = false}) {
    for (final style in styles) {
      final sign = measure(place, style);
      for (final shift in switch (style) {
        SignStyle.dot => const [Offset.zero],
        SignStyle.title => _titleShifts,
        _ => _signShifts,
      }) {
        if (stay && shift.dx != 0) continue;
        final left = at.dx - sign.width / 2 + shift.dx;
        final rect =
            Offset(left.clamp(4, max(4, size.width - sign.width - 4)), at.dy - sign.height + 14 + shift.dy) & sign;
        if (rect.top < 4 || rect.bottom > size.height - 4 || used.any(rect.inflate(2).overlaps)) continue;
        return (place: place, style: style, rect: rect);
      }
    }
    return null;
  }

  static const _signShifts = [Offset.zero, Offset(0, -14), Offset(0, 16), Offset(-20, 4), Offset(20, 4)];
  static const _titleShifts = [
    Offset.zero, Offset(0, 60), Offset(0, -70), Offset(90, 0), Offset(-90, 0), Offset(70, 80), Offset(-70, 80), //
    Offset(0, 110), Offset(80, -80), Offset(-80, -80), Offset(0, 150),
  ];

  /// The place in the middle of the screen, or null when all of the earth is
  /// in view.
  final Place? here;
  final List<Sign> signs;

  /// Back to front.
  final List<Standing> animals;
}
