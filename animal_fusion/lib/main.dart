import 'package:material_ui/material_ui.dart';

import 'game_state.dart';
import 'screens/book_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/lab_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AnimalFusionApp(state: await GameState.load()));
}

class AnimalFusionApp extends StatelessWidget {
  const AnimalFusionApp({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'รวมร่างสัตว์โลก',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: HomeShell(state: state),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final GameState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) => IndexedStack(
            index: _tab,
            children: [
              LabScreen(state: widget.state),
              ExploreScreen(state: widget.state),
              BookScreen(state: widget.state),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.science_outlined), selectedIcon: Icon(Icons.science), label: 'รวมร่าง'),
          NavigationDestination(icon: Icon(Icons.public), label: 'ออกจับ'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'สมุดสัตว์'),
        ],
      ),
    );
  }
}
