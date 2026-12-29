import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import '../bluff/bluff_engine.dart';
import 'pisti_engine.dart';

class PistiScreen extends StatefulWidget {
  final LanSession session;

  const PistiScreen({super.key, required this.session});

  @override
  State<PistiScreen> createState() => _PistiScreenState();
}

class _PistiScreenState extends State<PistiScreen> {
  PistiEngine? _engine;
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
      _engine = PistiEngine(players: widget.session.players);
      _actionSub = widget.session.onClientAction.listen((ev) {
        if (ev.action['op'] == 'play' &&
            _engine!.playCard(ev.playerId, ev.action['cardId'] as String)) {
          widget.session.broadcastGameState(_engine!.toStateJson());
        }
      });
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

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pişti')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final players = (s['players'] as List<dynamic>)
        .map((e) => LanPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final scores = Map<String, dynamic>.from(s['scores'] as Map);
    final tableCount = s['tableCount'] as int? ?? 0;
    final topRaw = s['topCard'];
    final topCard = topRaw != null
        ? PlayingCard.fromJson(Map<String, dynamic>.from(topRaw as Map))
        : null;
    final deckCount = s['deckCount'] as int? ?? 0;
    final turnId = s['turnPlayerId'] as String;
    final isMyTurn = turnId == widget.session.self.id;
    final winnerId = s['winnerId'] as String?;
    final lastEvent = s['lastEvent'] as String? ?? '';

    final handsMap = Map<String, dynamic>.from(s['hands'] as Map);
    final myHand = ((handsMap[widget.session.self.id] as List<dynamic>?) ?? [])
        .map((e) => PlayingCard.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pişti (Wi-Fi Online)', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (widget.session.isHost && winnerId != null)
            TextButton(
              onPressed: () {
                _engine = PistiEngine(players: widget.session.players);
                widget.session.broadcastGameState(_engine!.toStateJson());
              },
              child: const Text('Yeni El'),
            ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: players.map((p) {
                final turn = p.id == turnId;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    side: BorderSide(
                      color: turn ? AppTheme.primary : AppTheme.borderDark,
                    ),
                    label: Text('${p.name}: ${scores[p.id] ?? 0} p'),
                  ),
                );
              }).toList(),
            ),
          ),
          Text(
            lastEvent,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          if (winnerId != null)
            Card(
              margin: const EdgeInsets.all(20),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.emoji_events_rounded, size: 52, color: AppTheme.secondary),
                    const SizedBox(height: 8),
                    Text(
                      '${players.firstWhere((p) => p.id == winnerId).name} Kazandı!',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                if (topCard != null)
                  Container(
                    width: 96,
                    height: 136,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primary, width: 2.5),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          topCard.rankLabel,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: topCard.isRed ? Colors.red : Colors.black,
                          ),
                        ),
                        Text(
                          topCard.suitSymbol,
                          style: TextStyle(
                            fontSize: 28,
                            color: topCard.isRed ? Colors.red : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: 96,
                    height: 136,
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderDark),
                    ),
                    alignment: Alignment.center,
                    child: const Text('Yer Boş', style: TextStyle(color: AppTheme.textSecondary)),
                  ),
                const SizedBox(height: 10),
                Text(
                  'Yerde $tableCount kart · Deste: $deckCount',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  isMyTurn
                      ? 'SENİN SIRAN! Kart seçip at'
                      : 'Sıra: ${players.firstWhere((p) => p.id == turnId).name}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isMyTurn ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceDark,
              border: Border(top: BorderSide(color: AppTheme.borderDark)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: myHand.map((card) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: InkWell(
                    onTap: isMyTurn
                        ? () => widget.session.sendAction({
                              'op': 'play',
                              'cardId': card.id,
                            })
                        : null,
                    child: Container(
                      width: 68,
                      height: 98,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isMyTurn ? AppTheme.primary : Colors.grey.shade400,
                          width: isMyTurn ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            card.rankLabel,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: card.isRed ? Colors.red : Colors.black,
                            ),
                          ),
                          Text(
                            card.suitSymbol,
                            style: TextStyle(
                              fontSize: 20,
                              color: card.isRed ? Colors.red : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
