import '../creature.dart';
import '../species.dart';
import 'zoo.dart';

/// Animals that belong together, both in neighbouring pens and in a
/// visitor's heart.
enum Family {
  dog('หมากับญาติ ๆ', 'golden husky corgi poodle pug dalmatian chihuahua shepherd samoyed wolf fox fennec arcticfox'),
  // Hyenas are closer to cats than to dogs.
  cat('แมวกับญาติ ๆ', 'tabby siamese persian lion cheetah leopard tiger jaguar lynx snowleopard hyena'),
  ape('ลิง', 'baboon gorilla chimp orangutan lemur'),
  bear('หมี', 'bear panda polarbear'),
  bird(
      'นก',
      'rooster hen duck goose ostrich vulture hoopoe peacock macaw toucan hornbill hummingbird quetzal eagle owl '
          'penguin cockatoo kiwi pelican flamingo swan crane'),
  hoofed('สัตว์มีกีบ',
      'horse cow buffalo sheep pig llama zebra giraffe gazelle camel warthog oryx okapi deer boar ibex bison moose'),
  giant('สัตว์ตัวใหญ่', 'elephant hippo rhino tapir triceratops'),
  small('สัตว์ตัวเล็ก', 'rabbit hamster guineapig meerkat squirrel skunk porcupine armadillo redpanda sloth beaver otter'),
  aussie('สัตว์ออสเตรเลีย', 'kangaroo koala platypus'),
  crawler('งู เต่า กบ', 'chameleon iguana cobra komodo tortoise seaturtle crocodile frog axolotl'),
  sea(
      'สัตว์ทะเลและปลา',
      'goldfish shark orca dolphin narwhal humpback whaleshark manta sailfish lionfish clownfish pufferfish seahorse '
          'octopus bettafish crab sealion'),
  bug('แมลง', 'butterfly ladybug');

  const Family(this.label, this._ids);
  final String label;
  final String _ids;

  static final _of = {for (final f in values) for (final id in f._ids.split(' ')) id: f};

  static Family of(Species s) => _of[s.id]!;
}

/// Animals that some visitors are afraid of.
enum Fear {
  snakes('งูกับกิ้งก่า', {'cobra', 'komodo', 'iguana', 'chameleon'}),
  bugs('แมลง', {'butterfly', 'ladybug'}),
  sharks('ฉลาม', {'shark', 'whaleshark'}),
  frogs('กบ', {'frog'}),
  bigBirds('นกตัวใหญ่', {'ostrich', 'vulture', 'eagle', 'pelican'});

  const Fear(this.label, this._ids);
  final String label;
  final Set<String> _ids;

  bool of(Creature c) => c.parents.any((s) => _ids.contains(s.id));
}

