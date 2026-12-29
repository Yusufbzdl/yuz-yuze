import 'dart:math';
import '../../core/network/lan_protocol.dart';
import '../bluff/bluff_engine.dart';

/// Klasik Türk kart oyunu: Pişti (2 veya 4 kişi, 52'lik deste).
class PistiEngine {
  final List<LanPlayer> players;
  final Random _rng;

  final List<PlayingCard> _deck = [];
  final List<PlayingCard> _table = [];
  final Map<String, List<PlayingCard>> _hands = {};
  final Map<String, int> _scores = {};
  final Map<String, int> _capturedCounts = {};

  int _turnIndex = 0;
  String? _lastCapturerId;
  String? _winnerId;
  String _lastEvent = 'Pişti başladı!';

  PistiEngine({required this.players, Random? rng}) : _rng = rng ?? Random() {
    _setup();
  }

  void _setup() {
    var seq = 0;
    for (final s in Suit.values) {
      for (var r = 1; r <= 13; r++) {
        _deck.add(PlayingCard(id: 'p_${seq++}', suit: s, rank: r));
      }
    }
    _deck.shuffle(_rng);

    for (final p in players) {
      _hands[p.id] = [];
      _scores[p.id] = 0;
      _capturedCounts[p.id] = 0;
    }

    for (var i = 0; i < 4; i++) {
      _table.add(_deck.removeLast());
    }
    _dealFourEach();
  }

  void _dealFourEach() {
    if (_deck.isEmpty) return;
    for (final p in players) {
      for (var i = 0; i < 4 && _deck.isNotEmpty; i++) {
        _hands[p.id]!.add(_deck.removeLast());
      }
    }
  }

  LanPlayer get currentPlayer => players[_turnIndex];
  List<PlayingCard> handOf(String id) => _hands[id] ?? const [];
  PlayingCard? get topTableCard => _table.isNotEmpty ? _table.last : null;
  int get tableCount => _table.length;
  int get deckCount => _deck.length;
  int scoreOf(String id) => _scores[id] ?? 0;
  String? get winnerId => _winnerId;

  bool playCard(String playerId, String cardId) {
    if (_winnerId != null || currentPlayer.id != playerId) return false;
    final hand = _hands[playerId]!;
    final idx = hand.indexWhere((c) => c.id == cardId);
    if (idx < 0) return false;

    final played = hand.removeAt(idx);
    final top = topTableCard;

    if (top != null && (played.rank == top.rank || played.rank == 11)) {
      final isPisti = _table.length == 1 && played.rank == top.rank;
      _table.add(played);

      var pts = isPisti ? 10 : 0;
      for (final c in _table) {
        if (c.rank == 1 || c.rank == 11) pts += 1;
        if (c.suit == Suit.clubs && c.rank == 2) pts += 2;
        if (c.suit == Suit.diamonds && c.rank == 10) pts += 3;
      }

      _scores[playerId] = (_scores[playerId] ?? 0) + pts;
      _capturedCounts[playerId] =
          (_capturedCounts[playerId] ?? 0) + _table.length;
      _lastCapturerId = playerId;
      _lastEvent = isPisti
          ? 'PİŞTİ!! ${currentPlayer.name} +$pts puan aldı!'
          : '${currentPlayer.name} yerdeki ${_table.length} kartı topladı (+$pts).';
      _table.clear();
    } else {
      _table.add(played);
      _lastEvent = '${currentPlayer.name} ${played.rankLabel}${played.suitSymbol} attı.';
    }

    _turnIndex = (_turnIndex + 1) % players.length;

    // Tüm eller boşsa yeniden 4'er dağıt veya oyunu bitir
    if (players.every((p) => _hands[p.id]!.isEmpty)) {
      if (_deck.isNotEmpty) {
        _dealFourEach();
      } else {
        // Kalan yer kartları son alana gider
        if (_table.isNotEmpty && _lastCapturerId != null) {
          _capturedCounts[_lastCapturerId!] =
              (_capturedCounts[_lastCapturerId!] ?? 0) + _table.length;
          _table.clear();
        }
        // Kart çoğunluğu +3 puan
        var maxCards = -1;
        String? maxPlayer;
        for (final p in players) {
          final c = _capturedCounts[p.id] ?? 0;
          if (c > maxCards) {
            maxCards = c;
            maxPlayer = p.id;
          }
        }
        if (maxPlayer != null) {
          _scores[maxPlayer] = (_scores[maxPlayer] ?? 0) + 3;
        }
        // Kazananı belirle
        var bestScore = -1;
        for (final p in players) {
          final sc = _scores[p.id] ?? 0;
          if (sc > bestScore) {
            bestScore = sc;
            _winnerId = p.id;
          }
        }
        _lastEvent = 'El bitti!';
      }
    }
    return true;
  }

  Map<String, dynamic> toStateJson() => {
        'players': players.map((p) => p.toJson()).toList(),
        'scores': _scores,
        'tableCount': _table.length,
        'topCard': topTableCard?.toJson(),
        'deckCount': _deck.length,
        'turnPlayerId': currentPlayer.id,
        'winnerId': _winnerId,
        'lastEvent': _lastEvent,
        'hands': {
          for (final p in players)
            p.id: (_hands[p.id] ?? []).map((c) => c.toJson()).toList(),
        },
      };
}
