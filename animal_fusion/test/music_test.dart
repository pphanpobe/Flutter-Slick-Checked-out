import 'dart:io';

import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/music.dart';
import 'package:animal_fusion/screens/catch_screen.dart';
import 'package:animal_fusion/species.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Ear implements Speaker {
  Song? heard;
  double volume = 1;
  final started = <Song>[];

  @override
  Future<void> play(Song song) async {
    // One song has to stop before the next one starts.
    expectSync(heard, isNull);
    heard = song;
    started.add(song);
  }

  @override
  Future<void> pause() async {
    expectSync(volume, 0, reason: 'a song fades out before it stops');
    heard = null;
  }

  @override
  Future<void> setVolume(double v) async => volume = v;
}

class _Broken extends _Ear {
  @override
  Future<void> play(Song song) => throw Exception('no sound card');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> fade(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  test('every song is in the game', () {
    for (final s in Song.values) {
      expect(File(s.asset).lengthSync(), greaterThan(100000), reason: s.name);
    }
  });

  testWidgets('the song follows the tab, the hour and the hunt', (tester) async {
    final ear = _Ear(), state = await GameState.load(speaker: ear);
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await fade(tester);
    expect((ear.heard, ear.volume), (Song.day, .7));

    await tester.tap(find.text('รวมร่าง'));
    await fade(tester);
    expect(ear.heard, Song.lab);
    await tester.tap(find.text('ออกจับ'));
    await fade(tester);
    expect(ear.heard, Song.globe);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => CatchScreen(animal: speciesById['penguin']!, state: state)));
    await fade(tester);
    await fade(tester);
    expect(ear.heard, Song.hunt);
    nav.pop();
    await fade(tester);
    await fade(tester);
    expect(ear.heard, Song.globe);

    state.zoo.clock = 190;
    await tester.tap(find.text('สวน'));
    await fade(tester);
    expect(ear.heard, Song.night);
    expect(ear.started, [Song.day, Song.lab, Song.globe, Song.hunt, Song.globe, Song.night]);
  });

  testWidgets('music stops when the game is hidden or it is turned off', (tester) async {
    final ear = _Ear(), state = await GameState.load(speaker: ear);
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await fade(tester);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await fade(tester);
    expect(ear.heard, isNull);
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await fade(tester);
    expect(ear.heard, Song.day);

    await tester.tap(find.bySemanticsLabel('ปิดเพลง'));
    await fade(tester);
    expect(ear.heard, isNull);
    await tester.tap(find.text('ออกจับ'));
    await fade(tester);
    expect(ear.heard, isNull);
    // The choice is kept for next time.
    expect((await GameState.load()).music.on, isFalse);

    await tester.tap(find.text('สวน'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('เปิดเพลง'));
    await fade(tester);
    expect(ear.heard, Song.day);
  });

  testWidgets('the game goes on when the phone cannot play', (tester) async {
    final state = await GameState.load(speaker: _Broken());
    await tester.pumpWidget(AnimalFusionApp(state: state));
    await fade(tester);
    await tester.tap(find.text('รวมร่าง'));
    await fade(tester);
    expect(tester.takeException(), isNull);
  });
}
