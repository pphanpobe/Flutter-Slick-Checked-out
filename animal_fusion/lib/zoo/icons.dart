import 'pixels.dart';

const _tones = {
  'k': ink,
  'r': 0xFFEF4766,
  'w': 0xFFFFD3DA,
  'd': 0xFFB52A50,
  'o': 0xFFD9C7A6,
  'O': 0xFFC2AB84,
  'b': 0xFF7D8FB3,
  'B': 0xFF5B6A90,
  'W': 0xFFFFFFFF,
  'g': 0xFFFFC83D,
  'G': 0xFFE09A1E,
  'y': 0xFFFFF0A8,
  'n': 0xFFE8A868,
  't': 0xFF58C26B,
  'T': 0xFF2F8F4A,
  'c': 0xFF5FB4E8,
  'C': 0xFF3F8ECB,
};

/// Pixel icons of the interface.
enum PixIcon {
  heart('.rr.rr./rwrrrrr/rrrrrrd/.rrrrd./..rrd../...d...'),
  noHeart('.oo.oo./ooooooo/ooooooO/.ooooO./..ooO../...O...'),
  dots('......../......../kk.kk.kk/kk.kk.kk/......../........'),
  broken('.bb.bb./bbbW.bb/bbW.bbB/.bbW.B./..bWB../...B...'),
  coin('..kkkkk../.kgggggk./kgyyyggGk/kgyggggGk/kgyggggGk/kgyggggGk/kgggggGGk/.kGGGGGk./..kkkkk..'),
  love('..kkk.kkk../.krrrkrrrk./krwwrrrrrrk/krwrrrrrrrk/krrrrrrrrdk/.krrrrrrdk./..krrrrdk../...krrdk.../....kdk..../.....k.....'),
  okay('..kkkkkkk../.kgggggggk./kgggggggggk/kggkgggkggk/kggkgggkggk/kgggggggggk/kggkkkkkggk/kgggggggggk/.kGGGGGGGk./..kkkkkkk..'),
  dislike('..kkk.kkk../.kbbbkbbbk./kbbbbWkbbbk/kbbbWkbbbbk/kbbbbWkbbBk/.kbbWkbbBk./..kbbWkBk../...kbkBk.../....kBk..../.....k.....'),
  sun('....G..../.G.....G./...GGG.../..GyyGG../G.GyGGG.G/..GGGGG../...GGG.../.G.....G./....G....'),
  moon('...ggg...../..gGG....../.gGG.....y./.gG......../gGG....y.../gGG......../gGGG....../.gGGG...gg./..gGGGGGG../...gGGGG...'),
  star('....k..../...kgk.../...kyk.../kkkygkkkk/kyyygggGk/.kgggGGk./..kggGk../.kggkGGk./.kGkkkGk./.kk...kk.'),
  paw('...kk..kk.../..knnkknnk../..knnkknnk../kk.kk..kk.kk/nnk.kkkk.knn/nnkknnnnkknn/kk.knnnnk.kk/..knnnnnnk../..knnnnnnk../..knnkknnk../...kk..kk...'),
  zoo('.....kk...../...kkrrkk.../.kkrrrrrrkk./krrrrrrrrrrk/kkkkkkkkkkkk/.kWWWWWWWWk./.kWkkkkkkWk./.kWkccCCkWk./.kWkcCCCkWk./.kWkCCCCkWk./.kkkkkkkkkk.'),
  globe('...kkkkkk.../..kctttcck../.kccttttcck./kcccttttccck/kccctttccttk/kcccctcctttk/kccccccctttk/kcccccccttck/.kccccccccCk./..kCCCCCCk../...kkkkkk...'),
  flask('..kkkkkkkk../...kWccWk.../...kWccWk.../...kWccWk.../..kWccccWk../.kWccccccWk./kWttrttttcWk/kWtttttrttWk/kWttrtttttWk/.kWWWWWWWWk./..kkkkkkkk..'),
  book('.kkkkkkkkkk./krrrrrrrrrdk/krwrrrrrrrdk/krrnrrnrrrdk/krrnrrnrrrdk/krnrrrrnrrdk/krrrnnrrrrdk/krrnnnnrrrdk/krrrrrrrrrdk/kWWWWWWWWWWk/.kkkkkkkkkk.'),
  chart('.kkkkkkkkkk./.kWWWWWWWWk./.kWkkkkkWWk./.kWWWWWWWWk./.kWWWWWrWWk./.kWWcWWrWWk./.kWWcWgrWWk./.kWtcWgrWWk./.kWtcWgrWWk./.kWWWWWWWWk./.kkkkkkkkkk.'),
  note('...kkkkkkkk/...kkkkkkkk/...kk....kk/...kk....kk/...kk....kk/.kkkk..kkkk/kkkkk.kkkkk/kkkkk.kkkkk/.kkk...kkk.'),
  noNote('rr.OOOOOOOO/rrrOOOOOOOO/.rrrO....OO/..rrr....OO/...rrr...OO/.OOOrrrOOOO/OOOOOrrrOOO/OOOOO.rrrOO/.OOO...rrr.'),
  lock('...kkkkk.../..kbbbbbk../..kbkkkbk../..kbk.kbk../.kkkkkkkkk./kgggggggGGk/kgyggkggGGk/kgyggkggGGk/kggggggGGGk/.kkkkkkkkk.'),
  undo('...k......./..kk......./.kkkkkkk.../kkkkkkkkk../.kkk...kkk./..kk....kk./...k....kk./.......kkk./..kkkkkkk../..kkkkkk...'),
  down('kkkkkkkkk/.kkkkkkk./..kkkkk../...kkk.../....k....'),
  play('kk......./kWkk...../kWWWkk.../kWWWWWkk./kWWWWWWWk/kWWWWWkk./kWWWkk.../kWkk...../kk.......'),
  disk('kkkkkkkkkk./kCkWWWWkCkk/kCkWWkWkCCk/kCkWWkWkCCk/kCkkkkkkCCk/kCCCCCCCCCk/kCkkkkkkkCk/kCkWWWWWkCk/kCkWBBBWkCk/kCkWWWWWkCk/kkkkkkkkkkk'),
  plus('...kkkk.../...kttk.../...kttk.../kkkkttkkkk/kttttttttk/kttttttttk/kkkkTTkkkk/...kTTk.../...kTTk.../...kkkk...'),
  yes('........TT/.......tTT/T.....tTT./TT...tTT../.TT.tTT.../..TTTT..../...TT.....'),
  no('dd....dd/rdd..ddr/.rddddr./..rddr../.rddddr./rdd..ddr/dd....dd'),

