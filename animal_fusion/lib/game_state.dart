import 'package:flutter/foundation.dart';

import 'creature.dart';
import 'music.dart';
import 'saves.dart';
import 'species.dart';
import 'zoo/zoo.dart';

/// Everything the player has found in one game, saved after each change.
class GameState extends ChangeNotifier {
  GameState(this.file, this.book, this.music)
      : caught = {
          ...starters,
          ...?file.getStringList(_caughtKey)?.where(speciesById.containsKey),
        },
        hybrids = (file.getStringList(_hybridsKey) ?? []).map(book.decode).nonNulls.toList(),
        zoo = Zoo.load(file, book.decode, [for (final id in starters) Creature.pure(speciesById[id]!)]);

  static const starters = ['tiger', 'panda', 'corgi', 'eagle'];
  static const _caughtKey = 'caught';
  static const _hybridsKey = 'hybrids';

  final SaveFile file;
  final FusionBook book;
  final Music music;
  final Zoo zoo;
  final Set<String> caught;

  /// Oldest first.
  final List<Creature> hybrids;

  /// Writes down what has changed by itself, and that this game was played
  /// just now.
  void save() {
    zoo.save();
    file.stamp();
  }

  bool hasCaught(Species s) => caught.contains(s.id);

  int caughtIn(Region r) => allSpecies.where((s) => s.region == r && hasCaught(s)).length;

  /// Returns true if the species is new to the player.
  bool addCaught(Species s) {
    if (!caught.add(s.id)) return false;
    file.setStringList(_caughtKey, caught.toList());
    notifyListeners();
    return true;
  }

  /// Returns true if the hybrid is new to the player.
  bool addHybrid(Creature c) {
    if (c.isPure || hybrids.contains(c)) return false;
    hybrids.add(c);
    file.setStringList(_hybridsKey, [for (final h in hybrids) h.id]);
    notifyListeners();
    return true;
  }
}
