import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/scenery.dart';
import '../zoo/zoo.dart';
import 'pen_screen.dart';

/// How the day went, and the button that starts the next one.
class DayScreen extends StatelessWidget {
  const DayScreen({super.key, required this.park, required this.state, required this.onNextDay});

  final Park park;
  final GameState state;

  /// Shows the zoo again.
  final VoidCallback onNextDay;

  @override
  Widget build(BuildContext context) {
    final zoo = park.zoo;
    return ListenableBuilder(
      listenable: zoo,
      builder: (context, _) {
        final text = Theme.of(context).textTheme;
        final ranked = zoo.filled.toList()..sort((a, b) => b.hearts.compareTo(a.hearts));
        final best = ranked.firstOrNull, worst = ranked.length > 1 && ranked.last.hearts < 5 ? ranked.last : null;
        final problem = worst?.reasonsFor(worst.animal!).where((r) => !r.met).firstOrNull;
        return ListView(
          children: [
            _title(zoo),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('คนดู ${withCommas(zoo.visits)} ครั้ง', style: text.headlineSmall),
                      CoinCount(zoo.earned, size: 22),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final (mood, icon, label, color) in const [
                    (Mood.love, PixIcon.love, 'ชอบ', cherry),
                    (Mood.okay, PixIcon.okay, 'เฉย ๆ', mango),
                    (Mood.dislike, PixIcon.dislike, 'ไม่ชอบ', Color(0xFF7D8FB3)),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          PixImage.icon(icon),
                          SizedBox(width: MediaQuery.textScalerOf(context).scale(66), child: Text('  $label', style: text.bodyMedium)),
                          Expanded(
                              child: PixelBar(zoo.moods[mood]! / max(1, zoo.moods.values.reduce(max)), color: color, height: 18)),
                          SizedBox(
                              width: MediaQuery.textScalerOf(context).scale(44),
                              child: Text('${zoo.moods[mood]}', textAlign: TextAlign.end, style: text.titleMedium)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (best != null)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _pen(context, best, 'คอกเด่นวันนี้', meadow)),
                          if (worst != null) ...[
                            const SizedBox(width: 8),
                            Expanded(child: _pen(context, worst, 'คอกที่ควรแก้', const Color(0xFFDFE6F3))),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  Text(
                      best == null
                          ? 'ยังไม่มีสัตว์ในสวน ไปวางสัตว์ลงคอกก่อน'
                          : problem == null
                              ? 'ทุกคอกดีหมดแล้ว ลองเปิดคอกใหม่ดู'
                              : '${worst!.animal!.name}: ${problem.text}',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (worst != null) ...[
                        Expanded(
                            child: OutlinedButton(
                                onPressed: () => PenScreen.open(context, state, park, worst), child: const Text('ไปแก้คอก'))),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            zoo.nextDay();
                            onNextDay();
                          },
                          child: const Text('เปิดวันใหม่'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _title(Zoo zoo) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AspectRatio(
            aspectRatio: 192 / 104,
            child: LayoutBuilder(
              builder: (context, box) {
                final scale = box.maxWidth / 192;
                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                        left: 0,
                        top: -10 * scale,
                        child: PixImage(192, 132, () => PixCache.instance.image('evening', paintEvening), scale: scale)),
                    Positioned(
                      left: 46 * scale,
                      top: 24 * scale,
                      width: 102 * scale,
                      height: 16 * scale,
                      child: FittedBox(
                        child: Text(zoo.closingTime ? 'ปิดสวนวันที่ ${zoo.day}' : 'วันที่ ${zoo.day}',
                            style: const TextStyle(height: 1.9, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

  Widget _pen(BuildContext context, Pen pen, String title, Color color) {
    final text = Theme.of(context).textTheme;
    return PixelBox(
      color: color,
      border: PixelBorder(shade: Color.lerp(color, dusk, .18)!),
      child: Column(
        children: [
          Text(title, textAlign: TextAlign.center, style: text.bodySmall),
          PixImage.sprite(pen.animal!, scale: 2.6),
          Text(pen.animal!.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
          Hearts(pen.hearts),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
