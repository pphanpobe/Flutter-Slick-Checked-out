import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../zoo/buildings.dart';
import '../zoo/icons.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/shops.dart';
import '../zoo/zoo.dart';
import 'plot_view.dart';
import 'staff_screen.dart';

/// Looking after one lot on the shopping square: what stands there, how it
/// looks and who works in it.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.park, required this.lot});

  final Park park;
  final Lot lot;

  static Future<void> open(BuildContext context, Park park, Lot lot) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ShopScreen(park: park, lot: lot)));

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

enum _Mode { manage, build, decorate }

class _ShopScreenState extends State<ShopScreen> {
  late _Mode _mode = _lot.shop == null ? _Mode.build : _Mode.manage;

  Zoo get _zoo => widget.park.zoo;
  Lot get _lot => widget.lot;

  void _show(_Mode mode) => setState(() {
        _lot.plan = null;
        _mode = mode;
      });

  void _back() => _mode == _Mode.manage || _lot.shop == null ? Navigator.pop(context) : _show(_Mode.manage);

  void _build(ShopKind kind) {
    if (!_zoo.build(_lot, kind)) return say(context, 'ต้องมี ${withCommas(kind.price)} เหรียญ ถึงจะสร้างได้');
    _show(_Mode.manage);
  }

  Future<void> _demolish() async {
    final shop = _lot.shop!;
    if (await confirm(context, 'รื้อ${shop.label}ไหม', 'ได้เงินคืน ${withCommas(_lot.refund)} เหรียญ ของแต่งยังอยู่', 'รื้อเลย')) {
      _zoo.demolish(_lot);
      if (mounted) _show(_Mode.build);
    }
  }

  @override
  void dispose() {
    _lot.plan = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        // The shop can move to another lot.
        child: ListenableBuilder(
          listenable: _zoo,
          builder: (context, _) => PlotPage(
            park: widget.park,
            plot: _lot,
            back: _mode == _Mode.manage || _lot.shop == null ? '‹ สวน' : '‹ ยกเลิก',
            onBack: _back,
            child: switch (_mode) {
              _Mode.manage => _manage(context),
              _Mode.build => _choose(context),
              _Mode.decorate => DecorPanel(zoo: _zoo, plot: _lot, onDone: () => _show(_Mode.manage)),
            },
          ),
        ),
      );

