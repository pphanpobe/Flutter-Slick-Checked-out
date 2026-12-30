import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import '../game_state.dart';
import '../music.dart';
import '../saves.dart';
import '../species.dart';
import '../theme.dart';
import '../zoo/icons.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/pixels.dart';
import '../zoo/scenery.dart';
import '../zoo/sprites.dart';
import '../zoo/zoo.dart';
import 'home_shell.dart';
import 'saves_screen.dart';

/// What the game opens with: the gate of the zoo, and which game to play.
class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key, required this.saves, this.warning});

  final Saves saves;

  /// What the player has to know before starting.
  final String? warning;

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((now) => _time.value = (now.inMilliseconds ~/ 50) / 20)..start();

  /// The one played last comes first.
  late List<GameState> _games = widget.saves.openAll();

  @override
  void initState() {
    super.initState();
    _ticker;
    widget.saves.music.place = Song.day;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _play(GameState game) async {
    game.save();
    final route = MaterialPageRoute<void>(builder: (_) => HomeShell(state: game));
    Navigator.push(context, route);
    // The zoo stays alive until it has left the screen.
    await route.completed;
    game.save();
    if (!mounted) return;
    widget.saves.music.place = Song.day;
    setState(() => _games = widget.saves.openAll());
  }

  Future<void> _begin() async {
    final name = await showDialog<String>(context: context, builder: (_) => _NameDialog(widget.saves.freshName));
    if (name != null && mounted) await _play(widget.saves.create(name));
  }

  Future<void> _choose() async {
    final game = await Navigator.push(
        context, MaterialPageRoute<GameState>(builder: (_) => SavesScreen(saves: widget.saves)));
    if (!mounted) return;
    setState(() => _games = widget.saves.openAll());
    if (game != null) await _play(game);
  }

  @override
  Widget build(BuildContext context) {
    final last = _games.firstOrNull;
    return Scaffold(
      backgroundColor: const Color(0xFF8FCE6A),
      body: LayoutBuilder(
        builder: (context, box) {
          final inset = MediaQuery.paddingOf(context), room = inset.deflateSize(box.biggest);
          final scale = min(room.width / 184, room.height / 280);
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _GatePainter(_time, _parade(last), scale, inset.top)),
              SafeArea(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: room.height),
                    child: Column(
                      children: [
                        SizedBox(height: gateSign.top * scale),
                        SizedBox(
                          width: gateSign.width * scale,
                          height: gateSign.height * scale,
                          child: const FittedBox(
                            child: Text('รวมร่างสัตว์โลก', style: TextStyle(height: 1.7, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        SizedBox(height: (_walks.last + 10 - gateSign.top - gateSign.height) * scale),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340), child: _menu(last)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(right: 0, top: inset.top, child: MusicButton(widget.saves.music)),
            ],
          );
        },
      ),
    );
  }

  Widget _menu(GameState? last) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (last == null)
          FilledButton(onPressed: _begin, child: const _Choice(PixIcon.play, 'เริ่มเกมใหม่'))
        else ...[
          FilledButton(
            onPressed: () => _play(last),
            child: _Choice(PixIcon.play, 'เล่นต่อ', '${last.file.name} วันที่ ${last.zoo.day}'),
          ),
          OutlinedButton(onPressed: _begin, child: const _Choice(PixIcon.plus, 'เริ่มเกมใหม่')),
          OutlinedButton(onPressed: _choose, child: _Choice(PixIcon.disk, 'เกมที่เซฟไว้ (${_games.length})')),
        ],
        if (widget.warning case final warning?)
          PixelBox(child: Text(warning, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }

  /// Who walks past the gate: animals out of the zoo of [game].
  static List<Creature> _parade(GameState? game) {
    final own = [
      for (final p in game?.zoo.filled ?? const <Pen>[])
        if (!p.animal!.isSea) p.animal!,
    ];
    return own.isEmpty ? [for (final id in GameState.starters) Creature.pure(speciesById[id]!)] : own;
  }
}

/// Where the animals walk past the gate, as heights in the picture. One more
/// row walks along the lower edge if there is room for it.
const _walks = [gateHeight + 10, gateHeight + 36];

class _GatePainter extends CustomPainter {
  _GatePainter(this.time, this.animals, this.scale, this.top) : super(repaint: Listenable.merge([time, PixCache.instance]));

  final ValueNotifier<double> time;
  final List<Creature> animals;
  final double scale;

  /// Sky above the picture, behind the status bar of the phone.
  final double top;

  static final _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  /// Room for one animal on its walk.
  static const _space = 58;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF6FC3F2));
    canvas
      ..translate(0, top)
      ..scale(scale);
    final width = (size.width / scale).ceil(), height = ((size.height - top) / scale).ceil();
    if (PixCache.instance.image(('gate', width, height), () => paintGate(width, height)) case final gate?) {
      canvas.drawImage(gate, Offset.zero, _paint);
    }
    // As many as fill the way from edge to edge; the others get their turn
    // when one has walked out of the picture.
    final places = (width / _space).ceil() + 1;
    for (final (lane, foot) in [..._walks, if (height > 340) height - 22].indexed) {
      final gone = time.value * (9 + lane * 2) + lane * 31;
      for (var i = 0; i < places; i++) {
        final far = gone + i * _space, lap = far ~/ (places * _space);
        final x = far % (places * _space) - spriteWidth;
        final animal = animals[(lap * places + i * 2 + lane) % animals.length];
        _animal(canvas, animal, lane.isEven ? width - x : x, foot, i, toRight: lane.isOdd);
      }
    }
  }

  void _animal(Canvas canvas, Creature c, double x, int foot, int nth, {required bool toRight}) {
    final step = (time.value * 5 + nth * 1.7).floor(), cache = PixCache.instance;
    final image = cache.sprite(c, 1 + step % 2), shade = cache.image('shadow', () => Pix(21, 7)..shadow(10, 3, 10, 3));
    if (image == null || shade == null) return;
    canvas
      ..drawImage(shade, Offset(x.roundToDouble() - 10, foot - 4), _paint)
      ..save()
      ..translate(x.roundToDouble(), foot + .0);
    // Sprites look to the left.
    if (toRight) canvas.scale(-1, 1);
    canvas
      ..drawImage(image, const Offset(-spriteWidth / 2, 1.0 - spriteHeight), _paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_GatePainter old) => old.animals != animals || old.scale != scale || old.top != top;
}

class _Choice extends StatelessWidget {
  const _Choice(this.icon, this.label, [this.detail]);

  final PixIcon icon;
  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(width: 30, child: Center(child: PixImage.icon(icon))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label),
                if (detail case final detail?)
                  Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      );
}

/// Asks what the zoo of a new game is called.
class _NameDialog extends StatefulWidget {
  const _NameDialog(this.suggestion);

  final String suggestion;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.suggestion);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    Navigator.pop(context, name.isEmpty ? widget.suggestion : name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: paper,
      shape: goldFrame,
      scrollable: true,
      title: Text('ตั้งชื่อสวน', style: text.titleMedium),
      content: TextField(
        controller: _name,
        maxLength: 20,
        style: text.titleMedium,
        onTap: () => _name.selection = TextSelection(baseOffset: 0, extentOffset: _name.text.length),
        onSubmitted: (_) => _done(),
        decoration: const InputDecoration(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: dusk, width: 3)),
        ),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
        FilledButton(onPressed: _done, child: const Text('เริ่มเล่น')),
      ],
    );
  }
}
