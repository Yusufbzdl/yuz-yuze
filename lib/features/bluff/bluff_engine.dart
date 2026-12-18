import 'dart:math';
import '../../core/network/lan_protocol.dart';

enum Suit { spades, hearts, diamonds, clubs }

class PlayingCard {
  final String id;
  final Suit suit;
  final int rank; // 1 (As) .. 13 (Papaz)

  const PlayingCard({required this.id, required this.suit, required this.rank});

  String get rankLabel => switch (rank) {
        1 => 'A',
        11 => 'J',
        12 => 'Q',
        13 => 'K',
        _ => '$rank',
      };

  String get suitSymbol => switch (suit) {
        Suit.spades => '♠',
        Suit.hearts => '♥',
        Suit.diamonds => '♦',
        Suit.clubs => '♣',
      };

  bool get isRed => suit == Suit.hearts || suit == Suit.diamonds;

  Map<String, dynamic> toJson() => {
        'id': id,
        'suit': suit.name,
        'rank': rank,
      };

  factory PlayingCard.fromJson(Map<String, dynamic> json) => PlayingCard(
        id: json['id'] as String,
        suit: Suit.values.byName(json['suit'] as String),
        rank: json['rank'] as int,
      );
}

class BluffPlayRecord {
  final String playerId;
  final String playerName;
  final int claimedRank;
  final List<PlayingCard> cards;

  const BluffPlayRecord({
    required this.playerId,
    required this.playerName,
    required this.claimedRank,
    required this.cards,
  });

  bool get wasHonest => cards.every((c) => c.rank == claimedRank);
}

class BluffEngine {
  final List<LanPlayer> players;
  final Random _rng;

  final Map<String, List<PlayingCard>> _hands = {};
  final List<PlayingCard> _pile = [];
  BluffPlayRecord? _lastPlay;
  int _turnIndex = 0;
  int? _currentClaimRank;
  String? _winnerId;
  String _lastEvent = 'Bluff başladı! İlk oyuncu kapalı kart atıp sayı iddia eder.';

  BluffEngine({required this.players, Random? rng}) : _rng = rng ?? Random() {
    _setup();
  }

  void _setup() {
    final deck = <PlayingCard>[];
    var seq = 0;
    for (final s in Suit.values) {
      for (var r = 1; r <= 13; r++) {
        deck.add(PlayingCard(id: 'b_${seq++}', suit: s, rank: r));
      }
    }
    deck.shuffle(_rng);

    for (final p in players) {
      _hands[p.id] = [];
    }
    for (var i = 0; i < deck.length; i++) {
      _hands[players[i % players.length].id]!.add(deck[i]);
    }
    for (final p in players) {
      _hands[p.id]!.sort((a, b) => a.rank.compareTo(b.rank));
    }
  }

  LanPlayer get currentPlayer => players[_turnIndex];
  List<PlayingCard> handOf(String playerId) => _hands[playerId] ?? const [];
  int get pileCount => _pile.length;
  int? get currentClaimRank => _currentClaimRank;
  String? get winnerId => _winnerId;
  BluffPlayRecord? get lastPlay => _lastPlay;

  bool playCards(String playerId, List<String> cardIds, int claimedRank) {
    if (_winnerId != null ||
        currentPlayer.id != playerId ||
        cardIds.isEmpty ||
        cardIds.length > 4) {
      return false;
    }
    if (_currentClaimRank != null && claimedRank != _currentClaimRank) {
      return false;
    }

    final hand = _hands[playerId]!;
    final selected = <PlayingCard>[];
    for (final id in cardIds) {
      final idx = hand.indexWhere((c) => c.id == id);
      if (idx < 0) return false;
      selected.add(hand[idx]);
    }
    for (final c in selected) {
      hand.remove(c);
      _pile.add(c);
    }

    _currentClaimRank = claimedRank;
    _lastPlay = BluffPlayRecord(
      playerId: playerId,
      playerName: currentPlayer.name,
      claimedRank: claimedRank,
      cards: selected,
    );

    final rankStr = PlayingCard(id: '', suit: Suit.spades, rank: claimedRank).rankLabel;
    _lastEvent =
        '${currentPlayer.name}, ${selected.length} adet "$rankStr" attığını iddia etti!';

    if (hand.isEmpty) {
      _winnerId = playerId;
      _lastEvent = '${currentPlayer.name} tüm kartlarını bitirdi ve kazandı!';
      return true;
    }

    _turnIndex = (_turnIndex + 1) % players.length;
    return true;
  }

  bool callBluff(String challengerId) {
    if (_lastPlay == null || _lastPlay!.playerId == challengerId) return false;
    // Eğer biri son kartını atıp kazandıysa bile bluff yakalanırsa oyun devam eder
    final play = _lastPlay!;
    final challenger = players.firstWhere((p) => p.id == challengerId);

    if (play.wasHonest) {
      // Doğru söylemiş -> İtiraz eden tüm yığını alır
      _hands[challengerId]!.addAll(_pile);
      _hands[challengerId]!.sort((a, b) => a.rank.compareTo(b.rank));
      _lastEvent =
          '${challenger.name} yanıldı! ${play.playerName} doğru söylemişti. ${challenger.name} ${_pile.length} kart aldı!';
      _turnIndex = players.indexWhere((p) => p.id == play.playerId);
      _turnIndex = (_turnIndex + 1) % players.length;
    } else {
      // Yalan söylemiş -> Kartı atan tüm yığını alır!
      _winnerId = null;
      _hands[play.playerId]!.addAll(_pile);
      _hands[play.playerId]!.sort((a, b) => a.rank.compareTo(b.rank));
      _lastEvent =
          'BLUFF YAKALANDI! ${play.playerName} yalan söylemişti ve ${_pile.length} kartı geri aldı!';
      _turnIndex = players.indexWhere((p) => p.id == challengerId);
    }

    _pile.clear();
    _lastPlay = null;
    _currentClaimRank = null;
    return true;
  }

  Map<String, dynamic> toStateJson() => {
        'players': players.map((p) => p.toJson()).toList(),
        'handCounts': {
          for (final p in players) p.id: _hands[p.id]?.length ?? 0,
        },
        'hands': {
          for (final p in players)
            p.id: (_hands[p.id] ?? []).map((c) => c.toJson()).toList(),
        },
        'pileCount': _pile.length,
        'currentClaimRank': _currentClaimRank,
        'lastPlayPlayerId': _lastPlay?.playerId,
        'lastPlayPlayerName': _lastPlay?.playerName,
        'lastPlayCount': _lastPlay?.cards.length ?? 0,
        'turnPlayerId': currentPlayer.id,
        'winnerId': _winnerId,
        'lastEvent': _lastEvent,
      };
}