/// Where tourists come from: the animals their country is known for, and the
/// flag they carry.
enum Nation {
  thailand('ไทย', {'elephant', 'siamese', 'bettafish'}, 'rrrrrrrrr/wwwwwwwww/bbbbbbbbb/bbbbbbbbb/wwwwwwwww/rrrrrrrrr'),
  china('จีน', {'panda'}, 'rryrrrrrr/ryyyrrrrr/rryrrrrrr/rrrrrrrrr/rrrrrrrrr/rrrrrrrrr'),
  japan('ญี่ปุ่น', {'crane'}, 'wwwwwwwww/wwwrrrwww/wwrrrrrww/wwrrrrrww/wwwrrrwww/wwwwwwwww'),
  india('อินเดีย', {'tiger', 'peacock'}, 'ooooooooo/ooooooooo/wwwwbwwww/wwwwbwwww/ggggggggg/ggggggggg'),
  indonesia('อินโดนีเซีย', {'komodo'}, 'rrrrrrrrr/rrrrrrrrr/rrrrrrrrr/wwwwwwwww/wwwwwwwww/wwwwwwwww'),
  philippines('ฟิลิปปินส์', {'buffalo'}, 'wbbbbbbbb/wwbbbbbbb/wywbbbbbb/wywrrrrrr/wwrrrrrrr/wrrrrrrrr'),
  australia('ออสเตรเลีย', {'kangaroo'}, 'wrwbbbbbb/rrrbbbwbb/wrwbbbbbb/bbbbbwbwb/bwbbbbbbb/bbbbbbwbb'),
  newZealand('นิวซีแลนด์', {'kiwi'}, 'wrwbbbbbb/rrrbbbrbb/wrwbbbbbb/bbbbbrbrb/bbbbbbbbb/bbbbbbrbb'),
  usa('สหรัฐอเมริกา', {'eagle', 'bison'}, 'bwbwrrrrr/wbwbwwwww/bwbwrrrrr/wwwwwwwww/rrrrrrrrr/wwwwwwwww'),
  canada('แคนาดา', {'beaver'}, 'rrwwwwwrr/rrwwrwwrr/rrwrrrwrr/rrwrrrwrr/rrwwrwwrr/rrwwwwwrr'),
  brazil('บราซิล', {'jaguar'}, 'ggggygggg/ggyyyyygg/gyybbbyyg/gyybbbyyg/ggyyyyygg/ggggygggg'),
  costaRica('คอสตาริกา', {'sloth'}, 'bbbbbbbbb/wwwwwwwww/rrrrrrrrr/rrrrrrrrr/wwwwwwwww/bbbbbbbbb'),
  guatemala('กัวเตมาลา', {'quetzal'}, 'ssswwwsss/ssswwwsss/ssswgwsss/ssswgwsss/ssswwwsss/ssswwwsss'),
  france('ฝรั่งเศส', {'rooster'}, 'bbbwwwrrr/bbbwwwrrr/bbbwwwrrr/bbbwwwrrr/bbbwwwrrr/bbbwwwrrr'),
  england('อังกฤษ', {'lion'}, 'wwwwrwwww/wwwwrwwww/rrrrrrrrr/rrrrrrrrr/wwwwrwwww/wwwwrwwww'),
  sweden('สวีเดน', {'moose'}, 'bbbybbbbb/bbbybbbbb/yyyyyyyyy/yyyyyyyyy/bbbybbbbb/bbbybbbbb'),
  finland('ฟินแลนด์', {'bear'}, 'wwwbwwwww/wwwbwwwww/bbbbbbbbb/bbbbbbbbb/wwwbwwwww/wwwbwwwww'),
  tanzania('แทนซาเนีย', {'giraffe'}, 'gggggggyk/gggggykky/gggykkyss/ggykkysss/ykkysssss/kysssssss'),
  madagascar('มาดากัสการ์', {'lemur'}, 'wwwrrrrrr/wwwrrrrrr/wwwrrrrrr/wwwgggggg/wwwgggggg/wwwgggggg'),
  qatar('กาตาร์', {'oryx'}, 'wwwmmmmmm/wwwwmmmmm/wwwmmmmmm/wwwwmmmmm/wwwmmmmmm/wwwwmmmmm');

  const Nation(this.label, this._ids, this.flag);
  final String label;
  final Set<String> _ids;

  /// Rows of coloured pixels.
  final String flag;

  bool of(Creature c) => c.parents.any((s) => _ids.contains(s.id));
}

Set<String> _set(String ids) => ids.split(' ').toSet();

final _cute = _set('golden corgi poodle pug chihuahua samoyed tabby persian rabbit hamster guineapig duck lemur sloth '
    'panda redpanda squirrel koala penguin arcticfox fennec otter axolotl clownfish seahorse meerkat kiwi');
final _fierce =
    _set('lion leopard tiger jaguar snowleopard hyena wolf bear polarbear crocodile komodo cobra shark orca triceratops');
final _hunters = _set('lion cheetah leopard tiger jaguar snowleopard lynx hyena wolf fox bear polarbear crocodile komodo '
    'cobra eagle shark orca');
final _hunted = _set('rabbit hamster guineapig sheep pig rooster hen duck goose gazelle zebra deer squirrel meerkat okapi '
    'frog goldfish clownfish seahorse bettafish penguin sealion ibex llama');

