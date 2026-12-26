import 'package:material_ui/material_ui.dart';

enum Region { home, farm, savanna, jungle, forest, snow, island, water }

class RegionInfo {
  const RegionInfo(this.name, this.sky, this.ground, this.mascot);
  final String name;
  final Color sky;
  final Color ground;
  final String mascot;
}

const regionInfo = <Region, RegionInfo>{
  Region.home: RegionInfo('บ้าน', Color(0xFFFFDDB8), Color(0xFFD99A5B), 'corgi'),
  Region.farm: RegionInfo('ฟาร์ม', Color(0xFFCDEBF7), Color(0xFF8CB84F), 'cow'),
  Region.savanna: RegionInfo('ทุ่งหญ้า', Color(0xFFFFD98A), Color(0xFFC99A45), 'lion'),
  Region.jungle: RegionInfo('ป่าฝน', Color(0xFFB4E8C0), Color(0xFF2F8F5B), 'tiger'),
  Region.forest: RegionInfo('ป่าเขา', Color(0xFFD5E6C0), Color(0xFF6E8F4A), 'fox'),
  Region.snow: RegionInfo('แดนหนาว', Color(0xFFC4E2F5), Color(0xFFF1F8FD), 'penguin'),
  Region.island: RegionInfo('เกาะแปลก', Color(0xFFFFCDB0), Color(0xFFC4764C), 'koala'),
  Region.water: RegionInfo('แม่น้ำและทะเล', Color(0xFFA5E0EE), Color(0xFF3C93BC), 'seaturtle'),
};

class Species {
  const Species(this.id, this.name, this.front, this.end, this.region, this.rarity, this.power, this.speed,
      this.brain, this.tough, this.fact);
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

  /// Backdrop shown while catching it.
  String get habitat => 'assets/habitats/$id.webp';
}

