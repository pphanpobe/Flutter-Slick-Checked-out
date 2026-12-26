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
  plus('...kkkk.../...kttk.../...kttk.../kkkkttkkkk/kttttttttk/kttttttttk/kkkkTTkkkk/...kTTk.../...kTTk.../...kkkk...'),
  yes('........TT/.......tTT/T.....tTT./TT...tTT../.TT.tTT.../..TTTT..../...TT.....'),
  no('dd....dd/rdd..ddr/.rddddr./..rddr../.rddddr./rdd..ddr/dd....dd');

  const PixIcon(this._rows);
  final String _rows;

  Pix paint() => Pix.art(_rows.split('/'), _tones);
}
