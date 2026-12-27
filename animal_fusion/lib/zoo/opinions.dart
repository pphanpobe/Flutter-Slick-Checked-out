import 'dart:math';

import '../creature.dart';
import 'icons.dart';
import 'traits.dart';
import 'zoo.dart';

/// The things visitors notice about a pen and the path in front of it.
enum Topic {
  cute(PixIcon.cute, like: 'น่ารักจนเด็ก ๆ หลง'),
  rare(PixIcon.gem, like: 'เป็นสัตว์หายาก'),
  novel(PixIcon.sparkle, like: 'ลูกผสมใหม่ เพิ่งเคยเห็น'),
  clever(PixIcon.bulb, like: 'ฉลาด ทำท่าให้ดูด้วย'),
  fierce(PixIcon.fierce,
      like: 'ดุเท่ ตื่นเต้นดี', dislike: 'หน้าดุ เด็กกลัว', fix: 'ใส่ลูกบอล ชิงช้า หรือสไลเดอร์ มันจะดูใจดีขึ้น'),
  seenOften(PixIcon.yawn, dislike: 'เห็นบ่อยแล้ว', fix: 'สลับคอก เปลี่ยนตัว หรือเปลี่ยนของแต่ง'),
  zone(PixIcon.home, like: 'อยู่ถูกโซน', dislike: 'อยู่ผิดโซน', fix: 'ย้ายไปโซนที่มันชอบ'),
  gear(PixIcon.gift, like: 'ของแต่งถูกใจสัตว์'),
  kin(PixIcon.pair, like: 'คอกข้าง\u00A0ๆ เป็นพวกเดียวกัน'),
  bare(PixIcon.bare, dislike: 'คอกโล่งไป', fix: 'ใส่ของแต่งให้ถึง 2 อย่าง'),
  copycat(PixIcon.copy, dislike: 'ของแต่งซ้ำกับคอกข้าง\u00A0ๆ', fix: 'เปลี่ยนของแต่งให้ต่างกัน'),
  scared(PixIcon.alarm, dislike: 'สัตว์กลัวตัวที่อยู่คอกข้าง\u00A0ๆ', fix: 'ย้ายตัวใดตัวหนึ่งไปคอกอื่น'),
  nightLife(PixIcon.dusk, like: 'ตอนเย็นได้เห็นสัตว์กลางคืนตื่น'),
  asleep(PixIcon.zzz, dislike: 'กลางวันสัตว์หลับ', fix: 'ใส่บ้านไม้หรือเต็นท์ให้มืด มันจะตื่นให้ดู'),
  hot(PixIcon.heat, dislike: 'ตอนเที่ยงสัตว์ร้อน', fix: 'ใส่ต้นไม้ บ่อน้ำ หรือน้ำพุ'),
  crowded(PixIcon.crowd, dislike: 'คนแน่น มองไม่เห็น', fix: 'วางสัตว์เพิ่มในโซนนี้ คนจะได้กระจาย'),
  litter(PixIcon.litter, dislike: 'มีขยะเกลื่อน', fix: 'แตะที่ขยะเพื่อเก็บเอง หรือจ้างพนักงานทำความสะอาด'),
  favourite(PixIcon.fan, like: 'เจอสัตว์ตัวโปรด'),
  homeland(PixIcon.flag, like: 'เจอสัตว์ประจำชาติของเขา'),
  learned(PixIcon.sign, like: 'ได้ความรู้จากป้าย'),
  afraid(PixIcon.ghost, dislike: 'กลัวสัตว์ชนิดนี้', fix: 'อ่านเรื่องของมันแล้วขึ้นป้าย คนรู้จักแล้วจะไม่กลัว');

  const Topic(this.icon, {this.like, this.dislike, this.fix});

  final PixIcon icon;

  /// What it is called when it pleases, or null if it never does.
  final String? like;
  final String? dislike;

  /// What the player can do about the dislike.
  final String? fix;
}

