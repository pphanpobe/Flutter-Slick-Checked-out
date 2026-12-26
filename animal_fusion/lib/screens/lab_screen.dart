import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../creature.dart';
import '../creature_painter.dart';
import '../game_state.dart';
import '../species.dart';
import '../theme.dart';
import '../widgets.dart';

class LabScreen extends StatefulWidget {
  const LabScreen({super.key, required this.state});

  final GameState state;

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _fusing = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  Creature? _a = Creature.pure(speciesById['lion']!);
  Creature? _b = Creature.pure(speciesById['penguin']!);
  Creature? _result;
  bool _isNew = false;

  @override
  void dispose() {
    _fusing.dispose();
    super.dispose();
  }

  bool get _ready => _a != null && _b != null && _a != _b;

  Future<void> _fuse() async {
    final result = fuse(_a!, _b!);
    setState(() => _result = result);
    try {
      await _fusing.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    setState(() => _isNew = widget.state.addHybrid(result));
  }

  Future<void> _pick(bool first) async {
    final picked = await showModalBottomSheet<Creature>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Picker(state: widget.state),
    );
    if (picked == null || !mounted) return;
    setState(() => first ? _a = picked : _b = picked);
  }

  void _swap() => setState(() {
        final a = _a;
        _a = _b;
        _b = a;
      });

  void _reuse() => setState(() {
        _a = _result;
        _b = null;
        _result = null;
      });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: max(0, box.maxHeight - 40)),
          child: _result == null
              ? _chooser()
              : AnimatedBuilder(
                  animation: _fusing,
                  builder: (context, _) => _fusing.isCompleted ? _reveal() : Center(child: _animation(min(box.maxWidth, 420) - 40)),
                ),
        ),
      ),
    );
  }

  Widget _chooser() {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('เลือกสัตว์มารวมร่าง', textAlign: TextAlign.center, style: text.headlineSmall),
        Text('ตัวแรกให้หัว ตัวที่สองให้ตัว\nสลับที่กันก็ได้สัตว์คนละชนิด', textAlign: TextAlign.center, style: text.bodyMedium),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _slot('หัว', _a, () => _pick(true))),
            IconButton(
              tooltip: 'สลับที่',
              iconSize: 30,
              onPressed: _swap,
              icon: const Icon(Icons.swap_horiz),
            ),
            Expanded(child: _slot('ตัว', _b, () => _pick(false))),
          ],
        ),
        const SizedBox(height: 28),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _ready ? _fuse : null, child: const Text('รวมร่าง'))),
        if (_a != null && _a == _b)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text('ต้องเป็นสัตว์คนละชนิดกัน', style: text.bodyMedium)),
      ],
    );
  }

  Widget _slot(String part, Creature? creature, VoidCallback onTap) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: sprout,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Text(part, style: text.bodySmall),
              AspectRatio(
                aspectRatio: 1,
                child: creature == null ? const Icon(Icons.add_circle_outline, size: 48, color: leaf) : CreatureView(creature),
              ),
              Text(creature?.name ?? 'แตะเพื่อเลือก', maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
            ],
          ),
        ),
      ),
    );
  }

  /// The two parents spiral together, flash, and the hybrid pops out.
  Widget _animation(double side) {
    final t = _fusing.value;
    final merge = Curves.easeInCubic.transform((t / .62).clamp(0, 1));
    final pop = Curves.elasticOut.transform(((t - .68) / .32).clamp(0, 1));
    final glow = t < .62 ? merge : 1 - ((t - .68) / .32).clamp(0.0, 1.0);
    Widget parent(Creature c, double direction) {
      final angle = merge * pi * 3;
      final reach = side * .27 * (1 - merge);
      return Transform.translate(
        offset: Offset(cos(angle), sin(angle)) * reach * direction,
        child: Transform.scale(scale: 1 - merge * .4, child: CreatureView(c, size: side * .46)),
      );
    }

    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: side * (.3 + glow * .65),
            height: side * (.3 + glow * .65),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [mango.withValues(alpha: glow), mango.withValues(alpha: 0)]),
            ),
          ),
          if (t < .66) ...[parent(_a!, -1), parent(_b!, 1)],
          if (t >= .66) Transform.scale(scale: pop, child: CreatureView(_result!, size: side * .8)),
        ],
      ),
    );
  }

  Widget _reveal() {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(_isNew ? 'ได้สัตว์ชนิดใหม่!' : 'เคยเจอตัวนี้แล้ว', style: text.titleMedium),
        CreatureView(_result!, size: 250),
        Text(_result!.name, textAlign: TextAlign.center, style: text.headlineSmall),
        const SizedBox(height: 4),
        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: CreatureFacts(_result!)),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: () => setState(() => _result = null), child: const Text('รวมร่างคู่อื่น'))),
        const SizedBox(height: 4),
        TextButton(onPressed: _reuse, child: const Text('เอาตัวนี้ไปรวมร่างต่อ', style: TextStyle(fontSize: 16))),
      ],
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final choices = [
      for (final s in allSpecies)
        if (state.hasCaught(s)) Creature.pure(s),
      ...state.hybrids.reversed,
    ];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .72,
      child: Column(
        children: [
          Text('เลือกสัตว์', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom),
              gridDelegate: creatureGrid,
              itemCount: choices.length,
              itemBuilder: (context, i) => CreatureTile(creature: choices[i], onTap: () => Navigator.pop(context, choices[i])),
            ),
          ),
        ],
      ),
    );
  }
}