/// Animals whose own page of facts says that they are up at night.
final _nocturnal = _set('hamster leopard frog skunk porcupine owl tapir kiwi fennec');

/// Thick coats made for cold places.
final _coldLovers = _set('polarbear penguin arcticfox snowleopard sealion husky samoyed moose ibex bison wolf lynx');

/// Things to climb on, chase and show off with.
const playthings = {Decor.toy, Decor.swing, Decor.slide};

/// Dark places where a night animal stays awake by day.
const dens = {Decor.house, Decor.tent};

/// What keeps the midday sun off.
const shade = {Decor.tree, Decor.pond, Decor.fountain, Decor.house, Decor.tent, Decor.snowman};

const _familyLikes = {
  Family.dog: {Decor.toy, Decor.house, Decor.slide},
  Family.cat: {Decor.toy, Decor.tree, Decor.house},
  Family.ape: {Decor.swing, Decor.tree, Decor.basket},
  Family.bear: {Decor.log, Decor.swing},
  Family.bird: {Decor.tree, Decor.fountain},
  Family.hoofed: {Decor.flowers, Decor.basket},
  Family.giant: {Decor.pond, Decor.fountain, Decor.basket},
  Family.small: {Decor.log, Decor.mushroom, Decor.basket, Decor.house},
  Family.aussie: {Decor.tree, Decor.log},
  Family.crawler: {Decor.log, Decor.pond, Decor.mushroom},
  Family.sea: {Decor.fountain, Decor.pond},
  Family.bug: {Decor.flowers, Decor.mushroom},
};

final _alsoLikes = {
  Decor.pond: _set('duck goose swan flamingo pelican crane buffalo otter beaver platypus polarbear penguin'),
  Decor.swing: _set('macaw cockatoo redpanda sloth'),
  Decor.slide: _set('panda polarbear penguin otter sealion dolphin orca'),
  Decor.toy: _set('panda elephant dolphin sealion octopus'),
  Decor.log: _set('boar warthog'),
  Decor.basket: _set('toucan hornbill macaw cockatoo tortoise iguana panda kangaroo'),
  Decor.tent: _set('camel oryx fennec meerkat ostrich gazelle'),
  Decor.flowers: _set('hummingbird rabbit tortoise'),
  Decor.tree: _set('giraffe panda redpanda squirrel sloth chameleon iguana frog'),
};

/// The decorations that suit one species.
final _likes = {
  for (final s in allSpecies)
    s: {
      ..._familyLikes[Family.of(s)]!,
      for (final MapEntry(key: item, value: ids) in _alsoLikes.entries) if (ids.contains(s.id)) item,
      if (s.region == Region.farm) Decor.windmill,
      if (_coldLovers.contains(s.id)) Decor.snowman,
      if (_cute.contains(s.id)) Decor.balloons,
      if (s.rarity >= 3) Decor.statue,
    },
};

/// What there is to see in an animal. A hybrid looks like the parent that
/// gives its shape and takes after both in the rest.
extension Traits on Creature {
  List<Species> get parents => [shape, ?coat];

  Set<Family> get families => {for (final s in parents) Family.of(s)};

  bool get isCute => _cute.contains(shape.id);
  bool get isFierce => _fierce.contains(shape.id);
  bool get isClever => brain >= 9;

  bool get isHunter => _hunters.contains(shape.id);
  bool get isHunted => _hunted.contains(shape.id);
  bool get isNocturnal => _nocturnal.contains(shape.id);
  bool get lovesCold => _coldLovers.contains(shape.id);

  /// Has a parent that is hard to find.
  bool get isRare => parents.any((s) => s.rarity >= 3);

  bool likes(Decor item) => parents.any((s) => _likes[s]!.contains(item));

  /// Neighbours of the same kind, or from one family tree.
  bool isKinOf(Creature other) =>
      families.intersection(other.families).isNotEmpty || parents.toSet().intersection(other.parents.toSet()).isNotEmpty;
}
