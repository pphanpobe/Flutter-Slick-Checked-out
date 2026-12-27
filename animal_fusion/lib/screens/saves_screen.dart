import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../saves.dart';
import '../species.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';

/// All saved games. Closes with the one that the player wants to play.
class SavesScreen extends StatefulWidget {
  const SavesScreen({super.key, required this.saves});

  final Saves saves;

  @override
  State<SavesScreen> createState() => _SavesScreenState();
}

class _SavesScreenState extends State<SavesScreen> {
  late List<GameState> _games = widget.saves.openAll();

  Future<void> _delete(GameState game) async {
    final sure = await confirm(context, 'ลบ “${game.file.name}” ไหม',
        'สัตว์ ${game.caught.length + game.hybrids.length} ชนิดกับเหรียญ ${withCommas(game.zoo.coins)} เหรียญในเกมนี้จะหายไป เอากลับมาไม่ได้', 'ลบเลย');
    if (!sure || !mounted) return;
    widget.saves.delete(game.file);
    setState(() => _games = widget.saves.openAll());
    if (_games.isEmpty) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: dusk,
      body: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: meadow,
          child: Column(
            children: [
              Container(
                color: dusk,
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
                child: Row(
                  children: [
                    PixelBox(
                      onTap: () => Navigator.pop(context),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text('‹ กลับ', style: text.titleMedium),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('เกมที่เซฟไว้', style: text.titleMedium!.copyWith(color: Colors.white))),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    for (final game in _games)
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _SaveCard(game, onPlay: () => Navigator.pop(context, game), onDelete: () => _delete(game)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveCard extends StatelessWidget {
  const _SaveCard(this.game, {required this.onPlay, required this.onDelete});

  final GameState game;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, zoo = game.zoo, played = game.file.played;
    Widget fact(PixIcon icon, String value, String meaning) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixImage.icon(icon, scale: 1.6),
            const SizedBox(width: 5),
            Text(value, semanticsLabel: meaning, style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
          ],
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PixelBox(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(game.file.name, style: text.headlineSmall!.copyWith(fontSize: 21))),
                const SizedBox(width: 8),
                for (final p in zoo.filled.take(2)) PixImage.sprite(p.animal!, scale: 1.4),
              ],
            ),
            if (played != null) Text('เล่นล่าสุด ${whenPlayed(played, DateTime.now())}', style: text.bodySmall!.copyWith(color: quiet)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                fact(PixIcon.sun, 'วันที่ ${zoo.day}', 'วันที่ ${zoo.day}'),
                fact(PixIcon.coin, withCommas(zoo.coins), '${zoo.coins} เหรียญ'),
                fact(PixIcon.paw, '${game.caught.length}/${allSpecies.length}', 'จับแล้ว ${game.caught.length} ชนิด'),
                fact(PixIcon.flask, '${game.hybrids.length}', 'ลูกผสม ${game.hybrids.length} ชนิด'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton(onPressed: onDelete, child: const Text('ลบ')),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: onPlay, child: const Text('เล่นเกมนี้'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _months = ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', 'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'];

/// The time [at] in words, seen from [now].
String whenPlayed(DateTime at, DateTime now) {
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  final time = '${at.hour}:${'${at.minute}'.padLeft(2, '0')} น.';
  return switch (days) {
    0 => 'วันนี้ $time',
    1 => 'เมื่อวาน $time',
    // Thai years are 543 ahead.
    _ => '${at.day} ${_months[at.month - 1]}${at.year == now.year ? '' : ' ${at.year + 543}'} $time',
  };
}
