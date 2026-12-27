import 'icons.dart';
import 'staff.dart';
import 'zoo.dart';

/// What can be built on the shopping square, the cheapest first.
enum ShopKind {
  toilet('ห้องน้ำ', 'เข้าห้องน้ำ', PixIcon.toilet, price: 150, sale: 5, time: 2, demand: 5),
  juice('ร้านน้ำผลไม้', 'ซื้อน้ำผลไม้', PixIcon.juice, price: 250, sale: 9, time: 2, demand: 5, litter: .4),
  icecream('ร้านไอศกรีม', 'กินไอศกรีม', PixIcon.cone, price: 400, sale: 11, time: 2.5, demand: 5, litter: .3),
  souvenir('ร้านของฝาก', 'ซื้อของฝาก', PixIcon.bag, price: 800, sale: 24, time: 3, demand: 3),
  photo('ร้านถ่ายรูป', 'ถ่ายรูป', PixIcon.camera, price: 1000, sale: 22, time: 3, demand: 3),
  game('ซุ้มปาเป้า', 'เล่นปาเป้า', PixIcon.target, price: 1200, sale: 20, time: 3, demand: 3),
  food('ร้านอาหาร', 'กินข้าว', PixIcon.bowl, price: 1800, sale: 30, time: 4.5, demand: 5, litter: .4),
  carousel('ม้าหมุน', 'นั่งม้าหมุน', PixIcon.carousel, price: 3000, sale: 40, time: 5, demand: 4);

  const ShopKind(this.label, this.goods, this.icon,
      {required this.price, required this.sale, required this.time, required this.demand, this.litter = .05});

  final String label;

  /// What people come to do.
  final String goods;
  final PixIcon icon;
  final int price;

  /// What one customer pays.
  final int sale;

  /// Seconds it takes to serve somebody.
  final double time;

  /// How often people want it, compared with the others.
  final int demand;

  /// Chance that a customer drops the wrapping.
  final double litter;

  /// Who works here, or null if nobody has to.
  Job? get job => Job.values.where((j) => j.shop == this).firstOrNull;
}

const lotCount = 8;

/// Decorations that fit beside a shop.
const maxShopDecor = 2;

/// Visits after which a toilet has to be cleaned.
const usesUntilDirty = 10;

/// Colours a shop can be painted in.
const shopColours = 6;

/// A place for a shop.
class Lot extends Plot {
  Lot(int index) : super(Zone.plaza, index);

  ShopKind? shop;

  /// What the player is thinking of building.
  ShopKind? plan;

  int colour = 0;

  /// Today's customers and what they paid.
  int customers = 0;
  int takings = 0;

  /// Visits to the toilet since it was cleaned.
  int uses = 0;

  /// Who is standing at the counter right now.
  final keepers = <Employee>{};

  @override
  int get room => maxShopDecor;

  ShopKind? get shownShop => plan ?? shop;

  bool get isDirty => shop == ShopKind.toilet && uses >= usesUntilDirty;

  /// Whether customers are served at the moment.
  bool get isOpen => switch (shop) {
        null => false,
        ShopKind.toilet => !isDirty,
        _ => keepers.isNotEmpty,
      };

  /// What the player gets back for pulling the shop down.
  int get refund => (shop?.price ?? 0) ~/ 2;
}