/// One thing that is good or bad about a pen.
class Opinion {
  const Opinion(this.topic, this.good, {this._text, this._fix, this.from = 0, this.until = 24, this.weight = 1});

  final Topic topic;
  final bool good;
  final String? _text;
  final String? _fix;

  /// Hours of the day in which it holds.
  final double from;
  final double until;

  /// How much it matters to whoever says it; nothing that only some visitors
  /// care about counts for the hearts of a pen.
  final int weight;

  String get text => _text ?? (good ? topic.like : topic.dislike)!;
  String? get fix => good ? null : _fix ?? topic.fix;
  int get points => good ? weight : -weight;

  bool holdsAt(double hour) => hour >= from && hour < until;
}

extension Opinions on Pen {
  /// What anybody could say about [c] living here.
  List<Opinion> opinionsOn(Creature c) {
    final items = decor, next = neighbour, beside = next?.animal == c ? null : next?.animal;
    final suited = items.where(c.likes).firstOrNull, home = c.homes.contains(zone), days = daysHere(c);
    return [
      home
          ? const Opinion(Topic.zone, true)
          : Opinion(Topic.zone, false, text: 'อยู่ผิดโซน', fix: 'ย้ายไป${c.homes.map((z) => z.label).join('หรือ')}'),
      if (suited != null) Opinion(Topic.gear, true, text: 'มี${suited.labelIn(zone)}ที่มันชอบ'),
      if (items.length < 2) const Opinion(Topic.bare, false),
      if (beside != null) ...[
        if (items.intersection(next!.decor).length > 1) const Opinion(Topic.copycat, false),
        if (c.isHunted && beside.isHunter)
          Opinion(Topic.scared, false, text: 'กลัว${beside.name}ที่อยู่ข้าง\u00A0ๆ')
        else if (c.isKinOf(beside))
          Opinion(Topic.kin, true, text: 'อยู่ข้าง${beside.name} พวกเดียวกัน'),
      ],
      if (c.isRare) const Opinion(Topic.rare, true),
      if (zoo?.isNovel(c) ?? !c.isPure) const Opinion(Topic.novel, true),
      if (c.isClever && items.any(playthings.contains)) const Opinion(Topic.clever, true),
      if (c.isCute) const Opinion(Topic.cute, true),
      if (zoo?.hasSign(c) ?? false) const Opinion(Topic.learned, true),
      if (days >= staleAfter) Opinion(Topic.seenOften, false, text: 'อยู่คอกนี้มา $days วัน คนเห็นบ่อยแล้ว'),
      if (napsByDay(c)) const Opinion(Topic.asleep, false, until: wakingHour),
      if (c.lovesCold && home && zone != Zone.snow && zone != Zone.lake && !items.any(shade.contains))
        const Opinion(Topic.hot, false, from: 11, until: 15),
      if (c.isNocturnal) const Opinion(Topic.nightLife, true, from: wakingHour, weight: 0),
      if (c.isFierce) Opinion(Topic.fierce, items.any(playthings.contains), weight: 0),
    ];
  }

  /// 1 to 5 hearts.
  int heartsFor(Creature c) => opinionsOn(c).fold(1, (sum, o) => sum + o.points).clamp(1, 5);

  /// What would make [c] more popular here, the easiest first.
  List<String> hintsFor(Creature c) => [
        if (!decor.any(c.likes))
          'ของแต่งที่มันชอบ: ${Decor.values.where(c.likes).take(4).map((d) => d.labelIn(zone)).join(' ')}',
        if (zoo case final zoo? when !zoo.hasSign(c)) 'อ่านเรื่องของมันแล้วขึ้นป้ายความรู้',
        if (c.isClever && !decor.any(playthings.contains)) 'มันฉลาด ใส่ลูกบอล ชิงช้า หรือสไลเดอร์ แล้วจะทำท่าให้ดู',
      ];
}

/// What one visitor is like.
class Taste {
  const Taste({this.child = false, this.brave = false, this.nation, this.favourite, this.fear});

