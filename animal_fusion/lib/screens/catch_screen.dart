import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../creature.dart';
import '../creature_painter.dart';
import '../game_state.dart';
import '../species.dart';
import '../theme.dart';

enum _Phase { aiming, caught, fled }

/// Timing game: stop the marker inside the target to catch the animal.
class CatchScreen extends StatefulWidget {
  const CatchScreen({super.key, required this.region, required this.state, this.random});

  final Region region;
  final GameState state;
  final Random? random;

  @override
  State<CatchScreen> createState() => _CatchScreenState();
}

class _CatchScreenState extends State<CatchScreen> with TickerProviderStateMixin {
  static const _tries = 3;

  late final Random _random = widget.random ?? Random();
  late final AnimationController _marker = AnimationController(vsync: this);
  late final AnimationController _walk = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late Species _animal;
  _Phase _phase = _Phase.aiming;
  int _left = _tries;
  double _zoneStart = 0;
  bool _isNew = false;

  double get _zoneWidth => const {1: .34, 2: .25, 3: .17}[_animal.rarity]!;

  @override
  void initState() {
    super.initState();
    _spawn(null);
  }

  @override
  void dispose() {
    _marker.dispose();
    _walk.dispose();
    super.dispose();
  }

  void _spawn(Species? previous) {
    _animal = widget.state.encounter(widget.region, _random, previous: previous);
    _phase = _Phase.aiming;
    _left = _tries;
    _walk.repeat();
    _aim();
  }

  void _aim() {
    _zoneStart = _random.nextDouble() * (1 - _zoneWidth);
    _marker.duration = Duration(milliseconds: const {1: 1300, 2: 1050, 3: 850}[_animal.rarity]!);
    _marker.repeat(reverse: true);
  }

  void _throw() {
    final at = _marker.value;
    final hit = at >= _zoneStart && at <= _zoneStart + _zoneWidth;
    setState(() {
      if (hit) {
        HapticFeedback.mediumImpact();
        _phase = _Phase.caught;
        _isNew = widget.state.addCaught(_animal);
      } else if (--_left == 0) {
        _phase = _Phase.fled;
      } else {
        HapticFeedback.selectionClick();
        _aim();
      }
      if (_phase != _Phase.aiming) {
        _marker.stop();
        _walk.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final info = regionInfo[widget.region]!;
    return Scaffold(
      backgroundColor: info.sky,
      appBar: AppBar(backgroundColor: Colors.transparent, title: Text(info.name, style: Theme.of(context).textTheme.titleMedium)),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final size = min(box.maxWidth * .62, box.maxHeight * .62);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -60,
                    right: -60,
                    bottom: -40,
                    height: box.maxHeight * .5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: info.ground, borderRadius: const BorderRadius.vertical(top: Radius.elliptical(320, 90))),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _walk,
                    builder: (context, child) {
                      final t = _walk.value * 2 * pi;
                      final roam = _phase == _Phase.aiming ? sin(t) : 0.0;
                      final hop = _phase == _Phase.aiming ? sin(t * 4).abs() * 14 : 0.0;
                      return Positioned(
                        left: (box.maxWidth - size) / 2 * (1 + roam * .8),
                        bottom: box.maxHeight * .16 + hop,
                        child: Transform.flip(flipX: _phase == _Phase.aiming && cos(t) < 0, child: child),
                      );
                    },
                    child: AnimatedOpacity(
                      opacity: _phase == _Phase.fled ? 0 : 1,
                      duration: const Duration(milliseconds: 400),
                      child: CreatureView(Creature.pure(_animal), size: size),
                    ),
                  ),
                ],
              );
            }),
          ),
          Material(
            color: paper,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: SizedBox(width: double.infinity, child: _phase == _Phase.aiming ? _aimPanel() : _resultPanel()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aimPanel() {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('เจอ${_animal.name}!', textAlign: TextAlign.center, style: text.headlineSmall),
        Text('กดจับตอนขีดอยู่ในช่องสีเหลือง เหลือ $_left ครั้ง', textAlign: TextAlign.center, style: text.bodyMedium),
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(height: 24, decoration: BoxDecoration(color: sprout, borderRadius: BorderRadius.circular(12))),
                Positioned(
                  left: _zoneStart * box.maxWidth,
                  width: _zoneWidth * box.maxWidth,
                  height: 24,
                  child: DecoratedBox(decoration: BoxDecoration(color: mango, borderRadius: BorderRadius.circular(12))),
                ),
                AnimatedBuilder(
                  animation: _marker,
                  builder: (context, child) => Positioned(left: _marker.value * box.maxWidth - 4, child: child!),
                  child: Container(width: 8, height: 40, decoration: BoxDecoration(color: leafDark, borderRadius: BorderRadius.circular(4))),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _throw, child: const Text('จับ!'))),
      ],
    );
  }

  Widget _resultPanel() {
    final text = Theme.of(context).textTheme;
    final caught = _phase == _Phase.caught;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(caught ? 'จับ${_animal.name}ได้แล้ว' : '${_animal.name}หนีไปแล้ว', textAlign: TextAlign.center, style: text.headlineSmall),
        const SizedBox(height: 4),
        Text(!caught ? 'ลองหาตัวอื่นในแถวนี้ดู' : _isNew ? _animal.fact : 'มีอยู่ในสมุดแล้ว\n${_animal.fact}',
            textAlign: TextAlign.center, style: text.bodyMedium),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: () => setState(() => _spawn(_animal)), child: const Text('หาตัวต่อไป')),
        ),
      ],
    );
  }
}
