import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The background songs. `tool/music.py` composes them.
enum Song {
  day,
  night,
  globe,
  lab,
  hunt;

  String get asset => 'assets/music/$name.ogg';
}

/// Plays one song at a time, over and over.
abstract interface class Speaker {
  /// Goes on where [song] stopped if it was the last one, or else starts it.
  Future<void> play(Song song);
  Future<void> pause();
  Future<void> setVolume(double volume);
}

class PhoneSpeaker implements Speaker {
  late final _player = AudioPlayer();
  Song? _loaded;

  @override
  Future<void> play(Song song) async {
    if (_loaded != song) {
      _loaded = null;
      await _player.setAsset(song.asset);
      await _player.setLoopMode(LoopMode.one);
      _loaded = song;
    }
    // Completes only when the song stops.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);
}

/// Chooses the song for what the player is doing and fades between them.
class Music extends ChangeNotifier {
  /// Silent without a [speaker].
  Music(this._prefs, Speaker? speaker)
      : _speaker = speaker,
        _on = _prefs.getBool(_key) ?? true;

  static const _key = 'music';
  static const _loud = .7;
  static const _steps = 8;
  static const _step = Duration(milliseconds: 45);

  final SharedPreferences _prefs;
  final Speaker? _speaker;
  bool _on;
  bool _awake = true;
  Song? _place;
  Song? _event;
  Song? _playing;
  bool _busy = false;

  bool get on => _on;

  void toggle() {
    _on = !_on;
    _prefs.setBool(_key, _on);
    notifyListeners();
    _follow();
  }

  /// Whether the game is on the screen.
  set awake(bool value) {
    _awake = value;
    _follow();
  }

  /// The song of the open tab.
  set place(Song song) {
    _place = song;
    _follow();
  }

  /// A song that covers the one of the [place] until it is null again.
  set event(Song? song) {
    _event = song;
    _follow();
  }

  Song? get _wanted => _on && _awake ? _event ?? _place : null;

  Future<void> _follow() async {
    final speaker = _speaker;
    if (speaker == null || _busy) return;
    _busy = true;
    try {
      while (_wanted != _playing) {
        if (_playing != null) {
          for (var i = _steps - 1; i >= 0; i--) {
            await speaker.setVolume(_loud * i / _steps);
            await Future<void>.delayed(_step);
          }
          await speaker.pause();
          _playing = null;
        }
        final next = _wanted;
        if (next == null) continue;
        await speaker.setVolume(_loud);
        await speaker.play(next);
        _playing = next;
      }
    } on Exception catch (e) {
      // The game goes on without music on a phone that cannot play it.
      debugPrint('No music: $e');
      _playing = null;
    } finally {
      _busy = false;
    }
  }
}
