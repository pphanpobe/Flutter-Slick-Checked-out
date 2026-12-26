import 'package:material_ui/material_ui.dart';

import 'creature.dart';
import 'creature_painter.dart';
import 'theme.dart';

class CreatureTile extends StatelessWidget {
  const CreatureTile({super.key, required this.creature, this.onTap, this.locked = false});

  final Creature creature;
  final VoidCallback? onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Expanded(child: Center(child: AspectRatio(aspectRatio: 1, child: CreatureView(creature, silhouette: locked)))),
                Text(locked ? 'ยังไม่เจอ' : creature.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );
}

const creatureGrid = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 130, mainAxisExtent: 134, crossAxisSpacing: 10, mainAxisSpacing: 10);

/// Stats and where each part of the animal came from.
class CreatureFacts extends StatelessWidget {
  const CreatureFacts(this.creature, {super.key});

  final Creature creature;

  @override
  Widget build(BuildContext context) {
    final c = creature;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.isPure)
          Text(c.head.fact, textAlign: TextAlign.center, style: text.bodyMedium)
        else
          Text('หัว${c.head.name} ตัว${c.body.name}\nสี${c.coat.name} ลาย${c.mark.name}',
              textAlign: TextAlign.center, style: text.bodyMedium),
        const SizedBox(height: 12),
        _stat(context, 'พลัง', c.power, const Color(0xFFE4572E)),
        _stat(context, 'ความเร็ว', c.speed, const Color(0xFF2E86DE)),
        _stat(context, 'ความฉลาด', c.brain, const Color(0xFF8E5BC0)),
        _stat(context, 'ความอึด', c.tough, const Color(0xFF3B9B5F)),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, int value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(width: 84, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: value / 10, minHeight: 11, color: color, backgroundColor: sprout),
              ),
            ),
            SizedBox(width: 30, child: Text('$value', textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodySmall)),
          ],
        ),
      );
}

Future<void> showCreatureSheet(BuildContext context, Creature creature) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CreatureView(creature, size: 210),
              Text(creature.name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              CreatureFacts(creature),
            ],
          ),
        ),
      ),
    );
