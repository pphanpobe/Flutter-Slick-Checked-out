import 'species.dart';

/// An animal described by which species each of its parts comes from.
/// A pure animal has the same species in every slot.
class Creature {
  const Creature({required this.head, required this.body, required this.coat, required this.mark, required this.tail, required this.back});

  const Creature.pure(Species s) : this(head: s, body: s, coat: s, mark: s, tail: s, back: s);

  /// Returns null for data that no longer matches a known species.
  static Creature? decode(String code) {
    final parts = code.split('.').map((id) => speciesById[id]).toList();
    if (parts.length != 6 || parts.contains(null)) return null;
    final p = parts.cast<Species>();
    return Creature(head: p[0], body: p[1], coat: p[2], mark: p[3], tail: p[4], back: p[5]);
  }

  final Species head, body, coat, mark, tail, back;

  List<Species> get slots => [head, body, coat, mark, tail, back];

  String get code => slots.map((s) => s.id).join('.');

  Set<Species> get ancestors => slots.toSet();

  bool get isPure => ancestors.length == 1;

  String get name {
    if (isPure) return head.name;
    // A repeated fusion can end up with one species' head and body.
    final stem = head == body ? head.name : '${head.front}${body.end}';
    final extra = ancestors.difference({head, body});
    return extra.isEmpty && head != body ? stem : '$stem ลาย${(extra.isEmpty ? mark : extra.first).front}';
  }

  int get power => body.power;
  int get speed => tail.speed;
  int get brain => head.brain;
  int get tough => coat.tough;

  @override
  bool operator ==(Object other) => other is Creature && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// Fuses [a] and [b]. The result is always the same for the same ordered pair;
/// swapping them gives a different animal.
Creature fuse(Creature a, Creature b) {
  final h = _hash('${a.code}+${b.code}');
  // With the same body shape, A's coat would make the result look just like A.
  final coatFromA = h & 1 == 0 && a.body.look.body != b.body.look.body;
  final aHasBack = a.back.look.back != Back.none;
  final bHasBack = b.back.look.back != Back.none;
  final backFromA = aHasBack && (!bHasBack || h & 2 == 0);
  return Creature(
    head: a.head,
    body: b.body,
    coat: coatFromA ? a.coat : b.coat,
    mark: coatFromA ? b.mark : a.mark,
    tail: b.tail.look.tail == Tail.none ? a.tail : b.tail,
    back: backFromA ? a.back : b.back,
  );
}

/// FNV-1a: unlike String.hashCode, stable across app versions.
int _hash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h ^ (h >> 15);
}