  Widget _choose(BuildContext context) {
    final text = Theme.of(context).textTheme, plan = _lot.plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text.rich(TextSpan(text: plan?.label ?? 'อยากสร้างร้านอะไร', style: text.titleMedium, children: [
            TextSpan(
                text: switch (plan) {
                  null => '  แตะเพื่อลองวางดูก่อน',
                  ShopKind(:final sale, :final job?) =>
                    '  ได้คนละ $sale เหรียญ ต้องจ้าง${job.label} วันละ ${job.wage}',
                  ShopKind(:final sale) => '  ได้คนละ $sale เหรียญ ไม่ต้องมีคนเฝ้า แต่ต้องคอยล้าง',
                },
                style: text.bodySmall!.copyWith(color: quiet)),
          ])),
        ),
        Expanded(
          child: GridView(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 128,
                mainAxisExtent: 84 + MediaQuery.textScalerOf(context).scale(48),
                crossAxisSpacing: 5,
                mainAxisSpacing: 5),
            children: [
              for (final kind in ShopKind.values)
                if (kind != _lot.shop)
                  ChoiceTile(
                    chosen: kind == plan,
                    onTap: () => setState(() => _lot.plan = kind),
                    picture: ShopPicture(kind, colour: _lot.colour),
                    label: kind.label,
                    below: FittedBox(fit: BoxFit.scaleDown, child: CoinCount(kind.price, size: 14)),
                  ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: PriceButton('สร้าง', plan?.price ?? 0, onPressed: plan == null ? null : () => _build(plan)),
        ),
      ],
    );
  }

  Widget _manage(BuildContext context) {
    final text = Theme.of(context).textTheme, shop = _lot.shop!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      children: [
        Text(shop.label, style: text.headlineSmall),
        Wrap(
          spacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('วันนี้ลูกค้า ${withCommas(_lot.customers)} คน', style: text.bodyMedium),
            CoinCount(_lot.takings),
          ],
        ),
        const SizedBox(height: 8),
        if (shop.job case final job?) ...[
          for (final person in _zoo.staff.where((p) => p.job == job)) StaffRow(widget.park, person),
          if (_zoo.hiringObstacle(job) case null || 'เหรียญไม่พอ')
            Padding(padding: const EdgeInsets.only(top: 4), child: HireRow(_zoo, job)),
        ] else
          _toilet(context),
        const Heading('สีร้าน'),
        Row(
          children: [
            for (final (i, (main, _, _)) in shopPaints.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == _lot.colour,
                  label: 'สีที่ ${i + 1}',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: PixelBox(
                      onTap: () => _zoo.paint(_lot, i),
                      color: Color(main),
                      border: PixelBorder(shine: Color(shopPaints[i].$2), shade: Color(shopPaints[i].$3)),
                      child: SizedBox(
                          height: 30, child: Center(child: i == _lot.colour ? PixImage.icon(PixIcon.star) : null)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Heading('ของแต่ง', 'ยิ่งแต่งสวย คนยิ่งมาเดินเยอะ'),
        DecorSlots(_lot, label: 'แต่งร้าน', onTap: () => _show(_Mode.decorate)),
        const Heading('ย้ายร้าน', 'แตะช่องที่อยากไปอยู่ ถ้ามีร้านอยู่จะสลับกัน'),
        _map(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: FilledButton(onPressed: () => _show(_Mode.build), child: const Text('เปลี่ยนร้าน'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton(onPressed: _demolish, child: const Text('รื้อร้าน'))),
          ],
        ),
      ],
    );
  }

  Widget _toilet(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (!_lot.isDirty) return Text('สะอาดดี พนักงานทำความสะอาดจะมาล้างให้เมื่อสกปรก', style: text.bodyMedium);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('สกปรกแล้ว คนไม่กล้าเข้า', style: text.bodyMedium!.copyWith(color: redInk, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        FilledButton(onPressed: () => _zoo.scrub(_lot), child: const Text('ล้างเอง')),
      ],
    );
  }

  /// The square as it lies, two lots to a row.
  Widget _map() => Column(
        children: [
          for (var row = 0; row < lotCount; row += 2)
            Row(
              children: [
                for (final lot in _zoo.lots.sublist(row, row + 2))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Semantics(
                        button: true,
                        selected: lot == _lot,
                        label: 'ย้ายไปช่องที่ ${lot.index + 1} ${lot.shop?.label ?? 'ว่าง'}',
                        onTap: lot == _lot ? null : () => _zoo.swap(_lot, lot),
                        excludeSemantics: true,
                        child: PixelBox(
                          onTap: lot == _lot ? null : () => _zoo.swap(_lot, lot),
                          color: lot == _lot ? mango : const Color(0xFFEACBAB),
                          border: lot == _lot ? goldFrame : const PixelBorder(shine: Color(0xFFF7E3CB), shade: Color(0xFFCFA98C)),
                          padding: const EdgeInsets.all(2),
                          child: SizedBox(
                            height: 46,
                            child: Center(child: lot.shop == null ? null : ShopPicture(lot.shop!, colour: lot.colour, scale: .88)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      );
}

/// A shop on its own.
class ShopPicture extends StatelessWidget {
  const ShopPicture(this.kind, {super.key, required this.colour, this.scale = 1.6});

  final ShopKind kind;
  final int colour;
  final double scale;

  @override
  Widget build(BuildContext context) =>
      PixImage(56, 52, () => PixCache.instance.image((kind, colour, 0), () => paintShop(kind, colour)), scale: scale);
}
