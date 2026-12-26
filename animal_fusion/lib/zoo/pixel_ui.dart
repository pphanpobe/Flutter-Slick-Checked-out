import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../creature_view.dart';
import '../facts.dart';
import '../species.dart';
import '../theme.dart';
import 'icons.dart';
import 'pix_cache.dart';
import 'zoo.dart';

/// A framed tappable or plain box.
class PixelBox extends StatelessWidget {
  const PixelBox({
    super.key,
    required this.child,
    this.onTap,
    this.color = paper,
    this.border = const PixelBorder(),
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final PixelBorder border;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: border,
        child: Padding(
          padding: EdgeInsets.all(border.unit),
          child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      );
}

/// Five small hearts, [count] of them red.
class Hearts extends StatelessWidget {
  const Hearts(this.count, {super.key, this.scale = 2});

  final int count;
  final double scale;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$count จาก 5 หัวใจ',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: scale / 2),
                child: PixImage.icon(i < count ? PixIcon.heart : PixIcon.noHeart, scale: scale),
              ),
          ],
        ),
      );
}

/// One to three stars; animals with more are harder to catch.
class Rarity extends StatelessWidget {
  const Rarity(this.stars, {super.key});

  final int stars;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'หายากระดับ $stars จาก 3',
        child: Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < stars; i++) PixImage.icon(PixIcon.star)]),
      );
}

class CoinCount extends StatelessWidget {
  const CoinCount(this.coins, {super.key, this.size = 17});

  final int coins;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixImage.icon(PixIcon.coin),
          const SizedBox(width: 6),
          Text(withCommas(coins),
              semanticsLabel: '$coins เหรียญ', style: TextStyle(fontSize: size, height: 1.3, fontWeight: FontWeight.w700)),
        ],
      );
}

String withCommas(int n) => '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

void say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(message, textAlign: TextAlign.center), duration: const Duration(milliseconds: 1800)));

/// Pops up the painted picture of [c] in its habitat, with an extra [note].
/// Completes with true if the player chooses [action].
Future<bool> showAnimalCard(BuildContext context, Creature c, {int? hearts, String? note, String? action}) async {
  final chosen = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: paper,
      shape: goldFrame,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: _AnimalCard(c, hearts, note, action)),
    ),
  );
  return chosen ?? false;
}

/// The painted picture of an animal where it lives.
class AnimalPicture extends StatelessWidget {
  const AnimalPicture(this.creature, {super.key});

  final Creature creature;

  /// Loads the pictures, so that they are there the moment they are shown.
  static void prepare(BuildContext context, Creature c) {
    for (final name in [c.asset, c.shape.habitat]) {
      precacheImage(AssetImage(name), context);
    }
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: const Border(bottom: BorderSide(color: dusk, width: 3)),
            image: DecorationImage(
                image: AssetImage(creature.shape.habitat), fit: BoxFit.cover, alignment: Alignment.bottomCenter),
          ),
          child: Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 16), child: CreatureView(creature)),
        ),
      );
}

class _AnimalCard extends StatelessWidget {
  const _AnimalCard(this.creature, this.hearts, this.note, this.action);

  final Creature creature;
  final int? hearts;
  final String? note;
  final String? action;

  @override
  Widget build(BuildContext context) {
    final c = creature, text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimalPicture(c),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(c.name, style: text.headlineSmall)),
                            if (c.isPure) Rarity(c.shape.rarity),
                          ],
                        ),
                        if (note case final note?) Text(note, style: text.titleMedium),
                        if (hearts case final hearts?)
                          Padding(padding: const EdgeInsets.only(bottom: 6), child: Hearts(hearts, scale: 3)),
                        Text('ในสวนชอบอยู่${c.homes.map((z) => z.label).join('หรือ')}',
                            style: text.bodyMedium!.copyWith(color: quiet)),
                        const SizedBox(height: 6),
                        FactSheet(c),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: dusk, width: 3))),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('ปิด'))),
                if (action case final action?) ...[
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What there is to learn about an animal; for a hybrid, about each parent.
class FactSheet extends StatefulWidget {
  const FactSheet(this.creature, {super.key});

  final Creature creature;

  @override
  State<FactSheet> createState() => _FactSheetState();
}

class _FactSheetState extends State<FactSheet> {
  late Species _shown = widget.creature.shape;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, coat = widget.creature.coat, facts = factsById[_shown.id]!;
    Widget row(String title, String body) => Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Text.rich(
            TextSpan(text: '$title\n', style: text.titleSmall!.copyWith(color: const Color(0xFF2F7A42), fontWeight: FontWeight.w700), children: [
              TextSpan(text: body, style: text.bodyMedium),
            ]),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (coat != null) ...[
          Text('ลูกผสม แตะเพื่ออ่านเรื่องของแต่ละตัว', style: text.bodySmall!.copyWith(color: quiet)),
          const SizedBox(height: 5),
          Row(
            children: [
              for (final s in [widget.creature.shape, coat])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Semantics(
                      button: true,
                      selected: s == _shown,
                      child: PixelBox(
                        onTap: () => setState(() => _shown = s),
                        color: s == _shown ? meadow : paper,
                        border: s == _shown
                            ? const PixelBorder(shine: Color(0xFFF1FFE6), shade: Color(0xFF9FD28A))
                            : const PixelBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.name, style: text.titleSmall)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (facts.symbol case final symbol?) row('สัญลักษณ์', symbol),
        row('ลักษณะนิสัย', facts.nature),
        row('อาหาร', facts.food),
        row('ถิ่นที่อยู่', facts.home),
        row('ขนาด', facts.size),
        row('รู้ไหม', _shown.fact),
      ],
    );
  }
}

/// Coloured bar with a frame around it, filled to [value].
class PixelBar extends StatelessWidget {
  const PixelBar(this.value, {super.key, required this.color, this.height = 14});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(color: const Color(0xFFECD9B4), border: Border.all(color: dusk, width: 2)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
            widthFactor: value.clamp(0, 1), heightFactor: 1, child: ColoredBox(color: color)),
      );
}
