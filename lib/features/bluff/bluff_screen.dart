import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import 'bluff_engine.dart';

class BluffScreen extends StatefulWidget {
  final LanSession session;

  const BluffScreen({super.key, required this.session});

  @override
  State<BluffScreen> createState() => _BluffScreenState();
}

class _BluffScreenState extends State<BluffScreen> {
  BluffEngine? _engine;
  Map<String, dynamic>? _state;
  final Set<String> _selectedIds = {};
  int _selectedClaimRank = 1;

  StreamSubscription<({String playerId, Map<String, dynamic> action})>?
      _actionSub;
  StreamSubscription<Map<String, dynamic>>? _stateSub;

  @override
  void initState() {
    super.initState();
    _stateSub = widget.session.onGameState.listen((s) {
      if (mounted) {
        setState(() {
          _state = s;
          _selectedIds.clear();
          final forcedRank = s['currentClaimRank'] as int?;
          if (forcedRank != null) _selectedClaimRank = forcedRank;
        });
      }
    });

    if (widget.session.isHost) {
      _engine = BluffEngine(players: widget.session.players);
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
      final ids = (ev.action['cardIds'] as List<dynamic>).cast<String>();
      final rank = ev.action['rank'] as int;
      changed = engine.playCards(ev.playerId, ids, rank);
    } else if (op == 'bluff') {
      changed = engine.callBluff(ev.playerId);
    }
    if (changed) {
      widget.session.broadcastGameState(engine.toStateJson());
    }
  }

  String _rankName(int r) =>
      PlayingCard(id: '', suit: Suit.spades, rank: r).rankLabel;

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bluff (Yalan)')),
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
        .map((e) => PlayingCard.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final pileCount = s['pileCount'] as int? ?? 0;
    final forcedRank = s['currentClaimRank'] as int?;
    final lastPlayPlayerId = s['lastPlayPlayerId'] as String?;
    final turnPlayerId = s['turnPlayerId'] as String;
    final isMyTurn = turnPlayerId == widget.session.self.id;
    final winnerId = s['winnerId'] as String?;
    final lastEvent = s['lastEvent'] as String? ?? '';
    final canCallBluff =
        lastPlayPlayerId != null && lastPlayPlayerId != widget.session.self.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bluff (Yalan Söyle)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (widget.session.isHost && winnerId != null)
            TextButton(
              onPressed: () {
                _engine = BluffEngine(players: widget.session.players);
                widget.session.broadcastGameState(_engine!.toStateJson());
              },
              child: const Text('Tekrar Oyna'),
            ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: players.length,
              itemBuilder: (_, i) {
                final p = players[i];
                final isTurn = p.id == turnPlayerId;
                final cnt = handCounts[p.id] ?? 0;
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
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
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        '$cnt kart',
                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              lastEvent,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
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
                    if (canCallBluff) ...[
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () =>
                            widget.session.sendAction({'op': 'bluff'}),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.danger,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.gavel_rounded),
                        label: const Text('Son Hamleye İtiraz Et (BLUFF!)'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                Container(
                  width: 110,
                  height: 150,
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.purple, width: 2),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$pileCount',
                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
                      ),
                      const Text(
                        'Kapalı Kart',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      if (forcedRank != null) ...[
                        const SizedBox(height: 8),
                        Chip(label: Text('İddia: ${_rankName(forcedRank)}')),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (canCallBluff)
                  ElevatedButton.icon(
                    onPressed: () =>
                        widget.session.sendAction({'op': 'bluff'}),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.danger,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.gavel_rounded),
                    label: const Text('BLUFF! (Yalan Söyledi)'),
                  ),
              ],
            ),

          const Spacer(),

          if (isMyTurn && winnerId == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  if (forcedRank == null)
                    DropdownButton<int>(
                      value: _selectedClaimRank,
                      dropdownColor: AppTheme.cardDark,
                      items: [
                        for (var r = 1; r <= 13; r++)
                          DropdownMenuItem(
                            value: r,
                            child: Text('İddia: ${_rankName(r)}'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedClaimRank = v);
                      },
                    )
                  else
                    Chip(label: Text('Hedef: ${_rankName(forcedRank)}')),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _selectedIds.isNotEmpty
                        ? () {
                            widget.session.sendAction({
                              'op': 'play',
                              'cardIds': _selectedIds.toList(),
                              'rank': forcedRank ?? _selectedClaimRank,
                            });
                          }
                        : null,
                    child: Text('Kapalı At (${_selectedIds.length})'),
                  ),
                ],
              ),
            ),

          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceDark,
              border: Border(top: BorderSide(color: AppTheme.borderDark)),
            ),
            child: SizedBox(
              height: 98,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: myHand.length,
                itemBuilder: (_, i) {
                  final card = myHand[i];
                  final selected = _selectedIds.contains(card.id);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: isMyTurn
                          ? () {
                              setState(() {
                                if (selected) {
                                  _selectedIds.remove(card.id);
                                } else if (_selectedIds.length < 4) {
                                  _selectedIds.add(card.id);
                                }
                              });
                            }
                          : null,
                      child: Transform.translate(
                        offset: Offset(0, selected ? -8 : 0),
                        child: Container(
                          width: 62,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? AppTheme.primary : Colors.grey.shade400,
                              width: selected ? 3 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                card.rankLabel,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: card.isRed ? Colors.red : Colors.black,
                                ),
                              ),
                              Text(
                                card.suitSymbol,
                                style: TextStyle(
                                  fontSize: 18,
                                  color: card.isRed ? Colors.red : Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
