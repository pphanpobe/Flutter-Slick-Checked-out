import 'package:material_ui/material_ui.dart';

import '../game_state.dart';
import '../music.dart';
import '../theme.dart';
import '../zoo/crowd.dart';
import '../zoo/icons.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/shops.dart';
import '../zoo/team.dart';
import '../zoo/zoo.dart';
import 'pen_screen.dart';
import 'picker_screen.dart';
import 'shop_screen.dart';
import 'staff_screen.dart';
import 'visitor_card.dart';

/// The open zoo: one page per zone, swiped sideways.
class ZooScreen extends StatefulWidget {
  const ZooScreen({super.key, required this.park, required this.state, required this.onCloseDay});

  final Park park;
  final GameState state;

  /// Opens the summary of the day.
  final VoidCallback onCloseDay;

  @override
  State<ZooScreen> createState() => _ZooScreenState();
}

class _ZooScreenState extends State<ZooScreen> {
  late final _pages = PageController(initialPage: _page);
  late int _page = widget.park.shown.value.index;

  Zoo get _zoo => widget.park.zoo;

  @override
  void initState() {
    super.initState();
    widget.park.shown.addListener(_turn);
  }

  /// Turns to the zone that somebody else has chosen.
  void _turn() {
    if (widget.park.shown.value.index != _page) _pages.jumpToPage(widget.park.shown.value.index);
  }

  void _turned(int page) {
    setState(() => _page = page);
    widget.park.shown.value = Zone.values[page];
  }

  @override
  void dispose() {
    widget.park.shown.removeListener(_turn);
    _pages.dispose();
    super.dispose();
  }

  Future<void> _tap(Pen pen) async {
    final animal = pen.animal;
    if (pen.locked) {
      await _offer(pen);
    } else if (animal == null) {
      await PickerScreen.open(context, widget.state, widget.park, pen);
    } else if (await showAnimalCard(context, animal, zoo: _zoo, hearts: () => pen.hearts, action: 'จัดคอก') &&
        mounted) {
      await _tend(pen);
    }
  }

  Future<void> _tend(Pen pen) async {
    final last = await PenScreen.open(context, widget.state, widget.park, pen);
    // Follow an animal that moved to another zone.
    if (last != null && mounted) widget.park.shown.value = last.zone;
  }

  /// Hears what a visitor has to say, looks in on somebody at work or picks up
  /// litter.
  Future<void> _touch(Zone zone, Object touched) async {
    switch (touched) {
      case Visitor visitor:
        final pen = await showVisitorCard(context, visitor, _zoo);
        if (pen != null && mounted) await _tend(pen);
      case Worker(:final person):
        await showStaffCard(context, widget.park, person);
      case Litter piece:
        if (_zoo.pickUp(zone, piece)) widget.park.crowds[zone]!.pops.add(CoinPop(piece.x, piece.y - 6, 1));
    }
  }

