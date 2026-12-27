import 'package:animal_fusion/game_state.dart';
import 'package:animal_fusion/main.dart';
import 'package:animal_fusion/music.dart';
import 'package:animal_fusion/saves.dart';
import 'package:animal_fusion/screens/home_shell.dart';
import 'package:flutter/widgets.dart';

/// The game played last, or a new one.
Future<GameState> loadGame({Speaker? speaker}) async {
  final saves = await Saves.load(speaker: speaker);
  return saves.openAll().firstOrNull ?? saves.create('สวนทดสอบ');
}

/// The app with [state] already open.
Widget playing(GameState state) => AnimalFusionApp(music: state.music, home: HomeShell(state: state));
