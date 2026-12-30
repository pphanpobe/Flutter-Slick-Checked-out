import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../game_state.dart';
import '../globe/globe.dart';
import '../globe/places.dart';
import '../globe/signs.dart';
import '../host/host.dart';
import '../species.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/sprites.dart';
import 'catch_screen.dart';

const _bold = TextStyle(height: 1.2, fontWeight: FontWeight.w700, color: dusk);

/// A globe to spin and zoom, with every species standing in its country.
class GlobeScreen extends StatefulWidget {
  const GlobeScreen({super.key, required this.state});

  final GameState state;

  @override
  State<GlobeScreen> createState() => GlobeScreenState();
}

class GlobeScreenState extends State<GlobeScreen> with SingleTickerProviderStateMixin {
  static const _start = Camera(14, 96, 1);
  static const _flight = .75;

  late final Ticker _ticker = createTicker(_tick);
  WorldMap? _world;
  GlobePainter? _painter;
  ui.Image? _image;
  Size _size = Size.zero;

  /// Screen points per globe pixel.
  double _scale = 2;

  /// Where the player looks, and the view that is painted and has signs. The
  /// second follows a moment later.
  Camera _camera = _start;
  Camera _shown = _start;
  int _focus = 0;
  bool _painting = false;
  bool _stale = true;

  ({Camera from, Camera to, double done})? _flying;
  Offset _coasting = Offset.zero;
  double _pinch = 1;
  Duration _last = Duration.zero;
  final _beat = ValueNotifier(0);
  final _sizes = <(String, SignStyle), Size>{};
  final _widths = <(String, double), double>{};

