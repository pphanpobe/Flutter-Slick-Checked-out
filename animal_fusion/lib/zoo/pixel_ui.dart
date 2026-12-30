import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../creature_view.dart';
import '../facts.dart';
import '../host/host.dart';
import '../music.dart';
import '../species.dart';
import '../theme.dart';
import 'icons.dart';
import 'opinions.dart';
import 'pix_cache.dart';
import 'traits.dart';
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

/// A small button in an upper corner of a picture.
class CornerButton extends StatelessWidget {
  const CornerButton({super.key, required this.icon, required this.label, required this.onTap, this.left = false});

  final PixIcon icon;
  final String label;
  final VoidCallback onTap;
  final bool left;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        // Small enough to stay clear of the name boards, with more room around
        // it for the finger.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(left ? 1 : 18, 1, left ? 18 : 1, 16),
            child: PixelBox(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: PixImage.icon(icon, scale: 1.6),
            ),
          ),
        ),
      );
}

/// Turns the music on and off.
class MusicButton extends StatelessWidget {
  const MusicButton(this.music, {super.key});

  final Music music;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: music,
        builder: (context, _) => CornerButton(
            icon: music.on ? PixIcon.note : PixIcon.noNote, label: music.on ? 'ปิดเพลง' : 'เปิดเพลง', onTap: music.toggle),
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

/// A reason for liking or disliking a pen, with what can be done about it.
class OpinionRow extends StatelessWidget {
  const OpinionRow(this.opinion, {super.key, this.showPoints = false, this.showFix = true});

  final Opinion opinion;

  /// Shows what it does to the hearts of the pen.
  final bool showPoints;
  final bool showFix;

  static const good = Color(0xFF2F7A42);
  static const bad = Color(0xFFA02A49);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, o = opinion, fix = showFix ? o.fix : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 30, height: 23, child: Center(child: PixImage.icon(o.topic.icon))),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(TextSpan(
                text: o.text,
                style: text.bodyMedium!.copyWith(color: o.good ? dusk : bad, fontWeight: o.good ? null : FontWeight.w700),
                children: [
                  if (fix != null)
                    TextSpan(text: '\n$fix', style: text.bodySmall!.copyWith(color: quiet, fontWeight: FontWeight.w400)),
                ])),
          ),
          if (showPoints && o.points != 0)
            Text('${o.points > 0 ? '+' : '−'}${o.points.abs()}',
                style: text.titleMedium!.copyWith(color: o.good ? good : bad)),
        ],
      ),
    );
  }
}

String withCommas(int n) => '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

void say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(message, textAlign: TextAlign.center), duration: const Duration(milliseconds: 1800)));

/// Asks before something that cannot be undone.
Future<bool> confirm(BuildContext context, String question, String detail, String yes) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: paper,
        shape: goldFrame,
        title: Text(question, style: Theme.of(context).textTheme.titleMedium),
        content: Text(detail, style: Theme.of(context).textTheme.bodyMedium),
        actionsOverflowButtonSpacing: 8,
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('ไม่')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;

/// Pops up the painted picture of [c] in its habitat, with an extra [note].
/// Completes with true if the player chooses [action]. With a [zoo], the player
/// can put up a sign after reading.
Future<bool> showAnimalCard(BuildContext context, Creature c, {Zoo? zoo, int Function()? hearts, String? note, String? action}) async {
  final chosen = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: paper,
      shape: goldFrame,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: _AnimalCard(c, zoo, hearts, note, action)),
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
    precacheImage(paintingOf(c), context);
    precacheImage(AssetImage(c.shape.habitat), context);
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
  const _AnimalCard(this.creature, this.zoo, this.hearts, this.note, this.action);

  final Creature creature;
  final Zoo? zoo;
  final int Function()? hearts;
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
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ListenableBuilder(
                                listenable: Listenable.merge([zoo]), builder: (_, _) => Hearts(hearts(), scale: 3)),
                          ),
                        Text('ในสวนชอบอยู่${c.homes.map((z) => z.label).join('หรือ')}',
                            style: text.bodyMedium!.copyWith(color: quiet)),
                        const SizedBox(height: 6),
                        FactSheet(c, zoo: zoo),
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
/// Whoever has read to the end can put up a sign for the visitors.
class FactSheet extends StatefulWidget {
  const FactSheet(this.creature, {super.key, this.zoo});

  final Creature creature;
  final Zoo? zoo;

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
        if (widget.zoo case final zoo?) Padding(padding: const EdgeInsets.only(top: 14), child: _sign(zoo)),
      ],
    );
  }

  Widget _sign(Zoo zoo) {
    final text = Theme.of(context).textTheme, other = widget.creature.parents.where((s) => !zoo.hasRead(s)).firstOrNull;
    if (!zoo.hasRead(_shown)) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => setState(() => zoo.read(_shown)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixImage.icon(PixIcon.sign),
              const SizedBox(width: 10),
              const Flexible(child: Text('อ่านจบแล้ว ขึ้นป้ายให้คนดู', textAlign: TextAlign.center)),
            ],
          ),
        ),
      );
    }
    return Row(
      children: [
        PixImage.icon(PixIcon.sign),
        const SizedBox(width: 10),
        Expanded(
          child: Text(other == null ? 'มีป้ายความรู้ที่คอกแล้ว คนดูชอบ' : 'อ่านเรื่อง${other.name}ด้วย ป้ายถึงจะขึ้น',
              style: text.bodyMedium!.copyWith(color: OpinionRow.good, fontWeight: FontWeight.w700)),
        ),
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
