import 'dart:convert';

import 'package:flutter/services.dart';

import 'species.dart';

/// One animal, or a fusion of two.
class Creature {
  const Creature.pure(this.shape) : coat = null;
  const Creature._(this.shape, this.coat);

  /// Gives the body shape.
  final Species shape;

  /// Lends its coat, horns, wings and so on; null for a pure animal.
  final Species? coat;

  bool get isPure => coat == null;

  String get id => isPure ? shape.id : '${shape.id}_${coat!.id}';

  String get asset => 'assets/animals/$id.webp';

  String get name => isPure ? shape.name : '${shape.front}${coat!.end}';

  int get power => _stat((s) => s.power);
  int get speed => _stat((s) => s.speed);
  int get brain => _stat((s) => s.brain);
  int get tough => _stat((s) => s.tough);

  /// Hybrids lean towards the stronger parent.
  int _stat(int Function(Species) of) {
    if (isPure) return of(shape);
    final x = of(shape), y = of(coat!);
    return ((x > y ? 2 * x + y : x + 2 * y) / 3).round();
  }

  @override
  bool operator ==(Object other) => other is Creature && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The hybrid for every pair of species, and which parent gives its shape.
class FusionBook {
  /// Each line of [pairs] is `<shape id>_<coat id>`.
  FusionBook(String pairs) {
    for (final line in pairs.split('\n')) {
      final ids = line.trim().split('_');
      if (ids.length != 2) continue;
      final hybrid = Creature._(speciesById[ids[0]]!, speciesById[ids[1]]!);
      _byParents[{hybrid.shape, hybrid.coat!}.key] = hybrid;
    }
  }

  /// Decodes the list here because loadString hands large files to an isolate.
  static Future<FusionBook> load() async {
    final data = await rootBundle.load('assets/pairs.txt');
    return FusionBook(ascii.decode(Uint8List.sublistView(data)));
  }

  final _byParents = <String, Creature>{};

  Iterable<Creature> get all => _byParents.values;

  /// The same two animals give the same result in either order; null for an
  /// animal with itself.
  Creature? fuse(Species a, Species b) => _byParents[{a, b}.key];

  /// The animal with this [Creature.id], or null if it no longer exists.
  /// Accepts the parents in either order, since redrawing a hybrid can change
  /// which one gives the shape.
  Creature? decode(String id) {
    if (speciesById[id] case final species?) return Creature.pure(species);
    return _byParents[(id.split('_')..sort()).join('_')];
  }
}

extension on Set<Species> {
  String get key => (map((s) => s.id).toList()..sort()).join('_');
}
