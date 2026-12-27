import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../game_state.dart';
import '../species.dart';
import '../widgets.dart';

class BookScreen extends StatelessWidget {
  const BookScreen({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget heading(String title, String count) => SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Row(children: [Expanded(child: Text(title, style: text.titleMedium)), Text(count, style: text.bodySmall)]),
          ),
        );
    Widget grid(int count, Widget Function(int) build) => SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid.builder(gridDelegate: creatureGrid, itemCount: count, itemBuilder: (_, i) => build(i)),
        );

    final hybrids = state.hybrids.reversed.toList();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverToBoxAdapter(child: Text('สมุดสัตว์', style: text.headlineSmall)),
        ),
        heading('สัตว์ลูกผสม', '${hybrids.length} ชนิด'),
        if (hybrids.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(child: Text('ลองรวมร่างสัตว์สองตัว ตัวใหม่จะมาอยู่ตรงนี้', style: text.bodyMedium)),
          )
        else
          grid(hybrids.length, (i) => CreatureTile(creature: hybrids[i], onTap: () => showCreatureSheet(context, hybrids[i], state.zoo))),
        for (final region in Region.values) ...[
          heading(regionInfo[region]!.name, '${state.caughtIn(region)}/${_of(region).length}'),
          grid(_of(region).length, (i) {
            final species = _of(region)[i];
            final creature = Creature.pure(species);
            final known = state.hasCaught(species);
            return CreatureTile(
                creature: creature, locked: !known, onTap: known ? () => showCreatureSheet(context, creature, state.zoo) : null);
          }),
        ],
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }

  static List<Species> _of(Region r) => [
        for (final s in allSpecies)
          if (s.region == r) s,
      ];
}
