import 'dart:math';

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

  /// Choices of decoration to go back to, oldest first, or null when the
  /// player is not decorating.
  List<Set<Decor>>? _steps;

  /// Why the last tap while decorating did nothing.
  String? _refusal;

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

  /// Shows [items] in the pen without paying for them yet.
  void _try(Set<Decor>? items) => setState(() {
        _pen.trial = items;
        _refusal = null;
      });

  void _startDecorating() {
    _steps = [];
    _try({..._pen.decor});
  }

  void _stopDecorating() {
    _steps = null;
    _try(null);
  }

  void _toggle(Decor item) {
    final now = _pen.shownDecor;
    if (!now.contains(item) && now.length == maxDecor) {
      return setState(() => _refusal = 'เต็มแล้ว เอาออกก่อน 1 อย่าง');
    }
    _steps!.add(now);
    _try(now.contains(item) ? ({...now}..remove(item)) : {...now, item});
  }

  void _buy() {
    final items = _pen.shownDecor, missing = _zoo.priceOf(_pen, items) - _zoo.coins;
    if (!_zoo.decorate(_pen, items)) return setState(() => _refusal = 'เหรียญไม่พอ ขาดอีก $missing เหรียญ');
    _stopDecorating();
  }

  @override
  void dispose() {
    _pen.trial = null;
    super.dispose();
  }

  void _back() => _steps == null ? Navigator.pop(context, _pen) : _stopDecorating();

  Future<void> _change() => PickerScreen.open(context, widget.state, widget.park, _pen);

  @override
  Widget build(BuildContext context) {
    return PopScope<Pen>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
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
                  Expanded(
                    flex: 11,
                    child: ColoredBox(color: paper, child: _steps == null ? _controls(context) : _decorating(context)),
                  ),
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
                    onTap: _back,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(_steps == null ? '‹ สวน' : '‹ ยกเลิก', style: Theme.of(context).textTheme.titleMedium),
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
        heading('ของแต่ง', 'แตะเพื่อเลือก ใส่ได้ $maxDecor อย่าง'),
        Semantics(
          button: true,
          label: 'แต่งคอก',
          onTap: _startDecorating,
          excludeSemantics: true,
          child: Row(
            children: [
              for (var i = 0; i < maxDecor; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: PixelBox(
                      onTap: _startDecorating,
                      padding: const EdgeInsets.all(4),
                      child: SizedBox(
                        height: 62,
                        child: Center(
                          child: _pen.decor.length > i
                              ? PixImage.decor(_pen.zone, _pen.decor.elementAt(i))
                              : PixImage.icon(PixIcon.plus),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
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

  Widget _decorating(BuildContext context) {
    final text = Theme.of(context).textTheme, items = _pen.shownDecor, price = _zoo.priceOf(_pen, items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text.rich(TextSpan(text: 'เลือกแล้ว ${items.length}/$maxDecor', style: text.titleMedium, children: [
            if (_refusal case final refusal?)
              TextSpan(text: '  $refusal', style: text.bodyMedium!.copyWith(color: const Color(0xFFA02A49), fontWeight: FontWeight.w700))
            else
              TextSpan(
                  text: _pen.decor.difference(items).isNotEmpty
                      ? '  ของที่เอาออกไม่ได้เงินคืน'
                      : '  ชิ้นละ $decorPrice เหรียญ${_pen.animal == null ? '' : ' (หัวใจ = ชอบ)'}',
                  style: text.bodySmall!.copyWith(color: quiet)),
          ])),
        ),
        Expanded(
          child: GridView(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 104,
                mainAxisExtent: 74 + MediaQuery.textScalerOf(context).scale(26),
                crossAxisSpacing: 5,
                mainAxisSpacing: 5),
            children: [for (final d in Decor.values) _decorTile(d, items.contains(d))],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _steps!.isEmpty ? null : () => _try(_steps!.removeLast()),
                  child: FittedBox(
                    child: Row(children: [
                      Opacity(opacity: _steps!.isEmpty ? .35 : 1, child: PixImage.icon(PixIcon.undo)),
                      const SizedBox(width: 8),
                      const Text('ย้อน'),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _buy,
                  child: FittedBox(
                    child: Row(children: [
                      const Text('ตกลง'),
                      if (price > 0) ...[const SizedBox(width: 10), CoinCount(price)],
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _decorTile(Decor d, bool chosen) => Semantics(
        button: true,
        selected: chosen,
        child: PixelBox(
          onTap: () => _toggle(d),
          color: chosen ? meadow : paper,
          border: chosen ? const PixelBorder(shine: Color(0xFFF1FFE6), shade: Color(0xFF9FD28A)) : const PixelBorder(),
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: PixImage.decor(_pen.zone, d))),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(d.labelIn(_pen.zone),
                        style: const TextStyle(fontSize: 13, height: 1.75, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 3),
                ],
              ),
              if (chosen) Positioned(right: 3, top: 3, child: PixImage.icon(PixIcon.yes, scale: 1.8)),
              if (_pen.animal?.likes(d) ?? false)
                Positioned(
                    left: 3,
                    top: 3,
                    child: Semantics(label: 'สัตว์ชอบ', child: PixImage.icon(PixIcon.heart, scale: 1.8))),
            ],
          ),
        ),
      );
}
