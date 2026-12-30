import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'host/host.dart';
import 'music.dart';
import 'saves.dart';
import 'screens/title_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final warning = await prepareSaves();
  final saves = await Saves.load(speaker: newSpeaker());
  runApp(AnimalFusionApp(music: saves.music, home: TitleScreen(saves: saves, warning: warning)));
}

/// The frame around every screen. The music rests while the app is hidden.
class AnimalFusionApp extends StatefulWidget {
  const AnimalFusionApp({super.key, required this.music, required this.home});

  final Music music;
  final Widget home;

  @override
  State<AnimalFusionApp> createState() => _AnimalFusionAppState();
}

class _AnimalFusionAppState extends State<AnimalFusionApp> {
  late final _lifecycle = AppLifecycleListener(
    onHide: () => widget.music.awake = false,
    onShow: () => widget.music.awake = true,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'รวมร่างสัตว์โลก',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // A mouse drags pages and lists just like a finger.
        scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        home: widget.home,
      );
}