const allSpecies = <Species>[
  // บ้าน
  Species('golden', 'โกลเดนรีทรีฟเวอร์', 'โกลเดน', 'ทรีฟเวอร์', Region.home, 1, 5, 6, 9, 5, 'เดิมเลี้ยงไว้ช่วยคาบนกน้ำกลับมาให้นายพราน'),
  Species('husky', 'ไซบีเรียนฮัสกี', 'ฮัส', 'ฮัสกี', Region.home, 1, 6, 8, 7, 7, 'วิ่งลากเลื่อนบนหิมะได้ไกลมาก'),
  Species('corgi', 'คอร์กี้', 'คอร์', 'คอร์กี้', Region.home, 1, 3, 5, 8, 4, 'ขาสั้น แต่เดิมเป็นหมาต้อนวัว'),
  Species('poodle', 'พุดเดิล', 'พุด', 'เดิล', Region.home, 1, 3, 5, 10, 3, 'เป็นหมาพันธุ์ที่ฉลาดมากพันธุ์หนึ่ง'),
  Species('pug', 'ปั๊ก', 'ปั๊ก', 'ปั๊ก', Region.home, 1, 2, 3, 5, 4, 'หน้าสั้นมาก เลยมักนอนกรนเสียงดัง'),
  Species('dalmatian', 'ดัลเมเชียน', 'ดัล', 'เมเชียน', Region.home, 1, 5, 8, 7, 5, 'ลูกหมาเกิดมาขาวล้วน แล้วจุดค่อยขึ้นทีหลัง'),
  Species('chihuahua', 'ชิวาวา', 'ชิวา', 'วาวา', Region.home, 1, 1, 5, 6, 2, 'เป็นหมาพันธุ์ที่ตัวเล็กที่สุดในโลก'),
  Species('shepherd', 'เยอรมันเชพเพิร์ด', 'เชพ', 'เพิร์ด', Region.home, 1, 7, 8, 9, 7, 'ทำงานเป็นหมาตำรวจได้เก่งมาก'),
  Species('samoyed', 'ซามอยด์', 'ซามอย', 'มอยด์', Region.home, 1, 5, 6, 7, 7, 'มุมปากงอนขึ้นจนดูเหมือนยิ้มตลอดเวลา'),
  Species('tabby', 'แมวลาย', 'แมว', 'เหมียว', Region.home, 1, 2, 7, 7, 4, 'แมวใช้เวลานอนเกินครึ่งวัน'),
  Species('siamese', 'แมววิเชียรมาศ', 'วิเชียร', 'มาศ', Region.home, 2, 2, 7, 9, 4, 'แมวไทยแท้ ลูกแมวเกิดมาขาว แล้วแต้มค่อยเข้มขึ้น'),
  Species('persian', 'แมวเปอร์เซีย', 'เปอร์', 'เซีย', Region.home, 1, 2, 4, 6, 4, 'ขนยาวฟูจนต้องแปรงให้ทุกวัน'),
  Species('rabbit', 'กระต่าย', 'ต่าย', 'กระต่าย', Region.home, 1, 1, 8, 5, 2, 'ฟันของกระต่ายงอกยาวไปตลอดชีวิต'),
  Species('hamster', 'แฮมสเตอร์', 'แฮม', 'สเตอร์', Region.home, 1, 1, 4, 5, 2, 'เก็บอาหารไว้ในกระพุ้งแก้มได้เยอะมาก'),
  Species('guineapig', 'หนูแกสบี้', 'แกส', 'บี้', Region.home, 1, 1, 4, 5, 2, 'เวลาดีใจจะกระโดดตัวลอย'),
  Species('goldfish', 'ปลาทอง', 'ปลา', 'ทองคำ', Region.home, 1, 1, 3, 3, 2, 'ไม่มีเปลือกตา เลยนอนลืมตา'),
  // ฟาร์ม
  Species('horse', 'ม้า', 'ม้า', 'อาชา', Region.farm, 1, 7, 9, 7, 7, 'ยืนหลับได้โดยไม่ล้ม'),
  Species('cow', 'วัว', 'วัว', 'มอมอ', Region.farm, 1, 7, 3, 4, 8, 'กระเพาะของวัวแบ่งเป็น 4 ส่วน'),
  Species('buffalo', 'ควาย', 'ทุย', 'เผือก', Region.farm, 1, 8, 4, 5, 9, 'ชอบแช่โคลนเพื่อคลายร้อนและกันแมลง'),
  Species('sheep', 'แกะ', 'แกะ', 'แบะ', Region.farm, 1, 3, 4, 5, 5, 'จำหน้าแกะตัวอื่นได้หลายสิบตัว'),
  Species('pig', 'หมู', 'หมู', 'อู๊ด', Region.farm, 1, 5, 4, 8, 6, 'ฉลาดมาก ฝึกให้ทำตามคำสั่งได้'),
  Species('llama', 'ลามะ', 'ลา', 'มะ', Region.farm, 1, 4, 5, 6, 5, 'เวลาหงุดหงิดจะถ่มน้ำลายใส่กัน'),
  Species('rooster', 'ไก่ตัวผู้', 'ไก่', 'โต้ง', Region.farm, 1, 3, 4, 4, 3, 'ขันตอนเช้าเพราะมีนาฬิกาในร่างกาย'),
  Species('hen', 'แม่ไก่', 'แม่ไก่', 'กุ๊ก', Region.farm, 1, 2, 4, 4, 3, 'พูดคุยกับลูกเจี๊ยบได้ตั้งแต่ยังอยู่ในไข่'),
  Species('duck', 'เป็ด', 'เป็ด', 'ก้าบ', Region.farm, 1, 2, 5, 4, 3, 'ขนเคลือบน้ำมันกันน้ำ ตัวเลยไม่เปียก'),
  Species('goose', 'ห่าน', 'ห่าน', 'ห่าน', Region.farm, 1, 4, 6, 6, 4, 'หวงบ้านเก่งจนบางที่เลี้ยงไว้เฝ้ายาม'),
  // ทุ่งหญ้า
  Species('lion', 'สิงโต', 'สิง', 'โต', Region.savanna, 2, 9, 7, 6, 7, 'นอนพักได้ถึงวันละราว 20 ชั่วโมง'),
  Species('cheetah', 'ชีตาห์', 'ชี', 'ตาห์', Region.savanna, 3, 7, 10, 6, 4, 'เป็นสัตว์บกที่วิ่งเร็วที่สุดในโลก'),
  Species('leopard', 'เสือดาว', 'เสือ', 'ดาว', Region.savanna, 2, 8, 8, 7, 6, 'แข็งแรงพอจะลากเหยื่อขึ้นไปเก็บบนต้นไม้'),
  Species('hyena', 'ไฮยีน่า', 'ไฮ', 'ยีน่า', Region.savanna, 1, 8, 7, 7, 7, 'ส่งเสียงคล้ายหัวเราะเพื่อคุยกันในฝูง'),
  Species('elephant', 'ช้าง', 'ช้าง', 'คชา', Region.savanna, 3, 10, 4, 9, 9, 'เป็นสัตว์บกที่ใหญ่ที่สุดในโลก'),
  Species('hippo', 'ฮิปโป', 'ฮิป', 'โป', Region.savanna, 2, 10, 5, 4, 9, 'ปล่อยเมือกสีแดงที่ช่วยกันแดดให้ผิว'),
  Species('zebra', 'ม้าลาย', 'ม้าลาย', 'ลายทาง', Region.savanna, 1, 5, 8, 5, 5, 'ลายของแต่ละตัวไม่ซ้ำกันเลย'),
  Species('giraffe', 'ยีราฟ', 'ยี', 'ราฟ', Region.savanna, 1, 5, 7, 5, 6, 'คอยาวมาก แต่มีกระดูกคอ 7 ชิ้นเท่าคน'),
  Species('rhino', 'แรด', 'แรด', 'นอเดียว', Region.savanna, 2, 9, 6, 4, 10, 'นอทำจากเคราติน แบบเดียวกับเล็บของเรา'),
  Species('gazelle', 'กาเซลล์', 'กา', 'เซลล์', Region.savanna, 1, 3, 9, 5, 3, 'กระโดดตัวลอยสูงเพื่อโชว์ว่าแข็งแรง'),
  Species('camel', 'อูฐ', 'อูฐ', 'โหนก', Region.savanna, 1, 6, 6, 5, 9, 'โหนกเก็บไขมันไว้ ไม่ใช่น้ำ'),
  Species('warthog', 'หมูป่าหูด', 'หูด', 'พุมบ้า', Region.savanna, 1, 6, 6, 5, 7, 'เวลาวิ่งจะชูหางตั้งตรงเหมือนเสาอากาศ'),
  Species('meerkat', 'เมียร์แคต', 'เมียร์', 'แคต', Region.savanna, 1, 2, 6, 7, 3, 'ผลัดกันยืนเฝ้ายามให้เพื่อนในฝูง'),
  Species('baboon', 'บาบูน', 'บา', 'บูน', Region.savanna, 1, 6, 6, 8, 5, 'อยู่รวมกันเป็นฝูงใหญ่ได้เกินร้อยตัว'),
  Species('ostrich', 'นกกระจอกเทศ', 'กระจอก', 'เทศ', Region.savanna, 1, 5, 10, 3, 5, 'เป็นนกที่ใหญ่ที่สุดในโลก แต่บินไม่ได้'),
  Species('vulture', 'แร้ง', 'แร้ง', 'แร้ง', Region.savanna, 1, 5, 7, 5, 6, 'ช่วยเก็บกวาดซากสัตว์ให้ธรรมชาติสะอาด'),
  Species('chameleon', 'กิ้งก่าคาเมเลียน', 'คาเม', 'เลียน', Region.savanna, 2, 2, 2, 5, 3, 'ตาสองข้างกลอกไปคนละทิศได้'),
  // ป่าฝน
  Species('tiger', 'เสือโคร่ง', 'โคร่ง', 'พยัคฆ์', Region.jungle, 3, 10, 8, 7, 7, 'เป็นสัตว์วงศ์แมวที่ใหญ่ที่สุดในโลก'),
  Species('jaguar', 'เสือจากัวร์', 'จา', 'กัวร์', Region.jungle, 3, 9, 8, 7, 7, 'มีแรงกัดสูงมาก และว่ายน้ำเก่ง'),
  Species('gorilla', 'กอริลลา', 'กอ', 'ริลลา', Region.jungle, 3, 10, 5, 9, 8, 'ทุบอกเพื่อบอกให้ตัวอื่นรู้ว่าตัวเองใหญ่แค่ไหน'),
  Species('chimp', 'ชิมแปนซี', 'ชิม', 'แปนซี', Region.jungle, 2, 6, 6, 10, 5, 'ใช้กิ่งไม้เป็นเครื่องมือจับปลวกกิน'),
  Species('orangutan', 'อุรังอุตัง', 'อุรัง', 'อุตัง', Region.jungle, 2, 7, 5, 10, 6, 'ทำรังนอนใหม่บนต้นไม้เกือบทุกคืน'),
  Species('lemur', 'ลีเมอร์หางแหวน', 'ลี', 'เมอร์', Region.jungle, 2, 2, 7, 7, 3, 'ในธรรมชาติพบได้แค่ที่เกาะมาดากัสการ์'),
  Species('sloth', 'สลอธ', 'สลอธ', 'อืดอาด', Region.jungle, 1, 3, 1, 4, 5, 'ลงจากต้นไม้มาขับถ่ายราวสัปดาห์ละครั้ง'),
  Species('peacock', 'นกยูง', 'ยูง', 'รำแพน', Region.jungle, 2, 3, 5, 5, 3, 'มีแต่ตัวผู้ที่มีขนหางยาวสวยไว้รำแพน'),
  Species('macaw', 'นกมาคอว์', 'มา', 'คอว์', Region.jungle, 1, 3, 7, 9, 3, 'ปากแข็งแรงจนกะเทาะเปลือกถั่วแข็ง ๆ ได้'),
  Species('toucan', 'นกทูแคน', 'ทู', 'แคน', Region.jungle, 1, 3, 6, 6, 3, 'จะงอยปากใหญ่ช่วยระบายความร้อน'),
  Species('hornbill', 'นกเงือก', 'เงือก', 'เงือก', Region.jungle, 2, 4, 6, 6, 4, 'พ่อนกหาอาหารมาป้อนแม่นกที่กกไข่ในโพรง'),
  Species('hummingbird', 'นกฮัมมิงเบิร์ด', 'ฮัมมิง', 'เบิร์ด', Region.jungle, 2, 1, 10, 6, 1, 'เป็นนกที่บินถอยหลังได้'),
  Species('frog', 'กบต้นไม้', 'กบ', 'อ๊บอ๊บ', Region.jungle, 1, 1, 6, 3, 2, 'นิ้วเท้าเหนียว ปีนใบไม้ลื่น ๆ ได้'),
  Species('iguana', 'อิกัวนา', 'อิ', 'กัวนา', Region.jungle, 1, 4, 6, 4, 6, 'สลัดหางทิ้งเพื่อหนีได้ แล้วงอกใหม่'),
  Species('cobra', 'งูเห่า', 'งู', 'เห่า', Region.jungle, 2, 8, 7, 5, 3, 'แผ่แม่เบี้ยให้ตัวดูใหญ่เวลาตกใจ'),
  // ป่าเขา
  Species('lynx', 'แมวป่าลิงซ์', 'ลิงซ์', 'แมวป่า', Region.forest, 2, 6, 8, 7, 6, 'เท้าใหญ่ฟูช่วยให้เดินบนหิมะไม่จม'),
  Species('wolf', 'หมาป่า', 'หมา', 'หอน', Region.forest, 2, 8, 8, 8, 6, 'หอนเพื่อคุยกับฝูงที่อยู่ไกลออกไป'),
  Species('fox', 'จิ้งจอกแดง', 'จิ้ง', 'จอก', Region.forest, 1, 4, 8, 9, 4, 'ได้ยินเสียงหนูที่ซ่อนอยู่ใต้หิมะ'),
  Species('bear', 'หมีสีน้ำตาล', 'หมี', 'น้ำตาล', Region.forest, 2, 10, 7, 7, 9, 'กินจนอ้วนก่อนเข้านอนยาวตลอดหน้าหนาว'),
  Species('panda', 'แพนด้า', 'แพน', 'ด้า', Region.forest, 3, 7, 3, 6, 7, 'กินไผ่มากกว่าวันละ 10 ชั่วโมง'),
  Species('redpanda', 'แพนด้าแดง', 'แดง', 'น้อย', Region.forest, 2, 3, 5, 6, 4, 'ชื่อคล้ายแพนด้า แต่ไม่ใช่ญาติสนิทกัน'),
  Species('squirrel', 'กระรอก', 'กระรอก', 'รอก', Region.forest, 1, 1, 8, 6, 2, 'ฝังลูกไม้ไว้หลายที่ ที่ลืมก็งอกเป็นต้นไม้'),
  Species('deer', 'กวาง', 'กวาง', 'เขางาม', Region.forest, 1, 4, 8, 5, 4, 'เขากวางผลัดทิ้งแล้วงอกใหม่ทุกปี'),
  Species('skunk', 'สกังก์', 'สกังก์', 'กังก์', Region.forest, 1, 2, 4, 5, 7, 'พ่นกลิ่นฉุนใส่ศัตรูได้ไกลราว 3 เมตร'),
  Species('porcupine', 'เม่น', 'เม่น', 'หนาม', Region.forest, 1, 3, 3, 5, 10, 'หนามคือขนที่แข็งมาก สะบัดยิงไม่ได้จริง'),
  Species('armadillo', 'อาร์มาดิลโล', 'อาร์มา', 'ดิลโล', Region.forest, 2, 2, 4, 4, 10, 'มีเกราะแข็งหุ้มตัวเหมือนอัศวิน'),
  Species('boar', 'หมูป่า', 'หมูป่า', 'เขี้ยว', Region.forest, 1, 7, 6, 6, 7, 'ลูกหมูป่ามีลายทางเหมือนแตงโม'),
  Species('ibex', 'แพะภูเขา', 'แพะ', 'ภูผา', Region.forest, 2, 5, 7, 6, 6, 'ปีนหน้าผาชันได้โดยไม่ตก'),
  Species('bison', 'ไบซัน', 'ไบ', 'ซัน', Region.forest, 2, 9, 6, 4, 9, 'เป็นสัตว์บกที่หนักที่สุดในอเมริกาเหนือ'),
  Species('eagle', 'อินทรีหัวขาว', 'อิน', 'ทรี', Region.forest, 3, 8, 10, 7, 5, 'กลับมาต่อเติมรังเดิมให้ใหญ่ขึ้นทุกปี'),
  Species('owl', 'นกเค้าแมว', 'เค้า', 'ฮูก', Region.forest, 2, 5, 7, 8, 4, 'หมุนคอได้ราว 270 องศา'),
  Species('butterfly', 'ผีเสื้อ', 'ผี', 'เสื้อ', Region.forest, 1, 1, 5, 2, 1, 'ชิมรสด้วยเท้า'),
  Species('ladybug', 'เต่าทอง', 'เต่าทอง', 'ลายจุด', Region.forest, 1, 1, 4, 2, 3, 'กินเพลี้ย ช่วยชาวสวนดูแลต้นไม้'),
  // แดนหนาว
  Species('polarbear', 'หมีขั้วโลก', 'หมีขาว', 'ขาวโพลน', Region.snow, 3, 10, 6, 7, 10, 'ใต้ขนสีขาวคือผิวหนังสีดำ'),
  Species('penguin', 'เพนกวิน', 'เพน', 'กวิน', Region.snow, 1, 3, 4, 6, 7, 'พ่อแม่จำลูกได้จากเสียงร้อง'),
  Species('arcticfox', 'จิ้งจอกอาร์กติก', 'อาร์ก', 'ติก', Region.snow, 2, 3, 7, 8, 7, 'ขนหน้าหนาวเป็นสีขาว หน้าร้อนเป็นสีน้ำตาล'),
  Species('snowleopard', 'เสือดาวหิมะ', 'หิมะ', 'หิมะ', Region.snow, 3, 8, 9, 7, 7, 'ใช้หางฟูยาวพันตัวกันหนาว'),
  Species('sealion', 'สิงโตทะเล', 'สิงทะเล', 'เล', Region.snow, 1, 6, 7, 8, 6, 'มีใบหูเล็ก ๆ และใช้ครีบเดินบนบกได้'),
  // เกาะแปลก
  Species('koala', 'โคอาลา', 'โค', 'อาลา', Region.island, 2, 3, 2, 4, 5, 'มีลายนิ้วมือคล้ายของมนุษย์มาก'),
  Species('kangaroo', 'จิงโจ้', 'จิง', 'โจ้', Region.island, 1, 6, 9, 5, 5, 'ลูกจิงโจ้โตต่อในกระเป๋าหน้าท้องแม่'),
  Species('platypus', 'ตุ่นปากเป็ด', 'ตุ่น', 'ปากเป็ด', Region.island, 3, 3, 5, 6, 5, 'เลี้ยงลูกด้วยนม แต่ออกลูกเป็นไข่'),
  Species('cockatoo', 'นกกระตั้ว', 'กระตั้ว', 'ตั้ว', Region.island, 1, 3, 7, 9, 3, 'บางตัวอายุยืนเกิน 60 ปี'),
  Species('komodo', 'มังกรโคโมโด', 'มังกร', 'โมโด', Region.island, 3, 9, 6, 5, 9, 'เป็นกิ้งก่าที่ใหญ่ที่สุดในโลก'),
  Species('tortoise', 'เต่าบก', 'เต่า', 'กระดอง', Region.island, 1, 3, 1, 5, 10, 'กระดองเป็นส่วนหนึ่งของกระดูก ถอดออกไม่ได้'),
  Species('triceratops', 'ไทรเซราทอปส์', 'ไทรเซ', 'ราทอปส์', Region.island, 3, 10, 5, 3, 10, 'ไดโนเสาร์สามเขา สูญพันธุ์ไปราว 66 ล้านปีก่อน'),
  // แม่น้ำและทะเล
  Species('seaturtle', 'เต่าทะเล', 'เต่าทะเล', 'สมุทร', Region.water, 2, 4, 4, 6, 10, 'ตัวเมียกลับมาวางไข่แถบชายหาดที่ตัวเองเกิด'),
  Species('crocodile', 'จระเข้', 'จระ', 'เข้', Region.water, 3, 10, 6, 5, 10, 'อยู่บนโลกมาตั้งแต่ยุคไดโนเสาร์'),
  Species('axolotl', 'แอกโซลอเติล', 'แอกโซ', 'ลอเติล', Region.water, 3, 1, 3, 4, 6, 'ขาขาดแล้วงอกใหม่ได้ทั้งขา'),
  Species('beaver', 'บีเวอร์', 'บี', 'เวอร์', Region.water, 1, 4, 4, 8, 6, 'ฟันสีส้มเพราะมีธาตุเหล็ก'),
  Species('otter', 'นาก', 'นาก', 'นาก', Region.water, 1, 4, 7, 8, 5, 'ขนกันน้ำได้ ตัวเลยอุ่นแม้อยู่ในน้ำเย็น'),
  Species('pelican', 'นกกระทุง', 'กระทุง', 'ทุง', Region.water, 1, 4, 6, 5, 4, 'ใช้ถุงใต้ปากตักปลาเหมือนกระชอน'),
  Species('flamingo', 'ฟลามิงโก', 'ฟลา', 'มิงโก', Region.water, 2, 2, 6, 5, 3, 'ตัวเป็นสีชมพูเพราะอาหารที่กิน'),
  Species('swan', 'หงส์ดำ', 'หงส์', 'หงส์', Region.water, 2, 4, 6, 6, 4, 'มักอยู่กับคู่เดิมไปนานหลายปี'),
  Species('crab', 'ปู', 'ปู', 'ก้ามปู', Region.water, 1, 4, 4, 3, 7, 'ก้ามหลุดแล้วงอกใหม่ได้ตอนลอกคราบ'),
  Species('shark', 'ฉลามขาว', 'ฉลาม', 'หลาม', Region.water, 3, 10, 9, 5, 8, 'ฟันหลุดแล้วขึ้นใหม่ได้ตลอดชีวิต'),
  Species('orca', 'วาฬเพชฌฆาต', 'วาฬ', 'ออร์กา', Region.water, 3, 10, 10, 10, 8, 'จริง ๆ แล้วอยู่ในวงศ์เดียวกับโลมา'),
  Species('dolphin', 'โลมา', 'โล', 'มา', Region.water, 2, 5, 9, 10, 5, 'มีเสียงนกหวีดประจำตัวไว้เรียกชื่อกัน'),
];

final speciesById = {for (final s in allSpecies) s.id: s};
