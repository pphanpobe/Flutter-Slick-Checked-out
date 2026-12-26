import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/zoo.dart';
import 'picker_screen.dart';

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

  void _decorate(Decor item) {
    if (!_zoo.decorate(_pen, item)) say(context, 'เหรียญยังไม่พอ');
  }

  Future<void> _change() => PickerScreen.open(context, widget.state, widget.park, _pen);

  @override
  Widget build(BuildContext context) {
    return PopScope<Pen>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _pen);
      },
      child: Scaffold(
        backgroundColor: dusk,
        body: SafeArea(
          child: ParkTicker(
            park: widget.park,
            child: ListenableBuilder(
              listenable: _zoo,
              builder: (context, _) => Column(
                children: [
                  Expanded(flex: 9, child: _view()),
                  const SizedBox(height: 3),
                  Expanded(flex: 11, child: ColoredBox(color: paper, child: _controls(context))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The pen in the zoo, seen from closer by.
  Widget _view() {
    return LayoutBuilder(
      builder: (context, box) {
        // The pen, its fence and the path in front of it.
        final seen = const PageFit.closeUp(1).penRect(_pen.index).inflate(8).translate(0, 6);
        final fit = PageFit.closeUp(min(box.maxWidth / seen.width, box.maxHeight / (seen.height + 24)));
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxWidth: double.infinity,
                maxHeight: double.infinity,
                alignment: Alignment.topLeft,
                child: Transform.translate(
                  offset: box.biggest.center(Offset.zero) - seen.center * fit.scale,
                  child: CustomPaint(size: fit.size, painter: ZonePainter(widget.park, _pen.zone, fit)),
                ),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              top: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PixelBox(
                    onTap: () => Navigator.pop(context, _pen),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('‹ สวน', style: Theme.of(context).textTheme.titleMedium),
                  ),
                  PixelBox(child: CoinCount(_zoo.coins)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _controls(BuildContext context) {
    final text = Theme.of(context).textTheme, animal = _pen.animal;
    Widget heading(String title, String hint) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 5),
          child: Text.rich(TextSpan(
              text: title, style: text.titleMedium, children: [TextSpan(text: '  $hint', style: text.bodySmall!.copyWith(color: quiet))])),
        );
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
          for (final r in _pen.reasonsFor(animal))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(width: 26, child: Align(alignment: Alignment.centerLeft, child: PixImage.icon(r.met ? PixIcon.yes : PixIcon.no, scale: 1.8))),
                  Expanded(
                      child: Text(r.text, style: text.bodyMedium!.copyWith(color: r.met ? dusk : const Color(0xFFA02A49)))),
                  Text(r.met ? '+${r.hearts}' : '0',
                      style: text.titleMedium!.copyWith(color: r.met ? const Color(0xFF2F7A42) : quiet)),
                ],
              ),
            ),
          heading('โซน${_pen.zone.label}', 'แตะภาพเพื่อย้ายโซน'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final z in Zone.values)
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
        heading('ของแต่ง', 'ชิ้นละ $decorPrice เหรียญ'),
        Row(
          children: [
            for (final d in Decor.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Semantics(
                    button: true,
                    selected: _pen.decor.contains(d),
                    child: PixelBox(
                      onTap: _pen.decor.contains(d) ? null : () => _decorate(d),
                      color: _pen.decor.contains(d) ? meadow : paper,
                      border: _pen.decor.contains(d)
                          ? const PixelBorder(shine: Color(0xFFF1FFE6), shade: Color(0xFF9FD28A))
                          : const PixelBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            PixImage.icon(_pen.decor.contains(d) ? PixIcon.yes : PixIcon.coin, scale: 1.5),
                            const SizedBox(width: 6),
                            Text(d.label, style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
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