  /// The view the globe is at or on its way to.
  Camera get target => _flying?.to ?? _camera;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The other tabs are built at the start as well; load the map only once
    // this one is opened.
    if (_ticker.isActive || !TickerMode.valuesOf(context).enabled) return;
    _ticker.start();
    _loadMap();
  }

  Future<void> _loadMap() async {
    _world = WorldMap(await readMap('land'), await readMap('terrain'));
    if (mounted) _resize();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _beat.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _resize() {
    final world = _world;
    if (world == null || _size.isEmpty) return;
    final width = (_size.width / _scale).ceil(), height = (_size.height / _scale).ceil();
    if (_painter?.width != width || _painter?.height != height) _painter = GlobePainter(world, width, height);
    _stale = true;
    _paint();
  }

  void _paint() {
    final painter = _painter;
    if (painter == null || _painting || !_stale) return;
    _stale = false;
    _painting = true;
    final camera = _camera, focus = _focus;
    painter.paint(camera, focus: focus);
    ui.decodeImageFromPixels(
        painter.pixels.buffer.asUint8List(), painter.width, painter.height, ui.PixelFormat.rgba8888, (image) {
      _painting = false;
      if (!mounted) return image.dispose();
      setState(() {
        _image?.dispose();
        _image = image;
        _shown = camera;
      });
    });
  }

  void _look(Camera camera) {
    _camera = camera;
    _stale = true;
  }

  void _tick(Duration now) {
    final dt = min((now - _last).inMicroseconds / 1e6, .05);
    _last = now;
    if (_flying case (:final from, :final to, :final done)) {
      final t = min(1.0, done + dt / _flight);
      _look(t == 1 ? to : from.towards(to, Curves.easeInOutCubic.transform(t)));
      _flying = t == 1 ? null : (from: from, to: to, done: t);
    } else if (_coasting != Offset.zero) {
      _look(_camera.dragged(_coasting.dx * dt, _coasting.dy * dt));
      _coasting *= exp(-5 * dt);
      if (_coasting.distance < 3) _coasting = Offset.zero;
    }
    _paint();
    _beat.value = now.inMilliseconds ~/ 260;
  }

  void _go(Camera to) {
    _coasting = Offset.zero;
    if (MediaQuery.disableAnimationsOf(context)) {
      _flying = null;
      _look(to);
    } else {
      _flying = (from: _camera, to: to.copyWith(), done: 0);
    }
  }

  void _zoom(double by) => _go(target.copyWith(zoom: target.zoom * by));

  void _dragStart(ScaleStartDetails _) {
    _flying = null;
    _coasting = Offset.zero;
    _pinch = 1;
  }

  void _drag(ScaleUpdateDetails d) {
    final moved = _camera.dragged(d.focalPointDelta.dx / _scale, d.focalPointDelta.dy / _scale);
    _look(moved.copyWith(zoom: moved.zoom * d.scale / _pinch));
    _pinch = d.scale;
  }

  void _dragEnd(ScaleEndDetails d) {
    if (d.pointerCount == 0) _coasting = d.velocity.pixelsPerSecond / _scale;
  }

  /// Tapping bare ground zooms in there.
  void _tapGround(TapUpDetails d) {
    final at = (d.localPosition - _size.center(Offset.zero)) / _scale;
    final place = _shown.placeAt(at.dx, at.dy);
    if (place != null) _go(_shown.copyWith(lat: place.$1, lon: place.$2, zoom: _shown.zoom * 1.7));
  }

  Future<void> _meet(Species s) async {
    final country = homes[s.id]!.country, state = widget.state, known = state.hasCaught(s);
    final go = await showAnimalCard(context, Creature.pure(s),
        zoo: known ? state.zoo : null,
        note: known ? 'อยู่ที่${country.label} จับแล้ว' : 'อยู่ที่${country.label}', action: known ? null : 'ไปจับ');
    if (!go || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CatchScreen(animal: s, state: state)));
    if (!mounted || !state.hasCaught(s)) return;
    final place = countryPlaces.firstWhere((p) => p.species.contains(s));
    say(context, 'จับ${s.name}ได้แล้ว ${place.name} ${_count(place)}');
  }

  int _caught(Place p) => p.species.where(widget.state.hasCaught).length;

  String _count(Place p) => '${_caught(p)}/${p.species.length}';

  double _width(String text, double size) => _widths[(text, size)] ??= () {
        final painter = TextPainter(
            text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(_bold.copyWith(fontSize: size))),
            textDirection: TextDirection.ltr,
            maxLines: 1)
          ..layout();
        final width = painter.width;
        painter.dispose();
        return width;
      }();

  Size _measure(Place p, SignStyle style) => _sizes[(p.name, style)] ??= () {
        final count = '${p.species.length}/${p.species.length}';
        return switch (style) {
          SignStyle.full =>
            Size(max(max(_width(p.name, 14), _width(count, 17) + 50) + 20, min(3, p.species.length) * 30 + 10), 35 + 52),
          SignStyle.brief => Size(_width(count, 15) + 18, 30),
          SignStyle.dot => const Size.square(18),
          SignStyle.title => Size(max(_width(p.name, 19), _width(count, 17)) + 8, 48),
        };
      }();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (_size != box.biggest) {
        _size = box.biggest;
        _scale = min(_size.width / 192, _size.height / 200);
        // Not while building: the finished picture calls setState.
        SchedulerBinding.instance.addPostFrameCallback((_) => mounted ? _resize() : null);
      }
      final layout = GlobeLayout(_shown, _size, _scale,
          measure: _measure,
          nameWidth: (s) => _width(s.name, 14) + (widget.state.hasCaught(s) ? 38 : 16),
          taken: [const Rect.fromLTRB(0, 0, 190, 62), Rect.fromLTRB(_size.width - 66, _size.height - 128, _size.width, _size.height)],
          hereBar: Rect.fromLTRB(0, 62, _size.width, 118));
      if (_focus != (layout.here?.mapNumber ?? 0)) {
        _focus = layout.here?.mapNumber ?? 0;
        _stale = true;
      }
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Semantics(
              label: 'ลูกโลก ลากเพื่อหมุน ถ่างนิ้วเพื่อซูม',
              child: Listener(
                onPointerSignal: (e) {
                  if (e is PointerScrollEvent) _zoom(exp(-e.scrollDelta.dy / 300));
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: _dragStart,
                  onScaleUpdate: _drag,
                  onScaleEnd: _dragEnd,
                  onTapUp: _tapGround,
                  child: ColoredBox(
                    color: const Color(0xFF241F4D),
                    child: MediaQuery.withNoTextScaling(
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            child: RawImage(
                                image: _image,
                                width: _image == null ? 0 : _image!.width * _scale,
                                height: _image == null ? 0 : _image!.height * _scale,
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.none),
                          ),
                          for (final s in layout.signs)
                            Positioned.fromRect(
                              key: ValueKey(s.place),
                              // A dot is too small for a finger.
                              rect: s.style == SignStyle.dot ? s.rect.inflate(11) : s.rect,
                              child: _Sign(s.place, s.style, widget.state, _count(s.place), () => _go(s.place.view)),
                            ),
                          for (final a in layout.animals)
                            Positioned(
                              key: ValueKey(a.species.id),
                              left: a.foot.dx - spriteWidth,
                              top: a.foot.dy - 2 * spriteHeight + 4,
                              child: _Animal(a.species, widget.state.hasCaught(a.species), _beat, () => _meet(a.species)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: _controls(layout.here)),
        ],
      );
    });
  }

  Widget _controls(Place? here) {
    Widget tag(Widget child, {Color color = paper, VoidCallback? onTap}) => PixelBox(
          onTap: onTap,
          color: color,
          border: color == paper ? const PixelBorder() : goldFrame,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: child,
        );
    Widget button(String sign, String label, double by) => Semantics(
          label: label,
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: 48,
            child: PixelBox(
                onTap: () => _zoom(by),
                padding: EdgeInsets.zero,
                child: Center(child: Text(sign, style: _bold.copyWith(fontSize: 25, height: 1.1)))),
          ),
        );
    return Stack(
      children: [
        Positioned(
          left: 12,
          top: 12,
          child: tag(Row(
            children: [
              PixImage.icon(PixIcon.paw),
              const SizedBox(width: 8),
              Text('จับแล้ว ${widget.state.caught.length}/${allSpecies.length}', style: _bold.copyWith(fontSize: 16)),
            ],
          )),
        ),
        if (here != null)
          Positioned(
            left: 12,
            right: 12,
            top: 66,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  tag(Text('‹ ${here.parent?.name ?? 'ทั้งโลก'}', style: _bold.copyWith(fontSize: 16)),
                      onTap: () => _go(here.parent?.view ?? _start.copyWith(lon: target.lon))),
                  const SizedBox(width: 8),
                  tag(Text('${here.name} ${_count(here)}', style: _bold.copyWith(fontSize: 16)), color: mango),
                ],
              ),
            ),
          ),
        if (here == null)
          Positioned(
            left: 16,
            right: 76,
            bottom: 16,
            child: IgnorePointer(
              child: Text('แตะป้ายหรือถ่างนิ้วเพื่อซูมเข้าไป',
                  style: _bold.copyWith(fontSize: 14, height: 1.4, color: Colors.white)),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 14,
          child: Column(
            children: [button('+', 'ซูมเข้า', 1.8), const SizedBox(height: 10), button('−', 'ซูมออก', .55)],
          ),
        ),
      ],
    );
  }
}