  Future<void> _offer(Pen pen) async {
    if (_zoo.coins < pen.price) return say(context, 'ต้องมี ${pen.price} เหรียญ ถึงจะเปิดคอกนี้ได้');
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: paper,
        shape: goldFrame,
        title: Text('เปิดคอกใหม่ในโซน${pen.zone.label}ไหม', style: Theme.of(context).textTheme.titleMedium),
        content: CoinCount(pen.price, size: 20),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('ไว้ก่อน')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('เปิดเลย')),
        ],
      ),
    );
    if (yes ?? false) _zoo.unlock(pen);
  }

  @override
  Widget build(BuildContext context) {
    return ParkTicker(
      park: widget.park,
      child: Column(
        children: [
          ColoredBox(
            color: dusk,
            child: ListenableBuilder(
              listenable: _zoo,
              builder: (context, _) => Column(children: [_Status(_zoo), _zoneTabs()]),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pages,
                  itemCount: Zone.values.length,
                  onPageChanged: _turned,
                  itemBuilder: (context, i) => _ZonePage(widget.park, Zone.values[i],
                      onPen: _tap, onLot: (lot) => ShopScreen.open(context, widget.park, lot), onTouch: _touch),
                ),
                Positioned(right: 0, top: 0, child: _MusicButton(widget.state.music)),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12,
                  child: ListenableBuilder(
                    listenable: _zoo,
                    builder: (context, _) => _zoo.closingTime
                        ? FilledButton(onPressed: widget.onCloseDay, child: const Text('สวนปิดแล้ว ดูผลวันนี้'))
                        : _zoo.isOpen
                            ? const SizedBox.shrink()
                            : Center(
                                child: PixelBox(
                                  child: Text('ประตูเปิด ${Zoo.openHour} โมงเช้า',
                                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                                ),
                              ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _zoneTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
      child: Row(
        children: [
          for (final zone in Zone.values)
            Expanded(
              flex: zone.index == _page ? 5 : 2,
              child: Semantics(
                button: true,
                selected: zone.index == _page,
                label: 'โซน${zone.label}',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => _pages.animateToPage(zone.index,
                      duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                  child: Container(
                    height: 46,
                    color: zone.index == _page ? mango : null,
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          PixImage.zone(zone),
                          if (zone.index == _page) ...[
                            const SizedBox(width: 7),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(zone.label, style: const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700)),
                                Row(
                                  children: [
                                    PixImage.icon(zone == Zone.plaza ? PixIcon.coin : PixIcon.heart,
                                        scale: zone == Zone.plaza ? 1.3 : 1.6),
                                    const SizedBox(width: 4),
                                    Text(
                                        zone == Zone.plaza
                                            ? 'วันนี้ ${withCommas(_zoo.sales)}'
                                            : _zoo.averageHearts(zone)?.toStringAsFixed(1) ?? 'ยังไม่มีสัตว์',
                                        style: const TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MusicButton extends StatelessWidget {
  const _MusicButton(this.music);

  final Music music;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: music,
        builder: (context, _) => Semantics(
          button: true,
          label: music.on ? 'ปิดเพลง' : 'เปิดเพลง',
          excludeSemantics: true,
          onTap: music.toggle,
          // Small enough to leave the name boards free on a small phone, with
          // more room around it for the finger.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: music.toggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 1, 8),
              child: PixelBox(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: PixImage.icon(music.on ? PixIcon.note : PixIcon.noNote),
              ),
            ),
          ),
        ),
      );
}

/// Money, how visitors feel, and the time of day.
class _Status extends StatelessWidget {
  const _Status(this.zoo);

  final Zoo zoo;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontSize: 16, height: 1.3, fontWeight: FontWeight.w700);
    Widget tag(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: PixelBox(child: child));
    return Padding(
      padding: const EdgeInsets.fromLTRB(5, 6, 5, 6),
      child: SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              tag(CoinCount(zoo.coins, size: 16)),
              tag(Row(children: [
                PixImage.icon(PixIcon.heart),
                const SizedBox(width: 6),
                Text(zoo.lovePercent == null ? 'รอคนดู' : 'ชอบ ${zoo.lovePercent}%', style: bold),
              ])),
              tag(Row(children: [
                PixImage.icon(zoo.isDark ? PixIcon.moon : PixIcon.sun),
                const SizedBox(width: 6),
                Text('วันที่ ${zoo.day}', style: bold),
                const SizedBox(width: 8),
                Text(zoo.timeOfDay, semanticsLabel: 'เวลา ${zoo.timeOfDay} น.', style: bold),
              ])),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZonePage extends StatelessWidget {
  const _ZonePage(this.park, this.zone, {required this.onPen, required this.onLot, required this.onTouch});

  final Park park;
  final Zone zone;
  final void Function(Pen) onPen;
  final void Function(Lot) onLot;

  /// Called with the visitor, worker or piece of litter that was tapped.
  final void Function(Zone, Object) onTouch;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fit = PageFit(box.biggest);
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: ZonePainter(park, zone, fit))),
            ListenableBuilder(
              listenable: park.zoo,
              builder: (context, _) => Stack(
                children: [
                  for (final pen in park.zoo.pensIn(zone))
                    Positioned.fromRect(
                      rect: fit.penRect(pen.index),
                      child: _PenSign(pen, fit.scale, () => onPen(pen)),
                    ),
                  if (zone == Zone.plaza)
                    for (final lot in park.zoo.lots)
                      Positioned.fromRect(
                        rect: fit.penRect(lot.index),
                        child: _LotSign(lot, park.zoo, fit.scale, () => onLot(lot)),
                      ),
                ],
              ),
            ),
            // People stand in front of the pens, so they come first.
            GestureDetector(
              onTapUp: (d) {
                if (_at(fit, d.localPosition) case final touched?) onTouch(zone, touched);
              },
              child: CustomPaint(painter: _TouchArea((at) => _at(fit, at) != null)),
            ),
          ],
        );
      },
    );
  }

  Object? _at(PageFit fit, Offset at) {
    final x = at.dx / fit.scale - fit.left, y = at.dy / fit.scale - fit.top;
    final (piece, far) = park.zoo.litterNear(zone, x, y);
    if (far < 5) return piece;
    return park.team.workerAt(zone, x, y) ?? park.crowds[zone]!.visitorAt(x, y) ?? (far < 11 ? piece : null);
  }
}

/// Lets only touches that [hits] accepts through to whoever wraps it.
class _TouchArea extends CustomPainter {
  const _TouchArea(this.hits);

  final bool Function(Offset) hits;

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool hitTest(Offset position) => hits(position);

  @override
  bool shouldRepaint(_TouchArea old) => false;
}

/// What a lot is for or what its shop needs, in letters that grow with the
/// picture. The whole lot is the button.
class _LotSign extends StatelessWidget {
  const _LotSign(this.lot, this.zoo, this.scale, this.onTap);

  final Lot lot;
  final Zoo zoo;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shop = lot.shop, job = shop?.job;
    final need = shop == null
        ? 'สร้างร้าน'
        : lot.isDirty
            ? 'ต้องล้าง'
            : job != null && !zoo.staff.any((p) => p.job == job && p.paid)
                ? 'ต้องจ้างคน'
                : null;
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        button: true,
        label: [shop?.label ?? 'ช่องว่าง', ?need].join(' '),
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: need == null
              ? null
              : Align(
                  alignment: Alignment(0, shop == null ? .45 : .72),
                  child: Container(
                    decoration: BoxDecoration(color: shop == null ? paper : mango, border: Border.all(color: dusk, width: scale)),
                    padding: EdgeInsets.symmetric(horizontal: 4 * scale, vertical: scale * .5),
                    child: Text(need, style: TextStyle(fontSize: 7.5 * scale, height: 1.2, fontWeight: FontWeight.w700)),
                  ),
                ),
        ),
      ),
    );
  }
}

/// The name board of a pen, or what an empty one is for. The whole pen is the
/// button.
class _PenSign extends StatelessWidget {
  const _PenSign(this.pen, this.scale, this.onTap);

  final Pen pen;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final animal = pen.animal;
    // Signs are part of the picture, so they grow with it and not with the
    // system text size.
    TextStyle bold(double size) => TextStyle(fontSize: size * scale, height: 1.2, fontWeight: FontWeight.w700);
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        button: true,
        label: pen.locked
            ? 'เปิดคอกใหม่ ${pen.price} เหรียญ'
            : animal == null
                ? 'คอกว่าง วางสัตว์'
                : '${animal.name} ${pen.hearts} หัวใจ',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: animal == null
              ? Align(
                  alignment: const Alignment(0, .62),
                  child: Container(
                    decoration: BoxDecoration(color: paper, border: Border.all(color: dusk, width: scale)),
                    padding: EdgeInsets.symmetric(horizontal: 4 * scale, vertical: scale * .5),
                    child: pen.locked
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PixImage.icon(PixIcon.coin, scale: scale * .8),
                              SizedBox(width: 2 * scale),
                              Text('${pen.price}', style: bold(7.5)),
                            ],
                          )
                        : Text('วางสัตว์', style: bold(7.5)),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 13 * scale,
                    decoration: BoxDecoration(color: paper, border: Border.all(color: dusk, width: scale)),
                    padding: EdgeInsets.symmetric(horizontal: 3 * scale),
                    child: Row(
                      children: [
                        Expanded(child: Text(animal.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: bold(7))),
                        PixImage.icon(pen.hearts > 2 ? PixIcon.heart : PixIcon.broken, scale: scale),
                        SizedBox(width: 2 * scale),
                        Text('${pen.hearts}', style: bold(7.5)),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
