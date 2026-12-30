import 'package:material_ui/material_ui.dart';

import 'creature.dart';
import 'host/host.dart';

class CreatureView extends StatelessWidget {
  const CreatureView(this.creature, {super.key, this.size, this.silhouette = false});

  final Creature creature;
  final double? size;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    final image = Image(
      image: paintingOf(creature),
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      color: silhouette ? const Color(0xFFB4C2BC) : null,
      colorBlendMode: silhouette ? BlendMode.srcIn : null,
    );
    return Semantics(
      image: true,
      label: silhouette ? 'สัตว์ที่ยังไม่เจอ' : creature.name,
      child: SizedBox(
        width: size,
        height: size,
        child: AspectRatio(aspectRatio: 1, child: image),
      ),
    );
  }
}