/// A sign for a place: some of its animals, uncaught ones as dark shapes, and
/// how many of them are caught.
class _Sign extends StatelessWidget {
  const _Sign(this.place, this.style, this.state, this.count, this.onTap);

  final Place place;
  final SignStyle style;
  final GameState state;
  final String count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final species = place.species, caught = species.where(state.hasCaught).length, full = caught == species.length;
    final board = ShapeDecoration(
        color: full ? const Color(0xFFFFE48A) : paper, shape: full ? goldFrame : const PixelBorder());
    final sign = switch (style) {
      SignStyle.full => Column(
          children: [
            SizedBox(
              height: 35,
              child: OverflowBox(
                maxWidth: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final s in [...species.where(state.hasCaught), ...species.where((s) => !state.hasCaught(s))].take(3))
                      SizedBox(
                        width: 30,
                        height: 35,
                        child: OverflowBox(
                          maxWidth: spriteWidth + 0.0,
                          maxHeight: spriteHeight + 0.0,
                          alignment: Alignment.bottomCenter,
                          child: PixImage.sprite(Creature.pure(s), scale: 1, tint: state.hasCaught(s) ? null : dusk),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              height: 52,
              width: double.infinity,
              decoration: board,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(place.name, maxLines: 1, softWrap: false, style: _bold.copyWith(fontSize: 14)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(count, style: _bold.copyWith(fontSize: 17)),
                      const SizedBox(width: 6),
                      SizedBox(
                          width: 44, child: PixelBar(caught / species.length, color: full ? const Color(0xFF4FAE62) : cherry, height: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      SignStyle.brief =>
        DecoratedBox(decoration: board, child: Center(child: Text(count, maxLines: 1, softWrap: false, style: _bold.copyWith(fontSize: 15)))),
      SignStyle.dot => Center(
          child: Container(
              width: 16, height: 16, decoration: BoxDecoration(color: mango, border: Border.all(color: dusk, width: 3)))),
      SignStyle.title => Column(
          children: [for (final (text, size) in [(place.name, 19.0), (count, 17.0)]) _Outlined(text, _bold.copyWith(fontSize: size))],
        ),
    };
    if (style == SignStyle.title) return IgnorePointer(child: sign);
    return Semantics(
      button: true,
      label: '${place.name} จับแล้ว $caught จาก ${species.length}',
      excludeSemantics: true,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: sign),
    );
  }
}

/// White letters with a dark edge, readable on any ground.
class _Outlined extends StatelessWidget {
  const _Outlined(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: style.copyWith(color: Colors.white, shadows: [
          for (final x in const [-2.0, 0.0, 2.0])
            for (final y in const [-2.0, 0.0, 2.0]) Shadow(color: dusk, offset: Offset(x, y)),
        ]),
      );
}

/// An animal walking on the spot with its name below.
class _Animal extends StatelessWidget {
  const _Animal(this.species, this.caught, this.beat, this.onTap);

  final Species species;
  final bool caught;
  final ValueNotifier<int> beat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: caught ? '${species.name} จับแล้ว' : species.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 2.0 * spriteWidth,
          height: 2.0 * spriteHeight + 24,
          child: Column(
            children: [
              ListenableBuilder(
                listenable: beat,
                builder: (context, _) => PixImage.sprite(Creature.pure(species),
                    frame: const [0, 1, 0, 2][(beat.value + species.id.length) % 4]),
              ),
              SizedBox(
                height: 24,
                child: OverflowBox(
                  maxWidth: double.infinity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                        color: caught ? const Color(0xFFC9EFB4) : paper, border: Border.all(color: dusk, width: 2)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (caught) ...[PixImage.icon(PixIcon.yes, scale: 1.5), const SizedBox(width: 4)],
                        Text(species.name, style: _bold.copyWith(fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
