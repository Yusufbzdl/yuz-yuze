import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import 'last_card_engine.dart';

class LastCardScreen extends StatefulWidget {
  final LanSession session;

  const LastCardScreen({super.key, required this.session});

  @override
  State<LastCardScreen> createState() => _LastCardScreenState();
}

class _LastCardScreenState extends State<LastCardScreen> {
  LastCardEngine? _engine;
  Map<String, dynamic>? _state;
  StreamSubscription<({String playerId, Map<String, dynamic> action})>?
      _actionSub;
  StreamSubscription<Map<String, dynamic>>? _stateSub;

  @override
  void initState() {
    super.initState();
    _stateSub = widget.session.onGameState.listen((s) {
      if (mounted) setState(() => _state = s);
    });

    if (widget.session.isHost) {
      _engine = LastCardEngine(players: widget.session.players);
      _actionSub = widget.session.onClientAction.listen(_handleHostAction);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_engine != null) {
          widget.session.broadcastGameState(_engine!.toStateJson());
        }
      });
    }
  }

  @override
  void dispose() {
    _actionSub?.cancel();
    _stateSub?.cancel();
    super.dispose();
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final engine = _engine;
    if (engine == null) return;
    final op = ev.action['op'] as String?;
    var changed = false;
    if (op == 'play') {
      final cardId = ev.action['cardId'] as String;
      final colorName = ev.action['color'] as String?;
      final chosen =
          colorName != null ? CardColor.values.byName(colorName) : null;
      changed = engine.playCard(ev.playerId, cardId, chosenColor: chosen);
    } else if (op == 'draw') {
      changed = engine.drawCards(ev.playerId);
    }
    if (changed) {
      widget.session.broadcastGameState(engine.toStateJson());
    }
  }

  Color _uiColor(CardColor c) => switch (c) {
        CardColor.red => const Color(0xFFEF4444),
        CardColor.blue => const Color(0xFF3B82F6),
        CardColor.green => const Color(0xFF10B981),
        CardColor.yellow => const Color(0xFFF59E0B),
        CardColor.wild => const Color(0xFF8B5CF6),
      };

  Future<void> _onTapCard(LastCard card) async {
    CardColor? chosen;
    if (card.color == CardColor.wild) {
      chosen = await showDialog<CardColor>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          title: const Text('Renk Seç'),
          content: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              CardColor.red,
              CardColor.blue,
              CardColor.green,
              CardColor.yellow,
            ].map((c) {
              return InkWell(
                onTap: () => Navigator.pop(ctx, c),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _uiColor(c),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      );
      if (chosen == null) return;
    }

    widget.session.sendAction({
      'op': 'play',
      'cardId': card.id,
      if (chosen != null) 'color': chosen.name,
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Son Kart')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final players = (s['players'] as List<dynamic>)
        .map((e) => LanPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final handCounts = Map<String, dynamic>.from(s['handCounts'] as Map);
    final handsMap = Map<String, dynamic>.from(s['hands'] as Map);
    final myHandRaw = (handsMap[widget.session.self.id] as List<dynamic>?) ?? [];
    final myHand = myHandRaw
        .map((e) => LastCard.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final topCard =
        LastCard.fromJson(Map<String, dynamic>.from(s['topCard'] as Map));
    final activeColor = CardColor.values.byName(s['activeColor'] as String);
    final turnPlayerId = s['turnPlayerId'] as String;
    final isMyTurn = turnPlayerId == widget.session.self.id;
    final pendingDraw = s['pendingDraw'] as int? ?? 0;
    final winnerId = s['winnerId'] as String?;
    final lastEvent = s['lastEvent'] as String? ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Son Kart (Renk Çarpışması)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (widget.session.isHost && winnerId != null)
            TextButton(
              onPressed: () {
                _engine = LastCardEngine(players: widget.session.players);
                widget.session.broadcastGameState(_engine!.toStateJson());
              },
              child: const Text('Tekrar Oyna'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Oyuncu şeridi
          SizedBox(
            height: 68,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: players.length,
              itemBuilder: (_, i) {
                final p = players[i];
                final isTurn = p.id == turnPlayerId;
                final count = handCounts[p.id] ?? 0;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isTurn
                        ? AppTheme.primary.withValues(alpha: 0.2)
                        : AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isTurn ? AppTheme.primary : AppTheme.borderDark,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '$count kart',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Durum bilgisi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              lastEvent,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),

          const Spacer(),

          // Ortadaki açık kart
          if (winnerId != null)
            Card(
              margin: const EdgeInsets.all(20),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      size: 52,
                      color: AppTheme.secondary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${players.firstWhere((p) => p.id == winnerId).name} Kazandı!',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                Container(
                  width: 110,
                  height: 155,
                  decoration: BoxDecoration(
                    color: _uiColor(activeColor),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    topCard.label,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isMyTurn
                      ? (pendingDraw > 0
                          ? 'SENİN SIRAN! (+$pendingDraw ceza çek veya +2 at)'
                          : 'SENİN SIRAN! Kart at veya çek')
                      : 'Sıra: ${players.firstWhere((p) => p.id == turnPlayerId).name}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isMyTurn ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                if (isMyTurn)
                  OutlinedButton.icon(
                    onPressed: () =>
                        widget.session.sendAction({'op': 'draw'}),
                    icon: const Icon(Icons.add_card_rounded),
                    label: Text(
                      pendingDraw > 0
                          ? '+$pendingDraw Ceza Kartı Çek'
                          : 'Desteden Kart Çek',
                    ),
                  ),
              ],
            ),

          const Spacer(),

          // Kendi elimiz
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceDark,
              border: Border(top: BorderSide(color: AppTheme.borderDark)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Senin Elin (${myHand.length} kart)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 108,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: myHand.length,
                    itemBuilder: (_, i) {
                      final card = myHand[i];
                      final playable = isMyTurn &&
                          (pendingDraw > 0
                              ? (card.value == CardValue.drawTwo &&
                                  topCard.value == CardValue.drawTwo)
                              : (card.color == CardColor.wild ||
                                  card.color == activeColor ||
                                  card.value == topCard.value));
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: isMyTurn ? () => _onTapCard(card) : null,
                          borderRadius: BorderRadius.circular(14),
                          child: Opacity(
                            opacity: playable ? 1.0 : 0.45,
                            child: Container(
                              width: 72,
                              decoration: BoxDecoration(
                                color: _uiColor(card.color),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: playable
                                      ? Colors.white
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                card.label,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
