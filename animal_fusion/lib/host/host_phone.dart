import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';

import '../creature.dart';
import '../music.dart';

/// Gets ready for the first use of the saved games. Returns what the player
/// has to know about them, if anything.
Future<String?> prepareSaves() async => null;

/// The painted picture of an animal.
ImageProvider paintingOf(Creature c) => AssetImage(c.asset);

/// The bytes of a map of the world.
Future<Uint8List> readMap(String name) async => Uint8List.sublistView(await rootBundle.load('assets/world/$name.rle'));

/// What the songs come out of.
Speaker newSpeaker() => PhoneSpeaker();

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
