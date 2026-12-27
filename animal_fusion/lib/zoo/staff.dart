import 'dart:math';

import 'shops.dart';
import 'walker.dart';

/// Jobs at the zoo with the wage for a day.
enum Job {
  cleaner('พนักงานทำความสะอาด', 40, 'เดินเก็บขยะทุกโซน และล้างห้องน้ำ'),
  juice('คนขายน้ำผลไม้', 50, 'ขายที่ร้าน แล้วออกไปเดินขายตามโซน', ShopKind.juice),
  icecream('คนขายไอศกรีม', 55, 'ขายที่ร้าน แล้วออกไปเดินขายตามโซน', ShopKind.icecream),
  souvenir('คนขายของฝาก', 65, 'ขายที่ร้าน แล้วออกไปเดินขายตามโซน', ShopKind.souvenir),
  game('คนคุมซุ้มปาเป้า', 70, 'ดูแลซุ้ม แล้วออกไปขายลูกโป่งตามโซน', ShopKind.game),
  carousel('คนคุมม้าหมุน', 80, 'ดูแลม้าหมุน แล้วออกไปขายตั๋วตามโซน', ShopKind.carousel),
  photo('ช่างภาพ', 90, 'ถ่ายที่ร้าน แล้วออกไปเดินถ่ายตามโซน', ShopKind.photo),
  chef('เชฟ', 120, 'ทำอาหารที่ร้าน แล้วออกไปขายข้าวกล่องตามโซน', ShopKind.food);

  const Job(this.label, this.wage, this.about, [this.shop]);

  final String label;
  final int wage;
  final String about;

  /// The kind of shop to work in, or null for work all over the zoo.
  final ShopKind? shop;
}

const maxCleaners = 6;

/// How many can work in one shop.
const maxPerShop = 1;

/// Somebody who works at the zoo.
class Employee {
  Employee(this.job, this.name, this.look, {this.paid = true});

  /// A new face with a name that is not [taken].
  factory Employee.random(Job job, Iterable<String> taken, Random random) {
    final free = _names.where((n) => !taken.contains(n)).toList();
    return Employee(job, free[random.nextInt(free.length)], VisitorLook.staff(job, random));
  }

  final Job job;
  final String name;
  final VisitorLook look;

  /// Whether the wage for today has been paid; nobody works without.
  bool paid;

  /// Pieces of litter picked up or customers served today.
  int done = 0;

  /// What the customers paid.
  int takings = 0;

  Map<String, Object> save() => {
        'job': job.name,
        'name': name,
        'look': look.code,
        'paid': paid,
        'done': done,
        'takings': takings,
      };

  static Employee? restore(Map<String, dynamic> data) {
    final job = Job.values.asNameMap()[data['job']];
    if (job == null) return null;
    return Employee(job, data['name'] as String, VisitorLook.decode(job, (data['look'] as List).cast<int>()),
        paid: data['paid'] as bool)
      ..done = data['done'] as int
      ..takings = data['takings'] as int;
  }
}

const _names = [
  'ต้น', 'แพร', 'นัท', 'ฝน', 'บอย', 'มะลิ', 'เก่ง', 'ฟ้า', 'โอ๊ต', 'ใบเตย', 'ข้าวปั้น', 'พลอย', 'ตูน', 'มิ้นต์', //
  'แบงค์', 'ส้ม', 'ปอนด์', 'หมิว', 'ไผ่', 'จูน', 'ก้อง', 'อุ้ม', 'น้ำหวาน', 'ภูมิ', 'ขนุน', 'ดาว',
];
