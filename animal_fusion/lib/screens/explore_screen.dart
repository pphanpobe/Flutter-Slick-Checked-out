import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../creature_painter.dart';
import '../game_state.dart';
import '../species.dart';
import '../theme.dart';
import 'catch_screen.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ไปจับสัตว์ที่ไหนดี', style: text.headlineSmall),
                Text('เจอแล้ว ${state.caught.length} จาก ${allSpecies.length} ชนิด', style: text.bodyMedium),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240, mainAxisExtent: 176, crossAxisSpacing: 12, mainAxisSpacing: 12),
            itemCount: Region.values.length,
            itemBuilder: (context, i) => _RegionCard(region: Region.values[i], state: state),
          ),
        ),
      ],
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({required this.region, required this.state});

  final Region region;
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final info = regionInfo[region]!;
    final total = allSpecies.where((s) => s.region == region).length;
    return Material(
      color: info.sky,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => CatchScreen(region: region, state: state))),
        child: Stack(
          children: [
            Positioned(left: -20, right: -20, bottom: -50, height: 100, child: DecoratedBox(decoration: BoxDecoration(color: info.ground, borderRadius: const BorderRadius.all(Radius.elliptical(200, 60))))),
            Positioned(right: 4, bottom: 4, child: ExcludeSemantics(child: CreatureView(Creature.pure(speciesById[info.mascot]!), size: 118))),
            Positioned(
              left: 14,
              top: 10,
              right: 8,
              child: Text(info.name, style: Theme.of(context).textTheme.titleMedium),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(color: leafDark, borderRadius: BorderRadius.circular(20)),
                child: Text('${state.caughtIn(region)}/$total', style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
