import 'dart:io';
import 'dart:ui';

import 'package:animal_fusion/globe/globe.dart';
import 'package:animal_fusion/globe/places.dart';
import 'package:animal_fusion/globe/signs.dart';
import 'package:animal_fusion/species.dart';
import 'package:flutter_test/flutter_test.dart';

const _swimmers = {
  'goldfish', 'sealion', 'seaturtle', 'shark', 'orca', 'dolphin', 'crab', 'tortoise', 'komodo', 'penguin', 'narwhal', //
  'humpback', 'whaleshark', 'manta', 'sailfish', 'lionfish', 'clownfish', 'pufferfish', 'seahorse', 'octopus',
};

void main() {
  final map = WorldMap(
      File('assets/world/land.rle').readAsBytesSync(), File('assets/world/terrain.rle').readAsBytesSync());

  GlobeLayout layOut(Camera camera, Size size) => GlobeLayout(camera, size, size.width / 192,
      measure: (p, style) => switch (style) {
            SignStyle.full => Size(p.name.length * 7 + 30, 87),
            SignStyle.brief => const Size(48, 30),
            SignStyle.dot => const Size.square(18),
            SignStyle.title => Size(p.name.length * 9, 48),
          },
      nameWidth: (s) => s.name.length * 7 + 30,
      taken: [const Rect.fromLTRB(0, 0, 190, 62), Rect.fromLTRB(size.width - 66, size.height - 128, size.width, size.height)],
      hereBar: Rect.fromLTRB(0, 62, size.width, 118));

  test('every species lives in one country, on its own ground', () {
    expect(homes.keys.toSet(), speciesById.keys.toSet());
    for (final places in [worldPlaces, countryPlaces]) {
      expect(places.every((p) => p.species.isNotEmpty), isTrue);
      expect([for (final p in places) ...p.species].length, allSpecies.length);
    }
    homes.forEach((id, home) {
      final there = map.countryAt(home.lat, home.lon);
      expect(there, _swimmers.contains(id) ? anyOf(0, home.country.mapNumber) : home.country.mapNumber, reason: id);
    });
    expect(homes['elephant']!.country, Country.th);
    expect(homes['tiger']!.country, Country.mm);
  });

  test('the point seen on the globe is the place it shows', () {
    for (final camera in const [Camera(14, 96, 1), Camera(-70, -170, 3), Camera(60, 179, 9)]) {
      final s = camera.spot(camera.lat + 4, camera.lon + 5);
      expect(s.facing, greaterThan(0));
      final (lat, lon) = camera.placeAt(s.x, s.y)!;
      expect(lat, closeTo(camera.lat + 4, 1e-6));
      expect(camera.turnTo(lon), closeTo(5, 1e-6));
    }
    expect(const Camera(0, 0, 1).placeAt(80, 80), isNull);
    expect(const Camera(0, 170, 1).towards(const Camera(10, -170, 4), 1).turnTo(-170), closeTo(0, 1e-6));
  });

  for (final size in const [Size(320, 440), Size(393, 740)]) {
    test('signs lead to every animal on a screen of $size', () {
      for (final part in worldPlaces) {
        final far = layOut(Camera(part.lat, part.lon, 1), size);
        expect(far.here, isNull);
        expect(far.signs.map((s) => s.place), contains(part), reason: part.name);

        final close = layOut(part.view, size);
        expect(close.here, isNotNull, reason: part.name);
        for (final country in countryPlaces.where((c) => c.parent == part)) {
          final view = layOut(country.view, size);
          expect(view.here, country, reason: country.name);
          for (final s in country.species) {
            final at = view.animals.where((a) => a.species == s).firstOrNull;
            expect(at, isNotNull, reason: '${s.id} in ${country.name}');
            expect((Offset.zero & size).inflate(12).contains(at!.foot), isTrue, reason: '${s.id} at ${at.foot}');
          }
        }
      }
    });

    test('signs never cover each other on a screen of $size', () {
      for (var lon = -180.0; lon < 180; lon += 15) {
        for (final (lat, zoom) in const [(14.0, 1.0), (45.0, 2.0), (-20.0, 3.5), (10.0, 6.0)]) {
          final signs = layOut(Camera(lat, lon, zoom), size).signs;
          for (final a in signs) {
            expect(a.rect.left >= 0 && a.rect.right <= size.width && a.rect.top >= 0 && a.rect.bottom <= size.height, isTrue);
            expect(signs.where((b) => b != a && b.rect.overlaps(a.rect)), isEmpty);
          }
        }
      }
    });
  }

  test('the globe is round, in space, and lights up the country in focus', () {
    final painter = GlobePainter(map, 192, 200)..paint(const Camera(15, 101, 1));
    int at(int x, int y) => painter.pixels[y * 192 + x];
    final corner = at(0, 0), thailand = at(96, 100);
    painter.paint(const Camera(15, 101, 1), focus: Country.th.mapNumber);
    expect(at(0, 0), corner);
    expect(at(96, 100), isNot(thailand));
    expect(painter.pixels.every((p) => p >>> 24 == 255), isTrue);
  });
}