  // What visitors talk about.
  cute('..kkkkk../.kyyyyyk./kyyyyyyyk/kykyyykyk/krkyyykrk/kyykykyyk/.kyyyyyk./..kkkkk..'),
  gem('..kkkkk../.kWcccCk./kWccccCCk/kkkkkkkkk/kcWcccCCk/.kcWcCCk./..kcWCk../...kkk...'),
  sparkle('...G...../...G...G./..GyG.GyG/GGyWyGGG./..GyG..../...G..G../...G.GyG./......G..'),
  bulb('..kkkkk../.kyyyygk./kyWyyyggk/kyWyyyggk/.kyyyygk./..kygkk../..kbbBk../...kkk...'),
  fierce('kk.....kk/krkkkkkrk/krrrrrrdk/krkrrrkdk/krkkrkkdk/krrrrrrdk/.kWkWkWk./..kkkkk..'),
  yawn('..kkkkk../.kbbbbbk./kbbbbbbbk/kkkbbbkkk/kbbbbbbbk/kbbkkkbbk/.kbkdkbk./..kkkkk..'),
  home('....k..../...krk.../..krrrk../.krrrrrk./kkkkkkkkk/.kWWWWWk./.kWkkkWk./.kWknkWk./.kkkkkkk.'),
  gift('.kk...kk./krrk.krrk/.krrkrrk./kkkkkkkkk/kggGrggGk/kkkkkkkkk/.kggrgGk./.kggrgGk./.kkkkkkk.'),
  pair('kk.kk.kk.kk/knknk.kokok/knnnk.koook/kknkk.kkokk/knnnkrkoook/.kkkrrrkkk./.....r.....'),
  bare('BB.BBB.BB/B.......B/........./B.......B/B.......B/........./B.......B/BB.BBB.BB'),
  copy('kkkkkkk../kccccck../kckkkkkkk/kckccccck/kckccccck/kkkccccck/..kccccck/..kkkkkkk'),
  alarm('....k..../...kgk.../...kgk.../..kgkgk../..kgkgk../.kggkggk./.kggggGk./kgggkggGk/kkkkkkkkk'),
  dusk('..ggg..y./.gg....../ggg....y./ggg....../gggg...../.gggg..gg/..gggggg./...ggg...'),
  zzz('.....BBBB/.......B./......B../BBBB.BBBB/..B....../.B......./BBBB.....'),
  heat('..kkk..../..kWk.rr./..kWk..../..krk.rr./..krk..../.krrrk.r./.krwrk.../.krrrk.../..kkk....'),
  crowd('....kkk..../...knnnk.../.kkknnnkkk./knnnkkknnnk/knnnkrknnnk/.kkkrrrkkk./kbbbkrktttk/kkkkkkkkkkk'),
  fan('....k..../...kgk.../kkkkykkkk/kgyyyygGk/.kgyygGk./..kgggk../.kggkgGk./.kgk.kGk./.kk...kk.'),
  flag('kk......./kkrrrrrrk/kkrrrrrrk/kkWWWWWWk/kkWWWWWWk/kkcccccck/kkkkkkkkk/kk......./kk.......'),
  sign('kkkkkkkkk/kWWWWWWWk/kWBBBBBWk/kWWWWWWWk/kWBBBWWWk/kWWWWWWWk/kkkkkkkkk/...knk.../...knk...'),
  litter('...kkk.../kkkkkkkkk/kbbbbbbbk/kkkkkkkkk/.kbWbWbk./.kbWbWbk./.kbWbWbk./.kBBBBBk./.kkkkkkk.'),

