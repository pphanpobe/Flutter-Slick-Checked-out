import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/opinions.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/traits.dart';
import '../zoo/zoo.dart';
import 'picker_screen.dart';
import 'plot_view.dart';

/// Looking after one pen: why it scores what it does and what to change.
class PenScreen extends StatefulWidget {
  const PenScreen({super.key, required this.park, required this.state, required this.pen});

  final Park park;
  final GameState state;
  final Pen pen;

  /// Completes with the pen that was on screen last.
  static Future<Pen?> open(BuildContext context, GameState state, Park park, Pen pen) => Navigator.of(context)
      .push(MaterialPageRoute<Pen>(builder: (_) => PenScreen(park: park, state: state, pen: pen)));

  @override
  State<PenScreen> createState() => _PenScreenState();
}

class _PenScreenState extends State<PenScreen> {
  late Pen _pen = widget.pen;
  bool _decorating = false;

  Zoo get _zoo => widget.park.zoo;

  void _move(Zone zone) {
    final animal = _pen.animal;
    if (animal == null || zone == _pen.zone) return;
    if (!animal.fits(zone)) return say(context, '${animal.name}ต้องอยู่ในน้ำ');
    final to = _zoo.move(_pen, zone);
    if (to == null) return say(context, 'โซน${zone.label}ไม่มีคอกว่าง');
    setState(() => _pen = to);
    say(context, 'ย้ายไปโซน${zone.label}แล้ว');
  }

  void _decorate(bool on) => setState(() => _decorating = on);

  void _back() => _decorating ? _decorate(false) : Navigator.pop(context, _pen);

  Future<void> _change() => PickerScreen.open(context, widget.state, widget.park, _pen);

  @override
  Widget build(BuildContext context) {
    return PopScope<Pen>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: PlotPage(
        park: widget.park,
        plot: _pen,
        back: _decorating ? '‹ ยกเลิก' : '‹ สวน',
        onBack: _back,
        child: _decorating
            ? DecorPanel(
                zoo: _zoo,
                plot: _pen,
                onDone: () => _decorate(false),
                hint: _pen.animal == null ? '' : ' (หัวใจ = ชอบ)',
                suits: _pen.animal?.likes)
            : ListenableBuilder(listenable: _zoo, builder: (context, _) => _controls(context)),
      ),
    );
  }

  Widget _controls(BuildContext context) {
    final text = Theme.of(context).textTheme, animal = _pen.animal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      children: [
        if (animal == null) ...[
          Text('คอกว่าง', style: text.headlineSmall),
          Text('เลือกสัตว์ที่ชอบโซน${_pen.zone.label} คนจะให้หัวใจเยอะ', style: text.bodyMedium),
        ] else ...[
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [Text(animal.name, style: text.headlineSmall), Hearts(_pen.hearts, scale: 3)],
          ),
          const SizedBox(height: 4),
          for (final o in _pen.opinionsOn(animal)..sort((a, b) => a.points.compareTo(b.points)))
            OpinionRow(o, showPoints: true),
          if (_pen.hearts < 5)
            for (final hint in _pen.hintsFor(animal))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 30, height: 23, child: Center(child: PixImage.icon(PixIcon.plus, scale: 1.6))),
                    const SizedBox(width: 6),
                    Expanded(child: Text(hint, style: text.bodyMedium!.copyWith(color: quiet))),
                  ],
                ),
              ),
          Heading('โซน${_pen.zone.label}', 'แตะภาพเพื่อย้ายโซน'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final z in Zone.habitats)
                Flexible(
                  child: Semantics(
                    button: true,
                    selected: z == _pen.zone,
                    label: 'ย้ายไปโซน${z.label}',
                    child: InkWell(
                      onTap: () => _move(z),
                      child: Container(
                        decoration: BoxDecoration(
                            border: Border.all(color: z == _pen.zone ? mango : paper, width: 4)),
                        child: Container(
                            decoration: BoxDecoration(border: Border.all(color: dusk, width: 2)),
                            child: AspectRatio(aspectRatio: 1, child: FittedBox(child: PixImage.zone(z)))),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const Heading('ของแต่ง', 'แตะเพื่อเลือก ใส่ได้ $maxDecor อย่าง'),
        DecorSlots(_pen, label: 'แต่งคอก', onTap: () => _decorate(true)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: FilledButton(onPressed: _change, child: Text(animal == null ? 'เลือกสัตว์' : 'เปลี่ยนสัตว์'))),
            if (animal != null) ...[
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton(onPressed: () => _zoo.remove(_pen), child: const Text('เอาออก'))),
            ],
          ],
        ),
      ],
    );
  }
}
