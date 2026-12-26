import 'dart:io';

import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/facts.dart';
import 'package:animal_fusion/species.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final book = FusionBook(File('assets/pairs.txt').readAsStringSync());

  test('there are 120 species', () {
    expect(allSpecies.length, 120);
    expect(speciesById.length, 120);
  });

  test('every animal and hybrid has artwork, and no artwork is unused', () {
    final used = {for (final s in allSpecies) Creature.pure(s).asset, for (final c in book.all) c.asset};
    final files = {
      for (final f in Directory('assets/animals').listSync())
        if (f.path.endsWith('.webp')) f.path,
    };
    expect(used.difference(files), isEmpty);
    expect(files.difference(used), isEmpty);
  });

  test('every animal has a habitat backdrop', () {
    final files = {for (final f in Directory('assets/habitats').listSync()) f.path};
    expect(files, {for (final s in allSpecies) s.habitat});
  });

  test('there is something to learn about every animal', () {
    for (final s in allSpecies) {
      final f = factsById[s.id]!;
      for (final line in [f.nature, f.food, f.home, f.size, ?f.symbol]) {
        expect(line.trim(), allOf(isNotEmpty, line), reason: s.id);
      }
    }
  });

  test('hybrids do not depend on order and have their own names', () {
    final names = {for (final s in allSpecies) s.name};
    for (final c in book.all) {
      expect(book.fuse(c.shape, c.coat!), c);
      expect(book.fuse(c.coat!, c.shape), c);
      expect(book.decode(c.id), c);
      expect(names.add(c.name), isTrue, reason: '${c.id} = ${c.name}');
    }
  });

  test('any two different animals can fuse', () {
    for (final a in allSpecies) {
      for (final b in allSpecies) {
        expect(book.fuse(a, b), a == b ? isNull : isNotNull, reason: '${a.id}+${b.id}');
      }
    }
    expect(book.all.length, 7140);
  });

  test('saved hybrids survive a redraw that swaps their parents', () {
    for (final c in book.all) {
      expect(book.decode(c.id), c);
      expect(book.decode('${c.coat!.id}_${c.shape.id}'), c);
    }
  });

  test('pure animals are saved too, and unknown data is ignored', () {
    expect(book.decode('lion'), Creature.pure(speciesById['lion']!));
    expect(book.decode('lion_dodo'), isNull);
    expect(book.decode('dodo'), isNull);
  });
}
