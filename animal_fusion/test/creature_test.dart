import 'package:animal_fusion/creature.dart';
import 'package:animal_fusion/species.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pure = [for (final s in allSpecies) Creature.pure(s)];

  test('every region has six uniquely identified species and a mascot', () {
    expect(speciesById.length, allSpecies.length);
    for (final r in Region.values) {
      expect(allSpecies.where((s) => s.region == r).length, 6);
      expect(speciesById[regionInfo[r]!.mascot], isNotNull);
    }
  });

  test('every pair makes its own animal with its own name', () {
    final codes = <String>{};
    final names = {for (final s in allSpecies) s.name};
    for (final a in pure) {
      for (final b in pure) {
        if (a == b) continue;
        final child = fuse(a, b);
        expect(child.isPure, isFalse);
        expect(child, fuse(a, b));
        expect(codes.add(child.code), isTrue);
        expect(names.add(child.name), isTrue, reason: '${a.name}+${b.name} = ${child.name}');
        expect(Creature.decode(child.code), child);
      }
    }
    expect(codes.length, 48 * 47);
  });

  test('hybrids can be fused again', () {
    final child = fuse(fuse(pure[0], pure[1]), fuse(pure[2], pure[3]));
    expect(child.head.id, 'lion');
    expect(child.ancestors.length, greaterThan(2));
  });

  test('unknown saved data is ignored', () {
    expect(Creature.decode('lion.dodo.lion.lion.lion.lion'), isNull);
    expect(Creature.decode('lion'), isNull);
  });
}
