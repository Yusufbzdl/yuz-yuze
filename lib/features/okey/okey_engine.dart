import 'dart:math';
import '../../core/network/lan_protocol.dart';

enum TileColor { red, black, blue, yellow }

class OkeyTile {
  final String id;
  final TileColor color;
  final int number; // 1..13 (sahte okey için 0)
  final bool isFakeOkey;

  const OkeyTile({
    required this.id,
    required this.color,
    required this.number,
    this.isFakeOkey = false,
  });

  bool isJoker(OkeyTile indicator) {
    if (isFakeOkey) return false;
    final okeyNum = (indicator.number % 13) + 1;
    return color == indicator.color && number == okeyNum;
  }

  /// Sahte okey ise okey taşının değerini alır.
  (TileColor, int) effectiveValue(OkeyTile indicator) {
    if (isFakeOkey) {
      return (indicator.color, (indicator.number % 13) + 1);
    }
    return (color, number);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'color': color.name,
        'number': number,
        'isFakeOkey': isFakeOkey,
      };

  factory OkeyTile.fromJson(Map<String, dynamic> json) => OkeyTile(
        id: json['id'] as String,
        color: TileColor.values.byName(json['color'] as String),
        number: json['number'] as int,
        isFakeOkey: json['isFakeOkey'] as bool? ?? false,
      );
}

/// 14 taşlık bir Okey elinin (joker okeyler dahil) geçerli perlerle veya 7 çiftle
/// bitip bitemeyeceğini kontrol eder.
bool canWinOkeyHand(List<OkeyTile> hand14, OkeyTile indicator) {
  if (hand14.length != 14) return false;

  var jokers = 0;
  final normals = <(TileColor, int)>[];
  for (final t in hand14) {
    if (t.isJoker(indicator)) {
      jokers++;
    } else {
      normals.add(t.effectiveValue(indicator));
    }
  }

  if (_canFormSevenPairs(normals, jokers)) return true;
  return _canPartitionMelds(normals, jokers);
}

bool _canFormSevenPairs(List<(TileColor, int)> normals, int jokers) {
  final counts = <(TileColor, int), int>{};
  for (final n in normals) {
    counts[n] = (counts[n] ?? 0) + 1;
  }
  var pairs = 0;
  var singles = 0;
  for (final c in counts.values) {
    pairs += c ~/ 2;
    singles += c % 2;
  }
  if (jokers < singles) return false;
  final remainingJokers = jokers - singles;
  pairs += singles + (remainingJokers ~/ 2);
  return pairs == 7;
}

bool _canPartitionMelds(List<(TileColor, int)> normals, int jokers) {
  if (normals.isEmpty) {
    return jokers == 0 || jokers >= 3;
  }

  // Sıralama ile deterministik ilk taşı al
  normals.sort((a, b) {
    final c = a.$1.index.compareTo(b.$1.index);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });

  final first = normals.first;

  // 1) Aynı sayıdan farklı renkler grubu (3'lü veya 4'lü)
  final sameNumberColors = normals
      .where((t) => t.$2 == first.$2)
      .map((t) => t.$1)
      .toSet()
      .toList();

  for (final targetSize in [3, 4]) {
    final availableColors = sameNumberColors.length;
    final neededJokers = targetSize - availableColors;
    if (neededJokers >= 0 && neededJokers <= jokers && availableColors >= 1) {
      // En az `first.$1` dahil `min(targetSize, availableColors)` renk seç
      final usedColors = <TileColor>[first.$1];
      for (final c in sameNumberColors) {
        if (usedColors.length == targetSize) break;
        if (c != first.$1) usedColors.add(c);
      }
      if (usedColors.length + neededJokers == targetSize) {
        final next = List<(TileColor, int)>.from(normals);
        for (final c in usedColors) {
          next.remove((c, first.$2));
        }
        if (_canPartitionMelds(next, jokers - neededJokers)) return true;
      }
    }
  }

  // 2) Aynı renk ardışık seri (3..13 uzunluk, 12-13-1 dahil)
  final color = first.$1;
  final startNum = first.$2;

  // Eğer ilk taş 1 ise, 12-13-1 (veya jokerli 12-13-1) serisi içinde kullanılmasını da dene
  if (startNum == 1) {
    var usedJokers = 0;
    final toRemove = <(TileColor, int)>[(color, 1)];
    for (final req in [12, 13]) {
      final candidate = (color, req);
      if (normals.contains(candidate)) {
        toRemove.add(candidate);
      } else {
        usedJokers++;
      }
    }
    if (usedJokers <= jokers) {
      final next = List<(TileColor, int)>.from(normals);
      for (final item in toRemove) {
        next.remove(item);
      }
      if (_canPartitionMelds(next, jokers - usedJokers)) return true;
    }
  }

  for (var len = 3; len <= 13; len++) {
    // 13'ten sonra 1 gelebilir ama 1'den sonra 2'ye devam edemez (12-13-1 sınırı)
    if (startNum + len - 1 > 14) break;
    var usedJokers = 0;
    final toRemove = <(TileColor, int)>[];
    var valid = true;
    for (var offset = 0; offset < len; offset++) {
      final rawNum = startNum + offset;
      final numVal = rawNum == 14 ? 1 : rawNum;
      final candidate = (color, numVal);
      if (normals.contains(candidate) && !toRemove.contains(candidate)) {
        toRemove.add(candidate);
      } else {
        usedJokers++;
        if (usedJokers > jokers) {
          valid = false;
          break;
        }
      }
    }
    if (valid) {
      final next = List<(TileColor, int)>.from(normals);
      for (final item in toRemove) {
        next.remove(item);
      }
      if (_canPartitionMelds(next, jokers - usedJokers)) return true;
    }
  }

  return false;
}

