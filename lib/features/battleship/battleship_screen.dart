import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';

/// Çoklu Telefon (Wi-Fi Oda) 6x6 Amiral Battı (Battleship) oyunu.
class BattleshipScreen extends StatefulWidget {
  final LanSession session;

  const BattleshipScreen({super.key, required this.session});

  @override
  State<BattleshipScreen> createState() => _BattleshipScreenState();
}

class _BattleshipScreenState extends State<BattleshipScreen> {
  static const int gridSize = 6;
  static const int totalShipCells = 7; // 3 + 2 + 2

  // Host durumu
  final Map<String, Set<int>> _ships = {};
  final Map<String, Set<int>> _hitsTaken = {};
  final Map<String, Set<int>> _missesTaken = {};
  int _turnIndex = 0;
  String? _winnerId;
  String _lastEvent = 'Gemiler yerleştirildi! İlk oyuncu atış yapacak.';

  Map<String, dynamic>? _state;
  StreamSubscription<({String playerId, Map<String, dynamic> action})>?
      _actionSub;
  StreamSubscription<Map<String, dynamic>>? _stateSub;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _stateSub = widget.session.onGameState.listen((s) {
      if (mounted) setState(() => _state = s);
    });
    if (widget.session.isHost) {
      _setupHost();
      _actionSub = widget.session.onClientAction.listen(_handleHostAction);
      WidgetsBinding.instance.addPostFrameCallback((_) => _broadcast());
    }
  }

  @override
  void dispose() {
    _actionSub?.cancel();
    _stateSub?.cancel();
    super.dispose();
  }

  Set<int> _generateShips() {
    final occupied = <int>{};
    for (final len in [3, 2, 2]) {
      while (true) {
        final horiz = _rng.nextBool();
        final r = _rng.nextInt(horiz ? gridSize : gridSize - len + 1);
        final c = _rng.nextInt(horiz ? gridSize - len + 1 : gridSize);
        final cells = [
          for (var i = 0; i < len; i++)
            (horiz ? r : r + i) * gridSize + (horiz ? c + i : c),
        ];
        if (cells.every((cell) => !occupied.contains(cell))) {
          occupied.addAll(cells);
          break;
        }
      }
    }
    return occupied;
  }

  void _setupHost() {
    _ships.clear();
    _hitsTaken.clear();
    _missesTaken.clear();
    _turnIndex = 0;
    _winnerId = null;
    _lastEvent = 'Gemiler gizlice yerleştirildi! Sıra ilk oyuncuda.';
    for (final p in widget.session.players.take(2)) {
      _ships[p.id] = _generateShips();
      _hitsTaken[p.id] = {};
      _missesTaken[p.id] = {};
    }
  }

  void _broadcast() {
    final players = widget.session.players.take(2).toList();
    widget.session.broadcastGameState({
      'p0Id': players.first.id,
      'p0Name': players.first.name,
      'p1Id': players.length > 1 ? players[1].id : players.first.id,
      'p1Name': players.length > 1 ? players[1].name : players.first.name,
      'turnPlayerId': players[_turnIndex].id,
      'winnerId': _winnerId,
      'lastEvent': _lastEvent,
      'ships': {
        for (final e in _ships.entries) e.key: e.value.toList(),
      },
      'hits': {
        for (final e in _hitsTaken.entries) e.key: e.value.toList(),
      },
      'misses': {
        for (final e in _missesTaken.entries) e.key: e.value.toList(),
      },
    });
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final players = widget.session.players.take(2).toList();
    if (players.length < 2) return;
    final op = ev.action['op'] as String?;
    if (op == 'restart' && ev.playerId == widget.session.self.id) {
      _setupHost();
      _broadcast();
      return;
    }
    if (_winnerId != null || players[_turnIndex].id != ev.playerId) return;
    if (op == 'fire') {
      final cell = ev.action['cell'] as int;
      final target = players[1 - _turnIndex];
      final targetHits = _hitsTaken[target.id]!;
      final targetMisses = _missesTaken[target.id]!;
      if (targetHits.contains(cell) || targetMisses.contains(cell)) return;

      if (_ships[target.id]!.contains(cell)) {
        targetHits.add(cell);
        _lastEvent = '${players[_turnIndex].name} İSABET ETTİRDİ!';
        if (targetHits.length >= totalShipCells) {
          _winnerId = players[_turnIndex].id;
          _lastEvent = '${players[_turnIndex].name} tüm filoyu batırdı ve kazandı!';
        }
      } else {
        targetMisses.add(cell);
        _lastEvent = '${players[_turnIndex].name} karavana attı.';
        _turnIndex = 1 - _turnIndex;
      }
      _broadcast();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Amiral Battı')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final p0Id = s['p0Id'] as String;
    final p1Id = s['p1Id'] as String;
    final p0Name = s['p0Name'] as String;
    final p1Name = s['p1Name'] as String;
    final myId = widget.session.self.id;
    final enemyId = myId == p0Id ? p1Id : p0Id;
    final enemyName = myId == p0Id ? p1Name : p0Name;

    final turnId = s['turnPlayerId'] as String;
    final isMyTurn = turnId == myId;
    final winnerId = s['winnerId'] as String?;
    final lastEvent = s['lastEvent'] as String;

    final shipsMap = Map<String, dynamic>.from(s['ships'] as Map);
    final hitsMap = Map<String, dynamic>.from(s['hits'] as Map);
    final missesMap = Map<String, dynamic>.from(s['misses'] as Map);

    final myShips = ((shipsMap[myId] as List<dynamic>?) ?? []).cast<int>().toSet();
    final myHits = ((hitsMap[myId] as List<dynamic>?) ?? []).cast<int>().toSet();
    final enemyHits = ((hitsMap[enemyId] as List<dynamic>?) ?? []).cast<int>().toSet();
    final enemyMisses = ((missesMap[enemyId] as List<dynamic>?) ?? []).cast<int>().toSet();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Amiral Battı (Wi-Fi)', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (widget.session.isHost && winnerId != null)
            TextButton(
              onPressed: () => widget.session.sendAction({'op': 'restart'}),
              child: const Text('Yeni Oyun'),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              lastEvent,
              style: const TextStyle(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              winnerId != null
                  ? (winnerId == myId ? 'KAZANDIN!' : '$enemyName Kazandı!')
                  : (isMyTurn ? 'SENİN SIRAN — $enemyName filosu:' : 'Sıra: $enemyName'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isMyTurn ? AppTheme.primary : AppTheme.secondary,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: gridSize,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: gridSize * gridSize,
                  itemBuilder: (_, i) {
                    final hit = enemyHits.contains(i);
                    final miss = enemyMisses.contains(i);
                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: (isMyTurn && winnerId == null && !hit && !miss)
                          ? () => widget.session.sendAction({'op': 'fire', 'cell': i})
                          : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: hit
                              ? AppTheme.danger.withValues(alpha: 0.3)
                              : (miss
                                  ? AppTheme.surfaceDark
                                  : AppTheme.cardDark),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hit ? AppTheme.danger : AppTheme.borderDark,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          hit
                              ? Icons.local_fire_department_rounded
                              : (miss ? Icons.close_rounded : Icons.waves_rounded),
                          size: 20,
                          color: hit
                              ? AppTheme.danger
                              : (miss ? AppTheme.textSecondary : AppTheme.info.withValues(alpha: 0.4)),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Kendi Gemilerin: ${myShips.length - myHits.length} / ${myShips.length} sağlam',
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
