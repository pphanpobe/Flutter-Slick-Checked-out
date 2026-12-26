import 'package:material_ui/material_ui.dart';

enum Region { africa, asia, europe, northAmerica, southAmerica, oceania, polar, ocean }

class RegionInfo {
  const RegionInfo(this.name, this.sky, this.ground, this.mascot);
  final String name;
  final Color sky;
  final Color ground;
  final String mascot;
}

const regionInfo = <Region, RegionInfo>{
  Region.africa: RegionInfo('แอฟริกา', Color(0xFFFFD27D), Color(0xFFC98B3B), 'giraffe'),
  Region.asia: RegionInfo('เอเชีย', Color(0xFFC9E8A2), Color(0xFF5B9A4A), 'panda'),
  Region.europe: RegionInfo('ยุโรป', Color(0xFFF6C9A0), Color(0xFF8A7A3C), 'fox'),
  Region.northAmerica: RegionInfo('อเมริกาเหนือ', Color(0xFFBBDDF0), Color(0xFF5E8F6B), 'raccoon'),
  Region.southAmerica: RegionInfo('อเมริกาใต้', Color(0xFFA8E6C1), Color(0xFF2F8F63), 'toucan'),
  Region.oceania: RegionInfo('โอเชียเนีย', Color(0xFFFFC2A1), Color(0xFFBF6540), 'koala'),
  Region.polar: RegionInfo('ขั้วโลก', Color(0xFFD5ECFA), Color(0xFFF4FAFF), 'penguin'),
  Region.ocean: RegionInfo('มหาสมุทร', Color(0xFF7CCDEB), Color(0xFF2A7FB0), 'octopus'),
};

enum Ears { none, round, pointed, long, floppy, side, fluffy, tufts }

enum Horn { none, antlers, palmate, buffalo, nose, ossicones, crest, plume, tusks }

enum Snout { cat, muzzle, longMuzzle, trunk, beak, hookBeak, bigBeak, longBeak, duckBill, jaws, bigNose, smile, teeth, simple }

enum Mask { none, eyePatch, bandit, stripes, lightFace, whiteFace }

enum BodyKind { quad, tall, low, upright, bird, fish, snake, tentacles }

enum Pattern { none, belly, spots, rosettes, stripes, patches, bands, skunk, twoTone }

enum Tail { none, tuft, puff, curl, bushy, ringed, fluke, fan, reptile, feathers, paddle, thick }

enum Back { none, wings, shell, hump, fin, spikes, hood }

/// How one species looks, split into parts that fusion can recombine.
class Look {
  const Look({
    required this.base,
    required this.accent,
    required this.mark,
    required this.body,
    this.ears = Ears.none,
    this.horn = Horn.none,
    this.snout = Snout.muzzle,
    this.mask = Mask.none,
    this.mane = false,
    this.beakColor = const Color(0xFFF5A623),
    this.pattern = Pattern.none,
    this.tail = Tail.none,
    this.back = Back.none,
  });
  final Color base;
  final Color accent;
  final Color mark;
  final BodyKind body;
  final Ears ears;
  final Horn horn;
  final Snout snout;
  final Mask mask;
  final bool mane;
  final Color beakColor;
  final Pattern pattern;
  final Tail tail;
  final Back back;
}

class Species {
  const Species(this.id, this.name, this.front, this.end, this.region, this.rarity,
      this.power, this.speed, this.brain, this.tough, this.fact, this.look);
  final String id;
  final String name;

  /// First and last syllables, joined to name hybrids.
  final String front;
  final String end;
  final Region region;

  /// 1 = common, 3 = hard to catch.
  final int rarity;
  final int power;
  final int speed;
  final int brain;
  final int tough;
  final String fact;
  final Look look;
}

const _black = Color(0xFF2E2E38);
const _white = Color(0xFFFDFBF5);