  /// Somebody at random. People like to go where there is something for them,
  /// so many come because of the animals that are [here].
  factory Taste.random(Random r, Iterable<Creature> here, {required bool child}) {
    T? pick<T>(double chance, List<T> all, bool Function(T) atHome) {
      if (r.nextDouble() >= chance) return null;
      final known = all.where(atHome).toList(), from = known.isEmpty || r.nextDouble() < .4 ? all : known;
      return from[r.nextInt(from.length)];
    }

    final nation = pick(.15, Nation.values, (n) => here.any(n.of));
    return Taste(
      child: child,
      brave: !child && r.nextBool(),
      nation: nation,
      favourite: nation == null ? pick(.35, Family.values, (f) => here.any((c) => c.families.contains(f))) : null,
      fear: pick(.12, Fear.values, (f) => here.any(f.of)),
    );
  }

  final bool child;

  /// Likes a thrill.
  final bool brave;
  final Nation? nation;
  final Family? favourite;
  final Fear? fear;

  /// Has come for [c].
  bool longsFor(Creature c) => (nation?.of(c) ?? false) || c.families.contains(favourite);

  /// Everything this visitor could think of the animal in [pen] at [hour];
  /// what matters most to them comes first.
  List<Opinion> thoughtsOn(Pen pen, double hour, {bool crowded = false}) {
    final c = pen.animal!, asleep = pen.sleepsAt(hour);
    return [
      if (nation?.of(c) ?? false) Opinion(Topic.homeland, true, text: 'เจอสัตว์ประจำชาติ${nation!.label}', weight: 2),
      if (c.families.contains(favourite)) const Opinion(Topic.favourite, true, weight: 2),
      if (fear case final fear? when fear.of(c) && !(pen.zoo?.hasSign(c) ?? false))
        Opinion(Topic.afraid, false, text: 'กลัว${fear.label}', weight: 2),
      if (crowded && child) const Opinion(Topic.crowded, false),
      if (pen.zoo?.isDirty(pen.zone) ?? false) const Opinion(Topic.litter, false),
      for (final o in pen.opinionsOn(c))
        if (o.holdsAt(hour))
          switch (o.topic) {
            Topic.cute when !child => null,
            Topic.fierce when child => o.good ? null : const Opinion(Topic.fierce, false),
            Topic.fierce => brave && !asleep ? const Opinion(Topic.fierce, true) : null,
            Topic.clever when asleep => null,
            Topic.nightLife => const Opinion(Topic.nightLife, true),
            _ => o,
          },
    ].nonNulls.toList();
  }
}

/// What a visitor made of a pen: two or three things that struck them.
class Verdict {
  Verdict._(this.animal, this.said) : mood = _moodOf(said);

  factory Verdict(Pen pen, Taste taste, double hour, Random random, {bool crowded = false}) {
    final all = taste.thoughtsOn(pen, hour, crowded: crowded), most = 2 + random.nextInt(2);
    // What is special about a pen strikes people more than what every good pen
    // has.
    final notice = {
      for (final o in all) o: o.weight > 1 ? 2 : pow(random.nextDouble(), _everyday.contains(o.topic) ? 1 : 1 / 3),
    };
    all.sort((a, b) => notice[b]!.compareTo(notice[a]!));
    return Verdict._(pen.animal!, all.take(most).toList());
  }

  static const _everyday = {Topic.zone, Topic.gear, Topic.learned};

  static Mood _moodOf(List<Opinion> said) => switch (said.fold(0, (sum, o) => sum + o.points)) {
        >= 2 => Mood.love,
        < 0 => Mood.dislike,
        // Undecided, so what struck them first tips the scales.
        0 when said.isNotEmpty && !said.first.good => Mood.dislike,
        _ => Mood.okay,
      };

  final Creature animal;
  final List<Opinion> said;
  final Mood mood;

  /// The thing they talk about most, if they feel strongly either way.
  Topic? get mainTopic =>
      mood == Mood.okay ? null : said.firstWhere((o) => o.good == (mood == Mood.love)).topic;
}
