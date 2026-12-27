import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/zoo.dart';

/// Looking after one plot: seen from closer by, with what can be done about it
/// underneath.
class PlotPage extends StatelessWidget {
  const PlotPage({super.key, required this.park, required this.plot, required this.back, required this.onBack, required this.child});

  final Park park;
  final Plot plot;

  /// Words on the button that leads back.
  final String back;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: dusk,
        body: SafeArea(
          child: ParkTicker(
            park: park,
            child: Column(
              children: [
                Expanded(flex: 9, child: _view()),
                const SizedBox(height: 3),
                Expanded(flex: 11, child: ColoredBox(color: paper, child: child)),
              ],
            ),
          ),
        ),
      );

  Widget _view() => LayoutBuilder(
        builder: (context, box) {
          // The pen, its fence and the path in front of it.
          final seen = const PageFit.closeUp(1).penRect(plot.index).inflate(8).translate(0, 6);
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
                    child: CustomPaint(size: fit.size, painter: ZonePainter(park, plot.zone, fit)),
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                top: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    PixelBox(
                      onTap: onBack,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(back, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Flexible(
                      child: PixelBox(
                        child: FittedBox(
                          child: ListenableBuilder(listenable: park.zoo, builder: (_, _) => CoinCount(park.zoo.coins)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
}

const redInk = Color(0xFFA02A49);

/// A title with a hint after it.
class Heading extends StatelessWidget {
  const Heading(this.title, [this.hint = '']) : super(key: null);

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 5),
      child: Text.rich(TextSpan(
          text: title, style: text.titleMedium, children: [TextSpan(text: '  $hint', style: text.bodySmall!.copyWith(color: quiet))])),
    );
  }
}

/// The decorations of [plot], a tap on which lets the player change them.
class DecorSlots extends StatelessWidget {
  const DecorSlots(this.plot, {super.key, required this.label, required this.onTap});

  final Plot plot;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: Row(
          children: [
            for (var i = 0; i < plot.room; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: PixelBox(
                    onTap: onTap,
                    padding: const EdgeInsets.all(4),
                    child: SizedBox(
                      height: 62,
                      child: Center(
                        child: plot.decor.length > i
                            ? PixImage.decor(plot.zone, plot.decor.elementAt(i))
                            : PixImage.icon(PixIcon.plus),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Lets the player try decorations on [plot], undo, and pay in the end.
class DecorPanel extends StatefulWidget {
  const DecorPanel({super.key, required this.zoo, required this.plot, required this.onDone, this.hint = '', this.suits});

  final Zoo zoo;
  final Plot plot;

  /// Called once the decorations have been paid for.
  final VoidCallback onDone;
  final String hint;

  /// Whether a decoration is marked with a heart.
  final bool Function(Decor)? suits;

  @override
  State<DecorPanel> createState() => _DecorPanelState();
}

class _DecorPanelState extends State<DecorPanel> {
  /// Choices to go back to, oldest first.
  final _steps = <Set<Decor>>[];

  /// Why the last tap did nothing.
  String? _refusal;

  Plot get _plot => widget.plot;

  @override
  void initState() {
    super.initState();
    _plot.trial = {..._plot.decor};
  }

  @override
  void dispose() {
    _plot.trial = null;
    super.dispose();
  }

  /// Shows [items] on the plot without paying for them yet.
  void _try(Set<Decor> items) => setState(() {
        _plot.trial = items;
        _refusal = null;
      });

  void _toggle(Decor item) {
    final now = _plot.shownDecor;
    if (!now.contains(item) && now.length == _plot.room) {
      return setState(() => _refusal = 'เต็มแล้ว เอาออกก่อน 1 อย่าง');
    }
    _steps.add(now);
    _try(now.contains(item) ? ({...now}..remove(item)) : {...now, item});
  }

  void _buy() {
    final zoo = widget.zoo, items = _plot.shownDecor, missing = zoo.priceOf(_plot, items) - zoo.coins;
    if (!zoo.decorate(_plot, items)) return setState(() => _refusal = 'เหรียญไม่พอ ขาดอีก $missing เหรียญ');
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, items = _plot.shownDecor, price = widget.zoo.priceOf(_plot, items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text.rich(TextSpan(text: 'เลือกแล้ว ${items.length}/${_plot.room}', style: text.titleMedium, children: [
            if (_refusal case final refusal?)
              TextSpan(text: '  $refusal', style: text.bodyMedium!.copyWith(color: redInk, fontWeight: FontWeight.w700))
            else
              TextSpan(
                  text: _plot.decor.difference(items).isNotEmpty
                      ? '  ของที่เอาออกไม่ได้เงินคืน'
                      : '  ชิ้นละ $decorPrice เหรียญ${widget.hint}',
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
            children: [for (final d in Decor.values) _tile(d, items.contains(d))],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _steps.isEmpty ? null : () => _try(_steps.removeLast()),
                  child: FittedBox(
                    child: Row(children: [
                      Opacity(opacity: _steps.isEmpty ? .35 : 1, child: PixImage.icon(PixIcon.undo)),
                      const SizedBox(width: 8),
                      const Text('ย้อน'),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: PriceButton('ตกลง', price, onPressed: _buy)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(Decor d, bool chosen) => ChoiceTile(
        chosen: chosen,
        onTap: () => _toggle(d),
        picture: PixImage.decor(_plot.zone, d),
        label: d.labelIn(_plot.zone),
        corner: widget.suits?.call(d) ?? false
            ? Semantics(label: 'สัตว์ชอบ', child: PixImage.icon(PixIcon.heart, scale: 1.8))
            : null,
      );
}

/// A button with a price on it, unless it is free.
class PriceButton extends StatelessWidget {
  const PriceButton(this.label, this.price, {super.key, required this.onPressed});

  final String label;
  final int price;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onPressed,
        child: FittedBox(
          child: Row(children: [
            Text(label),
            if (price > 0) ...[const SizedBox(width: 10), CoinCount(price)],
          ]),
        ),
      );
}

/// Something to choose from a grid.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({super.key, required this.chosen, required this.onTap, required this.picture, required this.label, this.below, this.corner});

  final bool chosen;
  final VoidCallback? onTap;
  final Widget picture;
  final String label;
  final Widget? below;

  /// Shown at the top left.
  final Widget? corner;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: chosen,
        child: PixelBox(
          onTap: onTap,
          color: chosen ? meadow : paper,
          border: chosen ? const PixelBorder(shine: Color(0xFFF1FFE6), shade: Color(0xFF9FD28A)) : const PixelBorder(),
          padding: EdgeInsets.zero,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: picture)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, style: const TextStyle(fontSize: 13, height: 1.75, fontWeight: FontWeight.w700)),
                  ),
                  ?below,
                  const SizedBox(height: 3),
                ],
              ),
              if (chosen) Positioned(right: 3, top: 3, child: PixImage.icon(PixIcon.yes, scale: 1.8)),
              if (corner case final corner?) Positioned(left: 3, top: 3, child: corner),
            ],
          ),
        ),
      );
}
