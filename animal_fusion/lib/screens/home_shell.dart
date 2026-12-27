import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../music.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import 'book_screen.dart';
import 'day_screen.dart';
import 'globe_screen.dart';
import 'lab_screen.dart';
import 'staff_screen.dart';
import 'zoo_screen.dart';

/// One game: the zoo and the other tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final GameState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _tabs = [
    (PixIcon.zoo, 'สวน'),
    (PixIcon.globe, 'ออกจับ'),
    (PixIcon.flask, 'รวมร่าง'),
    (PixIcon.book, 'สมุดสัตว์'),
    (PixIcon.team, 'พนักงาน'),
    (PixIcon.chart, 'สรุปวัน'),
  ];

  late final _park = Park(widget.state.zoo);
  late final _lifecycle = AppLifecycleListener(onInactive: widget.state.save);
  int _tab = 0;

  Music get _music => widget.state.music;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    widget.state.zoo.addListener(_chooseSong);
    _chooseSong();
  }

  void _chooseSong() => _music.place = switch (_tab) {
        1 => Song.globe,
        2 => Song.lab,
        _ => widget.state.zoo.isDark ? Song.night : Song.day,
      };

  void _open(int tab) {
    setState(() => _tab = tab);
    _chooseSong();
  }

  @override
  void dispose() {
    widget.state.zoo.removeListener(_chooseSong);
    _lifecycle.dispose();
    _park.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ZooScreen(park: _park, state: widget.state, onCloseDay: () => _open(5)),
      GlobeScreen(state: widget.state),
      LabScreen(state: widget.state),
      BookScreen(state: widget.state),
      StaffScreen(park: _park, onVisit: () => _open(0)),
      DayScreen(park: _park, state: widget.state, onShowZoo: () => _open(0), onShowStaff: () => _open(4)),
    ];
    return Scaffold(
      backgroundColor: dusk,
      body: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: paper,
          child: ListenableBuilder(
            listenable: widget.state,
            builder: (context, _) => IndexedStack(
              index: _tab,
              // The park stands still while another tab is open.
              children: [for (final (i, s) in screens.indexed) TickerMode(enabled: i == _tab, child: s)],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (i, (icon, label)) in _tabs.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == _tab,
                  child: Material(
                    color: i == _tab ? mango : dusk,
                    child: InkWell(
                      onTap: () => _open(i),
                      child: SizedBox(
                        height: 68,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PixImage.icon(icon),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(label,
                                    style: TextStyle(
                                        fontSize: 14,
                                        height: 1.3,
                                        fontWeight: FontWeight.w700,
                                        color: i == _tab ? dusk : Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
