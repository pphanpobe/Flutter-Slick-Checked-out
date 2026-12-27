import 'package:material_ui/material_ui.dart';

import 'music.dart';
import 'saves.dart';
import 'screens/title_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final saves = await Saves.load(speaker: PhoneSpeaker());
  runApp(AnimalFusionApp(music: saves.music, home: TitleScreen(saves: saves)));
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
        home: widget.home,
      );
}
