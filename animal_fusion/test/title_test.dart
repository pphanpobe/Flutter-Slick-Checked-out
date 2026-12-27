import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/music.dart';
import 'package:animal_fusion/saves.dart';
import 'package:animal_fusion/screens/home_shell.dart';
import 'package:animal_fusion/screens/saves_screen.dart';
import 'package:animal_fusion/screens/title_screen.dart';
import 'package:animal_fusion/species.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _old = {
  'caught': ['lion', 'zebra'],
  'zoo': '{"coins":77,"day":3,"clock":20,"moods":[1,2,0],'
      '"pens":[{"at":"savanna/0","animal":"lion","since":2,"decor":["tree"]}]}',
  'music': false,
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // The animals never stand still, so there is no settling.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Saves> start(WidgetTester tester) async {
    final saves = await Saves.load();
    await tester.pumpWidget(AnimalFusionApp(key: UniqueKey(), music: saves.music, home: TitleScreen(saves: saves)));
    await settle(tester);
    return saves;
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump();
    await tester.tap(what);
    await settle(tester);
  }

  GameState open(WidgetTester tester) => tester.widget<HomeShell>(find.byType(HomeShell)).state;

  test('the game from before there were several is the first of them', () async {
    SharedPreferences.setMockInitialValues(_old);
    final saves = await Saves.load(), old = saves.openAll().single;
    expect((old.zoo.coins, old.zoo.day, old.zoo.filled.length), (77, 3, 1));
    expect(old.caught, containsAll(['lion', 'zebra']));
    expect((old.file.name, old.file.played, saves.music.on), ('สวนของฉัน', null, false));

    final fresh = saves.create('ใหม่')..addCaught(speciesById['cow']!);
    fresh.zoo.coins = 5;
    fresh.save();
    old.addCaught(speciesById['pig']!);

    final [first, second] = (await Saves.load()).openAll();
    expect((first.file.name, first.zoo.coins, first.caught.length), ('ใหม่', 5, GameState.starters.length + 1));
    expect((second.file.name, second.zoo.coins), ('สวนของฉัน', 77));
    expect(second.caught, containsAll(['lion', 'zebra', 'pig']));
    expect(second.caught, isNot(contains('cow')));

    // What was played last comes first again.
    await Future<void>.delayed(const Duration(milliseconds: 2));
    second.save();
    expect((await Saves.load()).openAll().first.file.name, 'สวนของฉัน');
  });

  test('deleting a game leaves nothing of it and nothing else goes', () async {
    SharedPreferences.setMockInitialValues(_old);
    final saves = await Saves.load(), a = saves.create('ก'), b = saves.create('ข');
    saves.delete(saves.openAll().firstWhere((g) => g.file.name == 'สวนของฉัน').file);
    saves.delete(b.file);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'saves', 'music', '${a.file.id}/name', '${a.file.id}/played', '${a.file.id}/zoo'});
    expect((await Saves.load()).openAll().single.file.name, 'ก');

    // Not even the last one comes back as an old game.
    saves.delete(a.file);
    expect((await Saves.load()).openAll(), isEmpty);
  });

  test('a new game gets a name that is still free', () async {
    final saves = await Saves.load();
    expect(saves.freshName, 'สวนที่ 1');
    saves.create('สวนที่ 2');
    expect(saves.freshName, 'สวนที่ 3');
    saves.create('บ้านสัตว์');
    expect(saves.freshName, 'สวนที่ 3');
  });

  test('the time of playing is put in words', () {
    final now = DateTime(2027, 1, 2, 9);
    expect(whenPlayed(DateTime(2027, 1, 2, 8, 5), now), 'วันนี้ 8:05 น.');
    expect(whenPlayed(DateTime(2027, 1, 1, 23, 59), now), 'เมื่อวาน 23:59 น.');
    expect(whenPlayed(DateTime(2026, 12, 27, 14, 30), now), '27 ธ.ค. 2569 14:30 น.');
    expect(whenPlayed(DateTime(2027, 1, 2, 8), DateTime(2027, 3, 1)), '2 ม.ค. 8:00 น.');
  });

  testWidgets('the first game starts from the title', (tester) async {
    await start(tester);
    expect(find.text('เล่นต่อ'), findsNothing);
    expect(find.textContaining('เกมที่เซฟไว้'), findsNothing);
    await tap(tester, find.text('เริ่มเกมใหม่'));
    await tester.enterText(find.byType(TextField), '  สวนมะลิ ');
    await tap(tester, find.text('เริ่มเล่น'));
    final state = open(tester);
    expect((state.file.name, state.zoo.day, state.zoo.filled.length), ('สวนมะลิ', 1, 4));

    // The house in the corner leads back to the title, which knows the game.
    state.zoo
      ..coins = 321
      ..day = 6;
    await tap(tester, find.bySemanticsLabel('กลับหน้าแรก'));
    expect(find.byType(HomeShell), findsNothing);
    expect(find.text('สวนมะลิ วันที่ 6'), findsOneWidget);
    expect((await Saves.load()).openAll().single.zoo.coins, 321);
  });

  for (final (name, size, scale) in const [('phone', Size(393, 851), 1.0), ('small phone', Size(320, 568), 1.5), ('tablet', Size(1000, 700), 1.0)]) {
    testWidgets('games are continued, begun, chosen and deleted on a $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      SharedPreferences.setMockInitialValues(_old);

      await start(tester);
      await tap(tester, find.text('เล่นต่อ'));
      expect(open(tester).zoo.coins, 77);
      await tester.binding.handlePopRoute();
      await settle(tester);

      await tap(tester, find.text('เริ่มเกมใหม่'));
      await tap(tester, find.text('ยกเลิก'));
      expect(find.text('เกมที่เซฟไว้ (1)'), findsOneWidget);
      await tap(tester, find.text('เริ่มเกมใหม่'));
      await tap(tester, find.text('เริ่มเล่น'));
      expect(open(tester).file.name, 'สวนที่ 2');

      // Opened anew, the app goes on with the game that was played last.
      await start(tester);
      expect(find.text('สวนที่ 2 วันที่ 1'), findsOneWidget);
      await tap(tester, find.text('เกมที่เซฟไว้ (2)'));
      await tester.scrollUntilVisible(find.text('สวนของฉัน'), 100, scrollable: find.byType(Scrollable).last);
      await tap(tester, find.text('เล่นเกมนี้').last);
      expect(open(tester).file.name, 'สวนของฉัน');
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('สวนของฉัน วันที่ 3'), findsOneWidget);

      await tap(tester, find.text('เกมที่เซฟไว้ (2)'));
      await tap(tester, find.text('ลบ').first);
      await tap(tester, find.text('ไม่'));
      expect(find.text('สวนของฉัน'), findsOneWidget);
      await tap(tester, find.text('ลบ').first);
      expect(find.textContaining('“สวนของฉัน”'), findsOneWidget);
      await tap(tester, find.text('ลบเลย'));
      expect(find.text('สวนของฉัน'), findsNothing);
      await tap(tester, find.text('ลบ'));
      await tap(tester, find.text('ลบเลย'));
      // With nothing left there is only a new game to begin.
      expect(find.byType(SavesScreen), findsNothing);
      expect(find.text('เล่นต่อ'), findsNothing);
      expect(find.text('เริ่มเกมใหม่'), findsOneWidget);
    });
  }

  testWidgets('the title has its own music', (tester) async {
    final ear = _Ear(), saves = await Saves.load(speaker: ear);

    await tester.pumpWidget(AnimalFusionApp(music: saves.music, home: TitleScreen(saves: saves)));
    await settle(tester);
    expect(ear.heard, Song.day);
    // In the evening the zoo plays its night song, and the title does not.
    final evening = saves.create('ข');
    evening.zoo.clock = 190;
    evening.save();
    await tester.pumpWidget(AnimalFusionApp(key: UniqueKey(), music: saves.music, home: TitleScreen(saves: saves)));
    await tap(tester, find.text('เล่นต่อ'));
    expect(ear.heard, Song.night);
    await tap(tester, find.bySemanticsLabel('กลับหน้าแรก'));
    await settle(tester);
    expect(ear.heard, Song.day);
  });
}

class _Ear implements Speaker {
  Song? heard;

  @override
  Future<void> play(Song song) async => heard = song;

  @override
  Future<void> pause() async => heard = null;

  @override
  Future<void> setVolume(double volume) async {}
}