class OkeyEngine {
  final List<LanPlayer> players;
  final Random _rng;

  final List<OkeyTile> _deck = [];
  final Map<String, List<OkeyTile>> _hands = {};
  final Map<String, List<OkeyTile>> _discards = {};
  late OkeyTile _indicator;

  int _turnIndex = 0;
  bool _hasDrawnThisTurn = true; // İlk oyuncu 15 taşla başlar, çekmeden atar
  String? _winnerId;
  bool _isDraw = false;
  String _lastEvent = 'Okey başladı! İlk oyuncu taş atacak.';

  OkeyEngine({required this.players, Random? rng}) : _rng = rng ?? Random() {
    _setup();
  }

  void _setup() {
    var seq = 0;
    for (var copy = 0; copy < 2; copy++) {
      for (final color in TileColor.values) {
        for (var num = 1; num <= 13; num++) {
          _deck.add(OkeyTile(id: 't_${seq++}', color: color, number: num));
        }
      }
    }
    _deck.add(
      OkeyTile(
        id: 't_${seq++}',
        color: TileColor.red,
        number: 0,
        isFakeOkey: true,
      ),
    );
    _deck.add(
      OkeyTile(
        id: 't_${seq++}',
        color: TileColor.black,
        number: 0,
        isFakeOkey: true,
      ),
    );
    _deck.shuffle(_rng);

    // Gösterge sahte okey olmasın
    final indIdx = _deck.indexWhere((t) => !t.isFakeOkey);
    _indicator = _deck.removeAt(indIdx);

    for (var i = 0; i < players.length; i++) {
      final count = i == 0 ? 15 : 14;
      _hands[players[i].id] = [
        for (var j = 0; j < count; j++) _deck.removeLast(),
      ];
      _discards[players[i].id] = [];
    }
  }

  LanPlayer get currentPlayer => players[_turnIndex];
  OkeyTile get indicator => _indicator;
  bool get hasDrawnThisTurn => _hasDrawnThisTurn;
  String? get winnerId => _winnerId;
  int get deckCount => _deck.length;

  List<OkeyTile> handOf(String playerId) => _hands[playerId] ?? const [];

  /// Sıradaki oyuncunun solundaki (önceki) oyuncunun attığı son taş.
  OkeyTile? get previousPlayerDiscard {
    final prevIdx = (_turnIndex - 1 + players.length) % players.length;
    final pile = _discards[players[prevIdx].id];
    if (pile == null || pile.isEmpty) return null;
    return pile.last;
  }

  bool drawFromDeck(String playerId) {
    if (_winnerId != null ||
        currentPlayer.id != playerId ||
        _hasDrawnThisTurn ||
        _deck.isEmpty) {
      return false;
    }
    _hands[playerId]!.add(_deck.removeLast());
    _hasDrawnThisTurn = true;
    _lastEvent = '${currentPlayer.name} ortadan taş çekti.';
    return true;
  }

  bool drawFromPreviousDiscard(String playerId) {
    if (_winnerId != null ||
        currentPlayer.id != playerId ||
        _hasDrawnThisTurn) {
      return false;
    }
    final prevIdx = (_turnIndex - 1 + players.length) % players.length;
    final pile = _discards[players[prevIdx].id]!;
    if (pile.isEmpty) return false;
    _hands[playerId]!.add(pile.removeLast());
    _hasDrawnThisTurn = true;
    _lastEvent = '${currentPlayer.name} yandan taş aldı.';
    return true;
  }

  bool discardTile(String playerId, String tileId, {bool declareWin = false}) {
    if (_winnerId != null ||
        currentPlayer.id != playerId ||
        !_hasDrawnThisTurn) {
      return false;
    }
    final hand = _hands[playerId]!;
    final idx = hand.indexWhere((t) => t.id == tileId);
    if (idx < 0) return false;

    if (declareWin) {
      final remaining14 = List<OkeyTile>.from(hand)..removeAt(idx);
      if (!canWinOkeyHand(remaining14, _indicator)) {
        _lastEvent = '${currentPlayer.name} bitmeye çalıştı ama eli geçerli değil!';
        return true;
      }
      final thrown = hand.removeAt(idx);
      _discards[playerId]!.add(thrown);
      _winnerId = playerId;
      _lastEvent = '${currentPlayer.name} EL AÇTI VE KAZANDI!';
      return true;
    }

    final thrown = hand.removeAt(idx);
    _discards[playerId]!.add(thrown);
    _lastEvent = '${currentPlayer.name} taş attı.';
    _turnIndex = (_turnIndex + 1) % players.length;
    _hasDrawnThisTurn = false;
    if (_deck.isEmpty && previousPlayerDiscard == null) {
      _isDraw = true;
      _lastEvent = 'Deste bitti! El berabere sonuçlandı.';
    }
    return true;
  }

  bool get isDraw => _isDraw;

  Map<String, dynamic> toStateJson() => {
        'players': players.map((p) => p.toJson()).toList(),
        'indicator': _indicator.toJson(),
        'deckCount': _deck.length,
        'turnPlayerId': currentPlayer.id,
        'hasDrawnThisTurn': _hasDrawnThisTurn,
        'winnerId': _winnerId,
        'isDraw': _isDraw,
        'lastEvent': _lastEvent,
        'hands': {
          for (final p in players)
            p.id: (_hands[p.id] ?? []).map((t) => t.toJson()).toList(),
        },
        'topDiscards': {
          for (final p in players)
            p.id: (_discards[p.id]?.isNotEmpty ?? false)
                ? _discards[p.id]!.last.toJson()
                : null,
        },
      };
}
