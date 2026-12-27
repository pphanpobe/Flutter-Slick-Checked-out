import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../zoo/crowd.dart';
import '../zoo/icons.dart';
import '../zoo/opinions.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/scenery.dart';
import '../zoo/shoppers.dart';
import '../zoo/shops.dart';
import '../zoo/walker.dart';
import '../zoo/zoo.dart';

/// Who a visitor is and what they think of the last animal they saw. Completes
/// with the pen to look after if the player wants to do something about it.
Future<Pen?> showVisitorCard(BuildContext context, Visitor visitor, Zoo zoo) => showDialog<Pen>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        backgroundColor: paper,
        shape: goldFrame,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: _VisitorCard(visitor, zoo)),
      ),
    );

class _VisitorCard extends StatelessWidget {
  const _VisitorCard(this.visitor, this.zoo);

  final Visitor visitor;
  final Zoo zoo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, taste = visitor.taste;
    final verdict = switch (visitor) { Onlooker(:final verdict) => verdict, _ => null };
    final who = taste.nation == null
        ? (taste.child ? 'เด็กที่มาเที่ยว' : 'คนที่มาเที่ยว')
        : '${taste.child ? 'เด็ก' : 'นักท่องเที่ยว'}จาก${taste.nation!.label}';
    final about = [
      if (taste.favourite case final favourite?) 'ชอบ${favourite.label}',
      if (taste.brave) 'ชอบสัตว์ดุ ๆ',
      if (taste.fear case final fear?) 'กลัว${fear.label}',
    ];
    final pen = verdict == null ? null : zoo.penOf(verdict.animal);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PixImage(13, taste.child ? 16 : 18, () => PixCache.instance.image(
                    (visitor.look, 'portrait'), () => paintVisitor(visitor.look, Facing.front, 0)), scale: 4),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(who, style: text.titleMedium),
                      Text(about.isEmpty ? 'ชอบดูสัตว์ทุกอย่าง' : about.join(' '),
                          style: text.bodyMedium!.copyWith(color: quiet)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (visitor case final Shopper shopper)
              ..._shopping(context, shopper)
            else if (verdict == null)
              Text(
                  switch (visitor) {
                    Onlooker(:final target?) => 'กำลังไปดู${target.name}',
                    _ => 'กำลังเดินเที่ยวอยู่',
                  },
                  style: text.bodyMedium)
            else ...[
              Row(
                children: [
                  PixImage.icon(switch (verdict.mood) {
                    Mood.love => PixIcon.love,
                    Mood.okay => PixIcon.okay,
                    Mood.dislike => PixIcon.dislike,
                  }),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                        '${switch (verdict.mood) {
                          Mood.love => 'ชอบ',
                          Mood.okay => 'เฉย ๆ กับ',
                          Mood.dislike => 'ไม่ชอบ',
                        }}${verdict.animal.name}',
                        style: text.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (verdict.said.isEmpty) Text('ไม่มีอะไรสะดุดตา', style: text.bodyMedium),
              for (final o in verdict.said) OpinionRow(o),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('ปิด'))),
                if (pen != null && verdict!.said.any((o) => !o.good && o.topic != Topic.litter)) ...[
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(onPressed: () => Navigator.pop(context, pen), child: const Text('ไปแก้คอก'))),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// What somebody on the shopping square has found and what not.
  List<Widget> _shopping(BuildContext context, Shopper shopper) {
    final text = Theme.of(context).textTheme;
    Widget row(ShopKind kind, String words, [String? more]) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 30, height: 23, child: Center(child: PixImage.icon(kind.icon))),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(TextSpan(text: words, style: text.bodyMedium, children: [
                  if (more != null) TextSpan(text: '\n$more', style: text.bodySmall!.copyWith(color: quiet)),
                ])),
              ),
            ],
          ),
        );
    final soon = [if (shopper.goal case final goal? when !shopper.bought.contains(goal) && !shopper.missed.contains(goal)) goal, ...shopper.wishes];
    return [
      for (final kind in shopper.bought) row(kind, '${kind.goods}แล้ว ชอบมาก'),
      for (final kind in shopper.missed)
        row(kind, 'อยาก${kind.goods} แต่ไม่มี${kind.label}', zoo.lots.any((l) => l.shop == kind) ? null : 'แตะช่องว่างเพื่อสร้าง${kind.label}'),
      for (final kind in soon) row(kind, 'กำลังจะไป${kind.goods}'),
      if (shopper.bought.isEmpty && shopper.missed.isEmpty && soon.isEmpty)
        Text('กำลังเดินเที่ยวอยู่', style: text.bodyMedium),
    ];
  }
}