const allSpecies = <Species>[
  // แอฟริกา
  Species('lion', 'สิงโต', 'สิง', 'โต', Region.africa, 2, 9, 7, 6, 7, 'สิงโตนอนพักได้ถึงวันละราว 20 ชั่วโมง',
      Look(base: Color(0xFFF2BC5B), accent: Color(0xFFFCE6B4), mark: Color(0xFF9A5426), body: BodyKind.quad, ears: Ears.round, snout: Snout.cat, mane: true, tail: Tail.tuft)),
  Species('elephant', 'ช้างแอฟริกา', 'ช้าง', 'ช้าง', Region.africa, 3, 10, 4, 9, 9, 'เป็นสัตว์บกที่ใหญ่ที่สุดในโลก',
      Look(base: Color(0xFF9FAEBD), accent: Color(0xFFD9BFC4), mark: Color(0xFF6E7F90), body: BodyKind.quad, ears: Ears.floppy, horn: Horn.tusks, snout: Snout.trunk, tail: Tail.tuft)),
  Species('giraffe', 'ยีราฟ', 'ยี', 'ราฟ', Region.africa, 1, 6, 7, 5, 6, 'เป็นสัตว์ที่สูงที่สุดในโลก',
      Look(base: Color(0xFFF7D070), accent: Color(0xFFFFF0C4), mark: Color(0xFFB06A2C), body: BodyKind.tall, ears: Ears.side, horn: Horn.ossicones, snout: Snout.longMuzzle, pattern: Pattern.patches, tail: Tail.tuft)),
  Species('zebra', 'ม้าลาย', 'ม้า', 'ลาย', Region.africa, 1, 5, 8, 5, 5, 'ลายของม้าลายแต่ละตัวไม่ซ้ำกันเลย',
      Look(base: _white, accent: Color(0xFFE8E4DC), mark: _black, body: BodyKind.quad, ears: Ears.pointed, snout: Snout.longMuzzle, pattern: Pattern.stripes, mask: Mask.stripes, tail: Tail.tuft)),
  Species('rhino', 'แรดขาว', 'แรด', 'แรด', Region.africa, 3, 10, 6, 4, 10, 'นอของแรดทำจากเคราติน สารเดียวกับเล็บของเรา',
      Look(base: Color(0xFFB5B2AC), accent: Color(0xFFDAD6CD), mark: Color(0xFF85817A), body: BodyKind.quad, ears: Ears.pointed, horn: Horn.nose, snout: Snout.muzzle, tail: Tail.tuft)),
  Species('ostrich', 'นกกระจอกเทศ', 'กระจอก', 'เทศ', Region.africa, 1, 5, 10, 3, 5, 'เป็นนกที่ใหญ่ที่สุดในโลก วิ่งได้เร็วราว 70 กม./ชม.',
      Look(base: Color(0xFF4A4550), accent: Color(0xFFF3C9B8), mark: _white, body: BodyKind.bird, horn: Horn.plume, snout: Snout.beak, mask: Mask.lightFace, tail: Tail.feathers, back: Back.wings)),
  // เอเชีย
  Species('tiger', 'เสือโคร่ง', 'เสือ', 'โคร่ง', Region.asia, 3, 10, 8, 7, 7, 'เป็นสัตว์วงศ์แมวที่ใหญ่ที่สุดในโลก',
      Look(base: Color(0xFFF59A3C), accent: Color(0xFFFFF1DC), mark: Color(0xFF3A2A28), body: BodyKind.quad, ears: Ears.round, snout: Snout.cat, mask: Mask.stripes, pattern: Pattern.stripes, tail: Tail.curl)),
  Species('panda', 'แพนด้ายักษ์', 'แพน', 'ด้า', Region.asia, 2, 7, 3, 6, 7, 'ใช้เวลากินไผ่มากกว่า 10 ชั่วโมงต่อวัน',
      Look(base: _white, accent: _white, mark: _black, body: BodyKind.upright, ears: Ears.round, snout: Snout.muzzle, mask: Mask.eyePatch, pattern: Pattern.twoTone, tail: Tail.puff)),
  Species('peacock', 'นกยูง', 'ยูง', 'ยูง', Region.asia, 2, 3, 5, 5, 3, 'มีแต่ตัวผู้ที่มีขนหางยาวสวยไว้รำแพน',
      Look(base: Color(0xFF2A6FC4), accent: Color(0xFF5FD3C0), mark: Color(0xFF1C9A78), body: BodyKind.bird, horn: Horn.crest, snout: Snout.beak, beakColor: Color(0xFFD9CFB8), pattern: Pattern.belly, tail: Tail.fan)),
  Species('orangutan', 'อุรังอุตัง', 'อุรัง', 'อุตัง', Region.asia, 2, 7, 5, 10, 6, 'ทำรังนอนใหม่บนต้นไม้เกือบทุกคืน',
      Look(base: Color(0xFFD9703A), accent: Color(0xFFF0C19A), mark: Color(0xFFA04A22), body: BodyKind.upright, ears: Ears.none, snout: Snout.simple, mask: Mask.lightFace, mane: true)),
  Species('cobra', 'งูจงอาง', 'จง', 'อาง', Region.asia, 3, 8, 7, 7, 4, 'เป็นงูพิษที่ยาวที่สุดในโลก',
      Look(base: Color(0xFF8E9A4A), accent: Color(0xFFF0E6A8), mark: Color(0xFF4F5A28), body: BodyKind.snake, snout: Snout.smile, pattern: Pattern.bands, tail: Tail.reptile, back: Back.hood)),
  Species('redpanda', 'แพนด้าแดง', 'แดง', 'น้อย', Region.asia, 1, 3, 5, 6, 4, 'ชื่อคล้ายแพนด้ายักษ์ แต่ไม่ใช่ญาติสนิทกัน',
      Look(base: Color(0xFFD5562B), accent: Color(0xFFFFEFD9), mark: Color(0xFF5A2A20), body: BodyKind.quad, ears: Ears.pointed, snout: Snout.muzzle, mask: Mask.whiteFace, tail: Tail.ringed)),
  // ยุโรป
  Species('fox', 'จิ้งจอกแดง', 'จิ้ง', 'จอก', Region.europe, 1, 4, 8, 9, 4, 'หูไวจนได้ยินเสียงหนูที่ซ่อนอยู่ใต้หิมะ',
      Look(base: Color(0xFFEE7B36), accent: Color(0xFFFFF4E4), mark: Color(0xFF4A2F2A), body: BodyKind.quad, ears: Ears.pointed, snout: Snout.muzzle, mask: Mask.whiteFace, tail: Tail.bushy)),
  Species('hedgehog', 'เฮดจ์ฮอก', 'เฮดจ์', 'ฮอก', Region.europe, 1, 2, 3, 5, 9, 'มีหนามราว 5,000 เส้น ตกใจแล้วจะม้วนตัวเป็นลูกบอล',
      Look(base: Color(0xFFE3C39A), accent: Color(0xFFF8E9D2), mark: Color(0xFF6F5340), body: BodyKind.low, ears: Ears.round, snout: Snout.muzzle, back: Back.spikes)),
  Species('deer', 'กวางแดง', 'กวาง', 'กวาง', Region.europe, 2, 5, 8, 5, 5, 'ตัวผู้ผลัดเขาทิ้งแล้วงอกใหม่ทุกปี',
      Look(base: Color(0xFFB8693C), accent: Color(0xFFF1D7B4), mark: Color(0xFFF7E3C2), body: BodyKind.quad, ears: Ears.side, horn: Horn.antlers, snout: Snout.longMuzzle, pattern: Pattern.spots, tail: Tail.puff)),
  Species('owl', 'นกเค้าแมว', 'เค้า', 'แมว', Region.europe, 2, 5, 7, 8, 4, 'หมุนคอได้ราว 270 องศา',
      Look(base: Color(0xFFA47C54), accent: Color(0xFFF3E2C0), mark: Color(0xFF6A4A30), body: BodyKind.bird, ears: Ears.tufts, snout: Snout.hookBeak, mask: Mask.lightFace, pattern: Pattern.spots, tail: Tail.feathers, back: Back.wings)),
  Species('badger', 'แบดเจอร์', 'แบด', 'เจอร์', Region.europe, 1, 6, 4, 5, 8, 'ขุดโพรงใหญ่และใช้ต่อกันได้หลายรุ่น',
      Look(base: Color(0xFF8D9099), accent: _white, mark: _black, body: BodyKind.low, ears: Ears.round, snout: Snout.muzzle, mask: Mask.bandit, pattern: Pattern.twoTone, tail: Tail.puff)),
  Species('wolf', 'หมาป่า', 'หมา', 'ป่า', Region.europe, 2, 8, 8, 8, 6, 'หอนเพื่อสื่อสารกับฝูงที่อยู่ไกลออกไป',
      Look(base: Color(0xFF7F8A99), accent: Color(0xFFEDF0F2), mark: Color(0xFF4C5563), body: BodyKind.quad, ears: Ears.pointed, snout: Snout.muzzle, mask: Mask.whiteFace, pattern: Pattern.belly, tail: Tail.bushy)),
  // อเมริกาเหนือ
  Species('eagle', 'อินทรีหัวขาว', 'อิน', 'ทรี', Region.northAmerica, 3, 8, 10, 7, 5, 'สร้างรังใหญ่มาก และกลับมาต่อเติมรังเดิมทุกปี',
      Look(base: Color(0xFF6B4630), accent: _white, mark: Color(0xFF4A2F20), body: BodyKind.bird, snout: Snout.hookBeak, mask: Mask.lightFace, tail: Tail.feathers, back: Back.wings)),
  Species('raccoon', 'แรคคูน', 'แรค', 'คูน', Region.northAmerica, 1, 3, 5, 9, 4, 'อุ้งเท้าหน้าไวต่อสัมผัสมาก ใช้คลำหาอาหารได้',
      Look(base: Color(0xFF9A9CA6), accent: Color(0xFFE9E9EC), mark: Color(0xFF3C3C48), body: BodyKind.upright, ears: Ears.pointed, snout: Snout.muzzle, mask: Mask.bandit, pattern: Pattern.belly, tail: Tail.ringed)),
  Species('moose', 'มูส', 'มูส', 'มูส', Region.northAmerica, 2, 9, 6, 4, 8, 'เป็นสัตว์วงศ์กวางที่ใหญ่ที่สุดในโลก',
      Look(base: Color(0xFF6E4A38), accent: Color(0xFFB59276), mark: Color(0xFF4A3026), body: BodyKind.quad, ears: Ears.side, horn: Horn.palmate, snout: Snout.longMuzzle, tail: Tail.puff)),
  Species('bison', 'ไบซัน', 'ไบ', 'ซัน', Region.northAmerica, 2, 9, 6, 4, 9, 'เป็นสัตว์บกที่หนักที่สุดในอเมริกาเหนือ',
      Look(base: Color(0xFF8A5A3A), accent: Color(0xFFC79A70), mark: Color(0xFF4E3022), body: BodyKind.quad, ears: Ears.side, horn: Horn.buffalo, snout: Snout.muzzle, mane: true, tail: Tail.tuft, back: Back.hump)),
  Species('beaver', 'บีเวอร์', 'บี', 'เวอร์', Region.northAmerica, 1, 4, 3, 8, 6, 'ฟันมีสีส้มเพราะมีธาตุเหล็กอยู่ในเคลือบฟัน',
      Look(base: Color(0xFF9B6237), accent: Color(0xFFD8AB7C), mark: Color(0xFF5B3823), body: BodyKind.upright, ears: Ears.round, snout: Snout.teeth, pattern: Pattern.belly, tail: Tail.paddle)),
  Species('skunk', 'สกังก์', 'สกังก์', 'กังก์', Region.northAmerica, 1, 2, 4, 5, 7, 'พ่นของเหลวกลิ่นฉุนใส่ศัตรูได้ไกลราว 3 เมตร',
      Look(base: Color(0xFF34333E), accent: _white, mark: _white, body: BodyKind.quad, ears: Ears.round, snout: Snout.muzzle, mask: Mask.stripes, pattern: Pattern.skunk, tail: Tail.bushy)),
  // อเมริกาใต้
  Species('jaguar', 'เสือจากัวร์', 'จา', 'กัวร์', Region.southAmerica, 3, 9, 8, 7, 7, 'มีแรงกัดสูงมาก และว่ายน้ำเก่ง',
      Look(base: Color(0xFFEFB04A), accent: Color(0xFFFFF0CE), mark: Color(0xFF4A2E1E), body: BodyKind.quad, ears: Ears.round, snout: Snout.cat, pattern: Pattern.rosettes, tail: Tail.curl)),
  Species('toucan', 'นกทูแคน', 'ทู', 'แคน', Region.southAmerica, 1, 3, 6, 6, 3, 'จะงอยปากใหญ่ช่วยระบายความร้อนออกจากตัว',
      Look(base: Color(0xFF2F2F3B), accent: _white, mark: Color(0xFFFFD84A), body: BodyKind.bird, snout: Snout.bigBeak, mask: Mask.lightFace, beakColor: Color(0xFFFF8A1F), pattern: Pattern.belly, tail: Tail.feathers, back: Back.wings)),
  Species('sloth', 'สลอธ', 'สลอธ', 'ลอธ', Region.southAmerica, 1, 3, 1, 4, 5, 'ลงจากต้นไม้มาขับถ่ายราวสัปดาห์ละครั้ง',
      Look(base: Color(0xFFB39A78), accent: Color(0xFFF1E2C6), mark: Color(0xFF6B5138), body: BodyKind.upright, snout: Snout.bigNose, mask: Mask.lightFace, pattern: Pattern.belly)),
  Species('llama', 'ลามะ', 'ลา', 'มะ', Region.southAmerica, 1, 4, 5, 6, 5, 'เวลาหงุดหงิดจะถ่มน้ำลายใส่กัน',
      Look(base: Color(0xFFF6E8D2), accent: Color(0xFFFFFAF0), mark: Color(0xFFC79566), body: BodyKind.tall, ears: Ears.long, horn: Horn.plume, snout: Snout.muzzle, pattern: Pattern.twoTone, tail: Tail.puff)),
  Species('capybara', 'คาปิบารา', 'คาปิ', 'บารา', Region.southAmerica, 1, 4, 5, 7, 6, 'เป็นสัตว์ฟันแทะที่ใหญ่ที่สุดในโลก',
      Look(base: Color(0xFFB98350), accent: Color(0xFFD9AE80), mark: Color(0xFF7A5232), body: BodyKind.quad, ears: Ears.round, snout: Snout.bigNose)),
  Species('dartfrog', 'กบลูกศรพิษ', 'กบ', 'ศรพิษ', Region.southAmerica, 2, 6, 5, 4, 2, 'ถ้าเลี้ยงนอกป่าและกินอาหารอื่น จะไม่มีพิษ',
      Look(base: Color(0xFF2E8BE6), accent: Color(0xFF8CC8FF), mark: Color(0xFF16275A), body: BodyKind.low, ears: Ears.none, snout: Snout.smile, pattern: Pattern.spots)),
  // โอเชียเนีย
  Species('kangaroo', 'จิงโจ้', 'จิง', 'โจ้', Region.oceania, 1, 7, 9, 5, 5, 'ใช้หางยันพื้นเหมือนเป็นขาที่ห้าเวลาเดินช้า ๆ',
      Look(base: Color(0xFFC9885A), accent: Color(0xFFF5DDBE), mark: Color(0xFF8A5535), body: BodyKind.upright, ears: Ears.long, snout: Snout.longMuzzle, pattern: Pattern.belly, tail: Tail.thick)),
  Species('koala', 'โคอาลา', 'โคอา', 'ลา', Region.oceania, 1, 3, 2, 4, 5, 'มีลายนิ้วมือคล้ายของมนุษย์มาก',
      Look(base: Color(0xFFA9B0BC), accent: Color(0xFFF4F4F6), mark: Color(0xFF6D7482), body: BodyKind.upright, ears: Ears.fluffy, snout: Snout.bigNose, pattern: Pattern.belly)),
  Species('platypus', 'ตุ่นปากเป็ด', 'ตุ่น', 'เป็ด', Region.oceania, 3, 4, 5, 6, 5, 'เป็นสัตว์เลี้ยงลูกด้วยนมที่ออกลูกเป็นไข่',
      Look(base: Color(0xFF7D5A48), accent: Color(0xFFD6B79C), mark: Color(0xFF4E382E), body: BodyKind.low, snout: Snout.duckBill, beakColor: Color(0xFF55606E), pattern: Pattern.belly, tail: Tail.paddle)),
  Species('crocodile', 'จระเข้น้ำเค็ม', 'จระ', 'เข้', Region.oceania, 3, 10, 6, 5, 10, 'เป็นสัตว์เลื้อยคลานที่ใหญ่ที่สุดในโลก',
      Look(base: Color(0xFF6E9A54), accent: Color(0xFFE2E6A8), mark: Color(0xFF44683A), body: BodyKind.low, snout: Snout.jaws, pattern: Pattern.bands, tail: Tail.reptile, back: Back.spikes)),
  Species('cockatoo', 'นกกระตั้ว', 'กระ', 'ตั้ว', Region.oceania, 2, 3, 7, 9, 3, 'บางตัวอายุยืนเกิน 60 ปี',
      Look(base: _white, accent: Color(0xFFFFF3B8), mark: Color(0xFFFFD23C), body: BodyKind.bird, horn: Horn.crest, snout: Snout.hookBeak, beakColor: Color(0xFF4B4F5A), tail: Tail.feathers, back: Back.wings)),
  Species('kiwi', 'นกกีวี', 'กีวี', 'วี', Region.oceania, 2, 2, 4, 5, 4, 'มีรูจมูกอยู่ที่ปลายจะงอยปาก',
      Look(base: Color(0xFF93704E), accent: Color(0xFFC9A67E), mark: Color(0xFF654A32), body: BodyKind.bird, snout: Snout.longBeak, beakColor: Color(0xFFEBCFA4), pattern: Pattern.stripes)),
  // ขั้วโลก
  Species('penguin', 'เพนกวิน', 'เพน', 'กวิน', Region.polar, 1, 4, 4, 6, 8, 'พ่อเพนกวินจักรพรรดิยืนกกไข่ราว 2 เดือนกลางฤดูหนาว',
      Look(base: Color(0xFF333A4C), accent: _white, mark: Color(0xFFFFC94A), body: BodyKind.upright, snout: Snout.beak, mask: Mask.whiteFace, pattern: Pattern.belly, tail: Tail.none)),
  Species('polarbear', 'หมีขั้วโลก', 'หมี', 'ขั้วโลก', Region.polar, 3, 10, 6, 7, 10, 'ใต้ขนสีขาวคือผิวหนังสีดำ',
      Look(base: Color(0xFFF7F4EA), accent: _white, mark: Color(0xFFD5DEE6), body: BodyKind.quad, ears: Ears.round, snout: Snout.muzzle, tail: Tail.puff)),
  Species('seal', 'แมวน้ำ', 'แมว', 'น้ำ', Region.polar, 1, 4, 6, 7, 6, 'ลูกแมวน้ำฮาร์ปเกิดมามีขนฟูสีขาว',
      Look(base: Color(0xFFB9C6D2), accent: Color(0xFFF2F6F8), mark: Color(0xFF7D8D9C), body: BodyKind.fish, snout: Snout.cat, pattern: Pattern.spots, tail: Tail.fluke)),
  Species('arcticfox', 'จิ้งจอกอาร์กติก', 'อาร์ก', 'ติก', Region.polar, 2, 3, 7, 8, 7, 'ขนเปลี่ยนสีตามฤดู ขาวในหน้าหนาว น้ำตาลในหน้าร้อน',
      Look(base: Color(0xFFF3F6FB), accent: _white, mark: Color(0xFFBFD0E2), body: BodyKind.quad, ears: Ears.round, snout: Snout.muzzle, tail: Tail.bushy)),
  Species('reindeer', 'เรนเดียร์', 'เรน', 'เดียร์', Region.polar, 2, 6, 7, 5, 7, 'มีเขาทั้งตัวผู้และตัวเมีย',
      Look(base: Color(0xFF9A7A62), accent: Color(0xFFF1E9DE), mark: Color(0xFF6A5040), body: BodyKind.quad, ears: Ears.side, horn: Horn.antlers, snout: Snout.muzzle, mask: Mask.lightFace, pattern: Pattern.belly, tail: Tail.puff)),
  Species('walrus', 'วอลรัส', 'วอล', 'รัส', Region.polar, 2, 9, 4, 6, 9, 'ใช้งาช่วยดึงตัวเองขึ้นจากน้ำมาบนแผ่นน้ำแข็ง',
      Look(base: Color(0xFFB57F66), accent: Color(0xFFE3BBA3), mark: Color(0xFF845745), body: BodyKind.fish, horn: Horn.tusks, snout: Snout.cat, pattern: Pattern.bands, tail: Tail.fluke)),
  // มหาสมุทร
  Species('shark', 'ฉลามขาว', 'ฉลาม', 'ลาม', Region.ocean, 3, 10, 9, 5, 8, 'ฟันหลุดแล้วขึ้นใหม่ได้ตลอดชีวิต',
      Look(base: Color(0xFF7C93A8), accent: Color(0xFFF4F8FA), mark: Color(0xFF566B80), body: BodyKind.fish, snout: Snout.jaws, pattern: Pattern.belly, tail: Tail.fluke, back: Back.fin)),
  Species('whale', 'วาฬสีน้ำเงิน', 'วาฬ', 'วาฬ', Region.ocean, 3, 10, 6, 8, 10, 'เป็นสัตว์ที่ใหญ่ที่สุดเท่าที่เคยมีมาบนโลก',
      Look(base: Color(0xFF4F86C0), accent: Color(0xFFD5E8F5), mark: Color(0xFF35639A), body: BodyKind.fish, snout: Snout.smile, pattern: Pattern.belly, tail: Tail.fluke)),
  Species('octopus', 'หมึกยักษ์', 'หมึก', 'ยักษ์', Region.ocean, 2, 6, 5, 10, 3, 'มีหัวใจ 3 ดวง และเลือดเป็นสีน้ำเงิน',
      Look(base: Color(0xFFE0607A), accent: Color(0xFFFFC2C8), mark: Color(0xFFA83A58), body: BodyKind.tentacles, snout: Snout.simple, pattern: Pattern.spots)),
  Species('seaturtle', 'เต่าทะเล', 'เต่า', 'ทะเล', Region.ocean, 2, 4, 4, 6, 10, 'ตัวเมียกลับมาวางไข่แถบชายหาดที่ตัวเองเกิด',
      Look(base: Color(0xFF7DBB7A), accent: Color(0xFFF2EDBE), mark: Color(0xFF3F7D55), body: BodyKind.low, snout: Snout.hookBeak, beakColor: Color(0xFFB8C98A), pattern: Pattern.spots, tail: Tail.reptile, back: Back.shell)),
  Species('dolphin', 'โลมา', 'โล', 'มา', Region.ocean, 1, 5, 9, 10, 5, 'นอนหลับโดยพักสมองทีละซีก',
      Look(base: Color(0xFF6FA8CC), accent: Color(0xFFEAF5FA), mark: Color(0xFF467FA6), body: BodyKind.fish, snout: Snout.duckBill, beakColor: Color(0xFF82B8D8), pattern: Pattern.belly, tail: Tail.fluke, back: Back.fin)),
  Species('clownfish', 'ปลาการ์ตูน', 'ปลา', 'ตูน', Region.ocean, 1, 2, 5, 4, 3, 'ทุกตัวเกิดมาเป็นตัวผู้ บางตัวจะเปลี่ยนเป็นตัวเมียภายหลัง',
      Look(base: Color(0xFFFF8A34), accent: _white, mark: _white, body: BodyKind.fish, snout: Snout.simple, pattern: Pattern.bands, mask: Mask.none, tail: Tail.fluke, back: Back.fin)),
];

final speciesById = {for (final s in allSpecies) s.id: s};
