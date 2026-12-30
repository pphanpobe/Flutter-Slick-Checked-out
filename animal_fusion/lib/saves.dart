import 'package:shared_preferences/shared_preferences.dart';

import 'creature.dart';
import 'game_state.dart';
import 'music.dart';

/// One saved game: named values in the preferences of the device, apart from
/// those of other games.
class SaveFile {
  const SaveFile(this._prefs, this.id);

  /// The game from before there could be several. Its values have plain names.
  static const _oldest = 0;
  static const _values = ['name', 'played', 'caught', 'hybrids', 'zoo'];

  final SharedPreferences _prefs;
  final int id;

  String _key(String value) => id == _oldest ? value : '$id/$value';

  String? getString(String value) => _prefs.getString(_key(value));
  void setString(String value, String to) => _prefs.setString(_key(value), to);
  List<String>? getStringList(String value) => _prefs.getStringList(_key(value));
  void setStringList(String value, List<String> to) => _prefs.setStringList(_key(value), to);

  String get name => getString('name') ?? 'สวนของฉัน';
  set name(String to) => setString('name', to);

  /// When it was last played, or null for the oldest game until it is opened
  /// again, because it did not keep the time.
  DateTime? get played {
    final at = _prefs.getInt(_key('played'));
    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  void stamp() => _prefs.setInt(_key('played'), DateTime.now().millisecondsSinceEpoch);

  void _erase() {
    for (final value in _values) {
      _prefs.remove(_key(value));
    }
  }
}

/// All the games on the device, and what they share.
class Saves {
  Saves._(this._prefs, this.book, this.music);

  static Future<Saves> load({Speaker? speaker}) async {
    final prefs = await SharedPreferences.getInstance();
    return Saves._(prefs, await FusionBook.load(), Music(prefs, speaker));
  }

  final SharedPreferences _prefs;
  final FusionBook book;
  final Music music;

  static final _zoo = RegExp(r'^(\d+)/zoo$');

  /// A game is there as long as its zoo is.
  Iterable<int> get _ids => [
        if (const ['zoo', 'caught', 'hybrids'].any(_prefs.containsKey)) SaveFile._oldest,
        for (final key in _prefs.getKeys())
          if (_zoo.firstMatch(key) case final match?) int.parse(match[1]!),
      ];

  /// The one played last comes first.
  List<SaveFile> get files {
    int time(SaveFile f) => f.played?.millisecondsSinceEpoch ?? 0;
    return [for (final id in _ids) SaveFile(_prefs, id)]..sort((a, b) {
        final later = time(b).compareTo(time(a));
        return later == 0 ? b.id.compareTo(a.id) : later;
      });
  }

  /// A name for the next game that no other one has.
  String get freshName {
    final taken = {for (final f in files) f.name};
    var n = taken.length + 1;
    while (taken.contains('สวนที่ $n')) {
      n++;
    }
    return 'สวนที่ $n';
  }

  GameState open(SaveFile file) => GameState(file, book, music);

  /// Every game as it was left, the one played last first.
  List<GameState> openAll() => [for (final f in files) open(f)];

  /// Begins a new game next to the others.
  GameState create(String name) {
    // The time keeps games apart that were begun on different devices.
    final id = _ids.fold(DateTime.now().millisecondsSinceEpoch, (a, b) => b < a ? a : b + 1);
    return open(SaveFile(_prefs, id)..name = name)..save();
  }

  void delete(SaveFile file) => file._erase();
}
