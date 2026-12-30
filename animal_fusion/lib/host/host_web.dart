import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:web/web.dart' as web;

import '../creature.dart';
import '../music.dart';

/// Makes `web/saves.js` the place where preferences are kept. Returns what the
/// player has to know about it, if anything.
Future<String?> prepareSaves() async {
  // The page's address belongs to whoever shows the page.
  ui_web.urlStrategy = null;
  final found = jsonDecode((await _saves.load().toDart).toDart) as Map<String, Object?>;
  SharedPreferencesStorePlatform.instance = _Store({
    for (final MapEntry(:key, :value) in (found['values']! as Map<String, Object?>).entries)
      key: value is List ? value.cast<String>() : value!,
  });
  return found['kept'] == true ? null : 'เบราว์เซอร์นี้เก็บเซฟไม่ได้ ปิดหน้านี้แล้วเกมจะหาย';
}

@JS('gameSaves')
external _Saves get _saves;

extension type _Saves(JSObject _) implements JSObject {
  external JSPromise<JSString> load();
  external void set(String key, String? json);
}

class _Store extends SharedPreferencesStorePlatform {
  _Store(this._values);

  static const _prefix = 'flutter.';

  /// Without the prefix that the plugin puts before every key.
  final Map<String, Object> _values;

  static String _plain(String key) => key.startsWith(_prefix) ? key.substring(_prefix.length) : key;

  @override
  Future<Map<String, Object>> getAll() => getAllWithParameters(GetAllParameters(filter: PreferencesFilter(prefix: _prefix)));

  @override
  Future<Map<String, Object>> getAllWithParameters(GetAllParameters parameters) async =>
      {for (final MapEntry(:key, :value) in _values.entries) '$_prefix$key': value};

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    _values[_plain(key)] = value;
    _saves.set(_plain(key), jsonEncode(value));
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    if (_values.remove(_plain(key)) != null) _saves.set(_plain(key), null);
    return true;
  }

  @override
  Future<bool> clear() async {
    for (final key in _values.keys.toList()) {
      await remove(key);
    }
    return true;
  }
}

ImageProvider paintingOf(Creature c) => _Painting(c.id);

/// The painted picture of an animal. `tool/web.py` puts several into one file,
/// because a page can have only so many files.
class _Painting extends ImageProvider<_Painting> {
  const _Painting(this.id);

  final String id;

  @override
  Future<_Painting> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Painting key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1, debugLabel: id);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      return await decode(await ui.ImmutableBuffer.fromUint8List(await _packs.read(id)));
    } on Object {
      // Try again the next time that the picture is wanted.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is _Painting && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

final _packs = _Packs();

class _Packs {
  static const _most = 24;

  late final Future<Map<String, (String, int, int)>> _index = _readIndex();

  /// The files read last.
  final _files = <String, Future<ByteData>>{};

  /// Each line of the index is `<animal> <file> <start> <length>`.
  static Future<Map<String, (String, int, int)>> _readIndex() async {
    final data = await rootBundle.load('assets/packs/index.txt');
    return {
      for (final line in const LineSplitter().convert(ascii.decode(Uint8List.sublistView(data))))
        if (line.split(' ') case [final id, final file, final start, final length])
          id: (file, int.parse(start), int.parse(length)),
    };
  }

  /// The file is an animated WebP, and what is read there makes a WebP of its
  /// own once it has a head like this one.
  static Uint8List _still(Uint8List frame) {
    const side = 320;
    List<int> little(int n, int bytes) => [for (var i = 0; i < bytes; i++) n >> 8 * i & 255];
    return (BytesBuilder(copy: false)
          ..add(ascii.encode('RIFF'))
          ..add(little(22 + frame.length, 4))
          ..add(ascii.encode('WEBPVP8X'))
          ..add([...little(10, 4), ...little(0x10, 4), ...little(side - 1, 3), ...little(side - 1, 3)])
          ..add(frame))
        .takeBytes();
  }

  Future<Uint8List> read(String id) async {
    final (file, start, length) = (await _index)[id]!;
    final pack = _files[file] = _files.remove(file) ?? rootBundle.load('assets/packs/$file.webp');
    if (_files.length > _most) _files.remove(_files.keys.first);
    try {
      return _still(Uint8List.sublistView(await pack, start, start + length));
    } on Object {
      if (_files[file] == pack) _files.remove(file);
      rethrow;
    }
  }
}

Future<Uint8List> readMap(String name) async =>
    base64Decode(ascii.decode(Uint8List.sublistView(await rootBundle.load('assets/world/$name.txt'))));

Speaker newSpeaker() => _BrowserSpeaker();

/// Plays without a gap between the rounds, which an audio element cannot.
class _BrowserSpeaker implements Speaker {
  _BrowserSpeaker() {
    // A page may make a sound only after the player has touched it.
    final wake = ((web.Event _) => _sound.resume()).toJS;
    for (final event in const ['pointerdown', 'pointerup', 'keydown']) {
      web.window.addEventListener(event, wake, true.toJS);
    }
  }

  late final _sound = web.AudioContext();
  late final _volume = _sound.createGain()..connect(_sound.destination);
  final _songs = <Song, Future<web.AudioBuffer>>{};
  Song? _loaded;
  web.AudioBufferSourceNode? _source;
  double _started = 0;
  double _at = 0;

  Future<web.AudioBuffer> _read(Song song) async {
    final data = await rootBundle.load('assets/music/${song.name}.mp3');
    // Decoding takes the bytes away, so it gets a copy.
    return _sound.decodeAudioData(Uint8List.fromList(Uint8List.sublistView(data)).buffer.toJS).toDart;
  }

  @override
  Future<void> play(Song song) async {
    final web.AudioBuffer buffer;
    try {
      buffer = await (_songs[song] ??= _read(song));
    } on Object catch (e) {
      _songs.remove(song);
      throw Exception('$e');
    }
    if (_loaded != song) _at = 0;
    _loaded = song;
    _started = _sound.currentTime - _at;
    _source = _sound.createBufferSource()
      ..buffer = buffer
      ..loop = true
      ..connect(_volume)
      ..start(0, _at);
  }

  @override
  Future<void> pause() async {
    final source = _source;
    if (source == null) return;
    _at = (_sound.currentTime - _started) % source.buffer!.duration;
    source
      ..stop()
      ..disconnect();
    _source = null;
  }

  @override
  Future<void> setVolume(double volume) async => _volume.gain.value = volume;
}