  // The shopping square and the people who work there.
  team('...kkkkk.../..kttttWk../..ktttttkk./.kkkkkkkkkk/..knknknk../..knnnnnk../...kkkkk.../..kttWttk../.kntWWWtnk./.kntWWWtnk./.kkkkkkkkk.'),
  toilet('...c...r.../..ccc.rrr../...c...r.../..ccc.rrr../.cccccrrrrr/..cccrrrrr./..c.c.r.r../..c.c.r.r..'),
  juice('......rr./.....r.../kkkkkkkkk/kWWWWWWWk/.kGGGGGk./.kGgGGGk./.kGgGGGk./..kGGGk../..kkkkk..'),
  cone('..kkkkk../.kwwwwwk./kwWwwwwrk/kwwwwwwrk/.kkkkkkk./.knGnGnk./..knGnk../...knk.../....k....'),
  bag('...kkk.../..k...k../kkkkkkkkk/kggggggGk/kgrrgrrGk/kgrrrrrGk/kggrrrgGk/kgggrggGk/kkkkkkkkk'),
  camera('...kkkk..../kkkkkkkkkkk/kbbbbbbbbgk/kbbkkkkkbbk/kBbkWcckbBk/kBbkccCkbBk/kBBkkkkkBBk/kkkkkkkkkkk'),
  target('..kkkkk../.krrrrrk./krWWWWWrk/krWrrrWrk/krWrgrWrk/krWrrrWrk/krWWWWWrk/.krrrrrk./..kkkkk..'),
  bowl('..b...b../...b...b./..b...b../kkkkkkkkk/kgyggygGk/kkkkkkkkk/krrrrrrdk/.krrrrdk./..kkkkk..'),
  carousel('....g..../...krk.../..krWrk../.krWrWrk./krWrWrWrk/kkkkkkkkk/.k.nnk.k./.knnn.nnk/.k.n.kn.k/kkkkkkkkk'),

  ghost('..kkkkk../.kWWWWWk./kWkkWkkWk/kWkkWkkWk/kWWWWWWWk/kWWkkkWWk/kWWWWWWWk/kWkWWWkWk/.k.kkk.k.');

  const PixIcon(this._rows);
  final String _rows;

  Pix paint() => Pix.art(_rows.split('/'), _tones);
}
