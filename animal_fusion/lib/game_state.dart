import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'creature.dart';
import 'species.dart';
import 'zoo/zoo.dart';

/// Everything the player has found, saved on the device after each change.
class GameState extends ChangeNotifier {
  GameState._(this._prefs, this.book, this.caught, this.hybrids)
      : zoo = Zoo.load(_prefs, book.decode, [for (final id in starters) Creature.pure(speciesById[id]!)]);

  static const starters = ['tiger', 'panda', 'corgi', 'eagle'];
  static const _caughtKey = 'caught';
  static const _hybridsKey = 'hybrids';

  static Future<GameState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final book = await FusionBook.load();
    final caught = {
      ...starters,
      ...?prefs.getStringList(_caughtKey)?.where(speciesById.containsKey),
    };
    final hybrids = (prefs.getStringList(_hybridsKey) ?? []).map(book.decode).nonNulls.toList();
    return GameState._(prefs, book, caught, hybrids);
  }

  final SharedPreferences _prefs;
  final FusionBook book;
  final Zoo zoo;
  final Set<String> caught;

  /// Oldest first.
  final List<Creature> hybrids;

  bool hasCaught(Species s) => caught.contains(s.id);

  int caughtIn(Region r) => allSpecies.where((s) => s.region == r && hasCaught(s)).length;

  /// Returns true if the species is new to the player.
  bool addCaught(Species s) {
    if (!caught.add(s.id)) return false;
    _prefs.setStringList(_caughtKey, caught.toList());
    notifyListeners();
    return true;
  }

  /// Returns true if the hybrid is new to the player.
  bool addHybrid(Creature c) {
    if (c.isPure || hybrids.contains(c)) return false;
    hybrids.add(c);
    _prefs.setStringList(_hybridsKey, [for (final h in hybrids) h.id]);
    notifyListeners();
    return true;
  }

  /// Picks who shows up in [region], favouring animals not caught yet and
  /// never repeating [previous].
  Species encounter(Region region, Random random, {Species? previous}) {
    final pool = [
      for (final s in allSpecies)
        if (s.region == region && s != previous)
          for (var i = 0; i < (hasCaught(s) ? 1 : 4) * (4 - s.rarity); i++) s,
    ];
    return pool[random.nextInt(pool.length)];
  }
}
