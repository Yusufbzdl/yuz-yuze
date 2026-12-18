import 'dart:math';
import '../../core/network/lan_protocol.dart';

enum CardColor { red, blue, green, yellow, wild }

enum CardValue {
  zero,
  one,
  two,
  three,
  four,
  five,
  six,
  seven,
  eight,
  nine,
  skip,
  reverse,
  drawTwo,
  wild,
  wildDrawFour,
}

class LastCard {
  final String id;
  final CardColor color;
  final CardValue value;

  const LastCard({required this.id, required this.color, required this.value});

  String get label => switch (value) {
        CardValue.zero => '0',
        CardValue.one => '1',
        CardValue.two => '2',
        CardValue.three => '3',
        CardValue.four => '4',
        CardValue.five => '5',
        CardValue.six => '6',
        CardValue.seven => '7',
        CardValue.eight => '8',
        CardValue.nine => '9',
        CardValue.skip => 'ATLA',
        CardValue.reverse => 'YÖN',
        CardValue.drawTwo => '+2',
        CardValue.wild => 'RENK',
        CardValue.wildDrawFour => '+4',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'color': color.name,
        'value': value.name,
      };

  factory LastCard.fromJson(Map<String, dynamic> json) => LastCard(
        id: json['id'] as String,
        color: CardColor.values.byName(json['color'] as String),
        value: CardValue.values.byName(json['value'] as String),
      );
}

class LastCardEngine {
  final List<LanPlayer> players;
  final bool stackDrawTwo;
  final Random _rng;

  final List<LastCard> _drawPile = [];
  final List<LastCard> _discardPile = [];
  final Map<String, List<LastCard>> _hands = {};

  int _turnIndex = 0;
  int _direction = 1; // 1: saat yönü, -1: tersi
  CardColor _activeColor = CardColor.red;
  int _pendingDraw = 0;
  String? _winnerId;
  String _lastEvent = 'Oyun başladı!';

  LastCardEngine({
    required this.players,
    this.stackDrawTwo = true,
    Random? rng,
  }) : _rng = rng ?? Random() {
    _setup();
  }

  void _setup() {
    var seq = 0;
    for (final color in [
      CardColor.red,
      CardColor.blue,
      CardColor.green,
      CardColor.yellow,
    ]) {
      _drawPile.add(LastCard(id: 'c_${seq++}', color: color, value: CardValue.zero));
      for (final val in [
        CardValue.one,
        CardValue.two,
        CardValue.three,
        CardValue.four,
        CardValue.five,
        CardValue.six,
        CardValue.seven,
        CardValue.eight,
        CardValue.nine,
        CardValue.skip,
        CardValue.reverse,
        CardValue.drawTwo,
      ]) {
        _drawPile.add(LastCard(id: 'c_${seq++}', color: color, value: val));
        _drawPile.add(LastCard(id: 'c_${seq++}', color: color, value: val));
      }
    }
    for (var i = 0; i < 4; i++) {
      _drawPile.add(
        LastCard(id: 'c_${seq++}', color: CardColor.wild, value: CardValue.wild),
      );
      _drawPile.add(
        LastCard(
          id: 'c_${seq++}',
          color: CardColor.wild,
          value: CardValue.wildDrawFour,
        ),
      );
    }
    _drawPile.shuffle(_rng);

    for (final p in players) {
      _hands[p.id] = [for (var i = 0; i < 7; i++) _drawOne()];
    }

    // İlk açık kart wild olmasın
    var first = _drawOne();
    while (first.color == CardColor.wild) {
      _drawPile.insert(0, first);
      first = _drawOne();
    }
    _discardPile.add(first);
    _activeColor = first.color;
  }

  LastCard _drawOne() {
    if (_drawPile.isEmpty) {
      final top = _discardPile.removeLast();
      _drawPile.addAll(_discardPile);
      _discardPile
        ..clear()
        ..add(top);
      _drawPile.shuffle(_rng);
    }
    return _drawPile.removeLast();
  }

  LastCard get topCard => _discardPile.last;
  LanPlayer get currentPlayer => players[_turnIndex];
  CardColor get activeColor => _activeColor;
  String? get winnerId => _winnerId;
  int get pendingDraw => _pendingDraw;
  int get direction => _direction;
  List<LastCard> handOf(String playerId) => _hands[playerId] ?? const [];

  bool canPlay(LastCard card) {
    if (_winnerId != null) return false;
    if (_pendingDraw > 0) {
      if (stackDrawTwo &&
          card.value == CardValue.drawTwo &&
          topCard.value == CardValue.drawTwo) {
        return true;
      }
      return false;
    }
    if (card.color == CardColor.wild) return true;
    return card.color == _activeColor || card.value == topCard.value;
  }

  void _advanceTurn([int steps = 1]) {
    final len = players.length;
    _turnIndex = ((_turnIndex + _direction * steps) % len + len) % len;
  }

  bool playCard(String playerId, String cardId, {CardColor? chosenColor}) {
    if (_winnerId != null || currentPlayer.id != playerId) return false;
    final hand = _hands[playerId]!;
    final idx = hand.indexWhere((c) => c.id == cardId);
    if (idx < 0) return false;
    final card = hand[idx];
    if (!canPlay(card)) return false;

    hand.removeAt(idx);
    _discardPile.add(card);

    if (card.color == CardColor.wild) {
      _activeColor = chosenColor ?? CardColor.red;
    } else {
      _activeColor = card.color;
    }

    if (hand.isEmpty) {
      _winnerId = playerId;
      _lastEvent = '${currentPlayer.name} Son Kartı attı ve kazandı!';
      return true;
    }

    final actor = currentPlayer.name;
    switch (card.value) {
      case CardValue.skip:
        _lastEvent = '$actor sıradakini atladı!';
        _advanceTurn(2);
      case CardValue.reverse:
        if (players.length == 2) {
          _lastEvent = '$actor yön değiştirdi (tekrar oynar)!';
        } else {
          _direction *= -1;
          _lastEvent = '$actor oyun yönünü çevirdi!';
          _advanceTurn();
        }
      case CardValue.drawTwo:
        _pendingDraw += 2;
        _lastEvent = '$actor +2 attı! (Ceza: $_pendingDraw)';
        _advanceTurn();
      case CardValue.wildDrawFour:
        _pendingDraw += 4;
        _lastEvent = '$actor +4 attı! (Ceza: $_pendingDraw)';
        _advanceTurn();
      default:
        _lastEvent = '$actor ${card.label} attı.';
        _advanceTurn();
    }
    return true;
  }

  bool drawCards(String playerId) {
    if (_winnerId != null || currentPlayer.id != playerId) return false;
    final hand = _hands[playerId]!;
    final count = _pendingDraw > 0 ? _pendingDraw : 1;
    for (var i = 0; i < count; i++) {
      hand.add(_drawOne());
    }
    _lastEvent = '${currentPlayer.name} $count kart çekti.';
    _pendingDraw = 0;
    _advanceTurn();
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
        'topCard': topCard.toJson(),
        'activeColor': _activeColor.name,
        'turnPlayerId': currentPlayer.id,
        'direction': _direction,
        'pendingDraw': _pendingDraw,
        'winnerId': _winnerId,
        'lastEvent': _lastEvent,
      };
}
