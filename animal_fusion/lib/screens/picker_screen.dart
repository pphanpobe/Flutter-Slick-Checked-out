import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../game_state.dart';
import '../species.dart';
import '../theme.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/zoo.dart';

enum _Kind {
  all('ทั้งหมด'),
  pure('ตัวเดิม'),
  hybrid('ลูกผสม');

  const _Kind(this.label);
  final String label;
}

/// Chooses an animal for a pen, best hearts first.
class PickerScreen extends StatefulWidget {
  const PickerScreen({super.key, required this.state, required this.park, required this.pen});

  final GameState state;
  final Park park;
  final Pen pen;

  static Future<void> open(BuildContext context, GameState state, Park park, Pen pen) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => PickerScreen(state: state, park: park, pen: pen)));

  @override
  State<PickerScreen> createState() => _PickerScreenState();
}

class _PickerScreenState extends State<PickerScreen> {
  _Kind _kind = _Kind.all;
  Creature? _chosen;

  Pen get _pen => widget.pen;

  /// Why [c] cannot go in this pen, or null if it can.
  String? _obstacle(Creature c) {
    if (c == _pen.animal) return 'อยู่คอกนี้';
    if (!c.fits(_pen.zone)) return 'ต้องอยู่ในน้ำ';
    final other = widget.park.zoo.penOf(c);
    return other == null ? null : 'อยู่${other.zone.label}';
  }

  late final _animals = () {
    final list = [
      ...widget.state.hybrids,
      for (final s in allSpecies) if (widget.state.hasCaught(s)) Creature.pure(s),
    ];
    final order = {for (final (i, c) in list.indexed) c: (_obstacle(c) == null ? 0 : 1000000) - _pen.heartsFor(c) * 10000 + i};
    return list..sort((a, b) => order[a]!.compareTo(order[b]!));
  }();

  void _place(Creature c) {
    widget.park.zoo.place(_pen, c);
    Navigator.pop(context);
    say(context, '${c.name}เข้าคอกแล้ว');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = [
      for (final c in _animals)
        if (_kind == _Kind.all || (_kind == _Kind.pure) == c.isPure) c,
    ];
    if (_chosen == null || !shown.contains(_chosen)) {
      _chosen = shown.where((c) => _obstacle(c) == null).firstOrNull;
    }
    return Scaffold(
      backgroundColor: wood,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                children: [
                  PixelBox(
                    onTap: () => Navigator.pop(context),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('‹ กลับ', style: text.titleMedium),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('เลือกสัตว์ลงคอก โซน${_pen.zone.label}',
                        style: text.titleMedium!.copyWith(color: Colors.white)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                children: [
                  for (final k in _Kind.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Semantics(
                          button: true,
                          selected: k == _kind,
                          child: PixelBox(
                            onTap: () => setState(() => _kind = k),
                            color: k == _kind ? mango : const Color(0xFFD9B98A),
                            border: k == _kind
                                ? goldFrame
                                : const PixelBorder(shine: Color(0xFFE8CFA6), shade: Color(0xFFB99463)),
                            child: Center(
                              child: FittedBox(
                                  child: Text(k.label,
                                      style: const TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w700))),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ColoredBox(
                color: const Color(0xFF553424),
                child: shown.isEmpty
                    ? Center(
                        child: Text('ยังไม่มีลูกผสม ลองไปหน้ารวมร่าง',
                            style: text.bodyMedium!.copyWith(color: Colors.white)))
                    : GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 136,
                            mainAxisExtent: 106 + MediaQuery.textScalerOf(context).scale(26),
                            crossAxisSpacing: 7,
                            mainAxisSpacing: 7),
                        itemCount: shown.length,
                        itemBuilder: (context, i) => _card(shown[i]),
                      ),
              ),
            ),
            if (_chosen case final c?)
              _footer(c)
            else if (shown.isNotEmpty)
              Container(
                width: double.infinity,
                color: paper,
                padding: const EdgeInsets.all(16),
                child: Text('ทุกตัวมีคอกอยู่แล้ว ไปจับเพิ่มหรือรวมร่างตัวใหม่ก่อน',
                    textAlign: TextAlign.center, style: text.bodyMedium),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(Creature c) {
    final obstacle = _obstacle(c), chosen = c == _chosen, small = Theme.of(context).textTheme.bodySmall!;
    return PixelBox(
      onTap: obstacle == null ? () => setState(() => _chosen = c) : null,
      color: obstacle != null ? const Color(0xFFC8AB88) : (chosen ? const Color(0xFFFFEEB0) : paper),
      border: obstacle != null
          ? const PixelBorder(shine: Color(0xFFD6BC9C), shade: Color(0xFFAE9070))
          : (chosen ? const PixelBorder(shine: cherry, shade: cherry) : const PixelBorder()),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomCenter,
              child: PixImage.sprite(c, scale: 2.4, opacity: obstacle == null ? 1 : .55),
            ),
          ),
          Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(fontWeight: FontWeight.w700)),
          SizedBox(
            height: 18,
            child: Center(
              child: obstacle == null
                  ? Hearts(_pen.heartsFor(c))
                  : FittedBox(child: Text(obstacle, style: small.copyWith(fontSize: 12, height: 1.2))),
            ),
          ),
          const SizedBox(height: 5),
        ],
      ),
    );
  }

  Widget _footer(Creature c) {
    final text = Theme.of(context).textTheme;
    return Container(
      color: paper,
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(TextSpan(text: c.name, style: text.titleMedium, children: [
            TextSpan(
                text: c.homes.contains(_pen.zone)
                    ? '  ถูกโซน อยู่สบาย'
                    : '  ผิดโซน ชอบ${c.homes.map((z) => z.label).join('หรือ')}',
                style: text.bodySmall!.copyWith(color: quiet)),
          ])),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: () => showAnimalCard(context, c, hearts: _pen.heartsFor(c)), child: const Text('ดูภาพ'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: () => _place(c), child: const Text('วางลง'))),
            ],
          ),
        ],
      ),
    );
  }
}
