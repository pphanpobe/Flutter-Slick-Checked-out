import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/opinions.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/scenery.dart';
import '../zoo/zoo.dart';
import 'pen_screen.dart';
import 'plot_view.dart';

/// How the day went, and the button that starts the next one.
class DayScreen extends StatelessWidget {
  const DayScreen(
      {super.key, required this.park, required this.state, required this.onShowZoo, required this.onShowStaff});

  final Park park;
  final GameState state;

  final VoidCallback onShowZoo;
  final VoidCallback onShowStaff;

  @override
  Widget build(BuildContext context) {
    final zoo = park.zoo;
    return ListenableBuilder(
      listenable: zoo,
      builder: (context, _) {
        final text = Theme.of(context).textTheme;
        final ranked = zoo.filled.toList()..sort((a, b) => b.hearts.compareTo(a.hearts));
        final complaints = [for (final c in zoo.worstComplaints) if (c.pen.animal != null) c], praise = zoo.topPraise;
        final best = ranked.firstOrNull;
        final worst = complaints.where((c) => c.topic != Topic.litter).firstOrNull?.pen ?? (ranked.length > 1 && ranked.last.hearts < 5 ? ranked.last : null);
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
                  if (praise.isNotEmpty) ...[
                    _heading(context, 'คนชอบเพราะ'),
                    for (final MapEntry(key: topic, value: n) in praise.take(3)) _row(context, topic.icon, topic.like!, n),
                  ],
                  if (complaints.isNotEmpty) ...[
                    _heading(context, 'คนบ่นเรื่อง'),
                    for (final (:topic, :pen, :count) in complaints.take(3))
                      InkWell(
                        onTap: topic == Topic.litter ? onShowStaff : () => PenScreen.open(context, state, park, pen),
                        child: _row(context, topic.icon, topic.dislike!, count,
                            more: '${topic == Topic.litter ? 'โซน${pen.zone.label}' : pen.animal!.name}: ${topic.fix}'),
                      ),
                  ],
                  if (zoo.wishes.isNotEmpty) ...[
                    _heading(context, 'คนอยากได้แต่ยังไม่มี'),
                    for (final MapEntry(key: kind, value: n) in zoo.topWishes.take(3))
                      InkWell(
                        onTap: () {
                          park.shown.value = Zone.plaza;
                          onShowZoo();
                        },
                        child: _row(context, kind.icon, kind.label, n),
                      ),
                  ],
                  if (zoo.sales > 0 || zoo.wages > 0) ..._money(context, zoo),
                  if (zoo.visits > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('แตะคนดูในสวน จะได้อ่านว่าเขาคิดอะไร', style: text.bodySmall!.copyWith(color: quiet)),
                    ),
                  const SizedBox(height: 12),
                  if (best != null)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _pen(context, best, 'คอกเด่นวันนี้', meadow)),
                          if (worst != null && worst != best) ...[
                            const SizedBox(width: 8),
                            Expanded(child: _pen(context, worst, 'คอกที่ควรแก้', const Color(0xFFDFE6F3))),
                          ],
                        ],
                      ),
                    ),
                  if (best == null || worst == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(best == null ? 'ยังไม่มีสัตว์ในสวน ไปวางสัตว์ลงคอกก่อน' : 'ทุกคอกดีหมดแล้ว ลองเปิดคอกใหม่ดู',
                          textAlign: TextAlign.center, style: text.bodyMedium),
                    ),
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
                            onShowZoo();
                          },
                          child: const Text('เปิดวันใหม่'),
                        ),
                      ),
                    ],
                  ),
                  if (zoo.staff.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                          zoo.coins < zoo.wageBill
                              ? 'ค่าจ้างวันใหม่ ${withCommas(zoo.wageBill)} เหรียญ แต่เหรียญไม่พอ คนที่ไม่ได้ค่าจ้างจะหยุดงาน'
                              : 'เปิดวันใหม่แล้วจะจ่ายค่าจ้าง ${withCommas(zoo.wageBill)} เหรียญ',
                          textAlign: TextAlign.center,
                          style: text.bodySmall!.copyWith(color: zoo.coins < zoo.wageBill ? redInk : quiet)),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _heading(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 2),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      );

  /// What came in today and what the staff got.
  List<Widget> _money(BuildContext context, Zoo zoo) {
    final text = Theme.of(context).textTheme;
    Widget line(String title, int coins, {bool total = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(title, style: total ? text.titleMedium : text.bodyMedium)),
              Text('${coins < 0 ? '−' : ''}${withCommas(coins.abs())}',
                  style: text.titleMedium!.copyWith(color: coins < 0 ? redInk : null)),
            ],
          ),
        );
    return [
      _heading(context, 'รายรับรายจ่าย'),
      line('คนดูสัตว์', zoo.earned),
      line('ร้านค้าและของที่เดินขาย', zoo.sales),
      line('ค่าจ้างพนักงาน', -zoo.wages),
      const Divider(color: sand, thickness: 2, height: 8),
      line('เหลือ', zoo.earned + zoo.sales - zoo.wages, total: true),
    ];
  }

  Widget _row(BuildContext context, PixIcon icon, String title, int count, {String? more}) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 30, height: 23, child: Center(child: PixImage.icon(icon))),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(TextSpan(text: title, style: text.bodyMedium, children: [
              if (more != null) TextSpan(text: '\n$more', style: text.bodySmall!.copyWith(color: quiet)),
            ])),
          ),
          const SizedBox(width: 8),
          Text(withCommas(count), style: text.titleMedium),
        ],
      ),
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
