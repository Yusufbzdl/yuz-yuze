import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import 'okey_engine.dart';

class OkeyScreen extends StatefulWidget {
  final LanSession session;

  const OkeyScreen({super.key, required this.session});

  @override
  State<OkeyScreen> createState() => _OkeyScreenState();
}

class _OkeyScreenState extends State<OkeyScreen> {
  OkeyEngine? _engine;
  Map<String, dynamic>? _state;
  String? _selectedTileId;
  List<OkeyTile> _localSortedHand = [];
  String _lastHandSignature = '';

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
      _engine = OkeyEngine(players: widget.session.players);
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
    if (op == 'drawDeck') {
      changed = engine.drawFromDeck(ev.playerId);
    } else if (op == 'drawSide') {
      changed = engine.drawFromPreviousDiscard(ev.playerId);
    } else if (op == 'discard') {
      changed = engine.discardTile(
        ev.playerId,
        ev.action['tileId'] as String,
        declareWin: ev.action['win'] as bool? ?? false,
      );
    }
    if (changed) {
      widget.session.broadcastGameState(engine.toStateJson());
    }
  }

  Color _tileColor(TileColor c) => switch (c) {
        TileColor.red => const Color(0xFFDC2626),
        TileColor.black => const Color(0xFF111827),
        TileColor.blue => const Color(0xFF2563EB),
        TileColor.yellow => const Color(0xFFD97706),
      };

  void _syncLocalHand(List<OkeyTile> serverHand) {
    final sig = serverHand.map((t) => t.id).toSet().join(',');
    if (sig != _lastHandSignature) {
      _lastHandSignature = sig;
      // Mevcut sıralamayı koruyarak yeni taşı ekle, atılanı çıkar
      final serverIds = serverHand.map((t) => t.id).toSet();
      final kept =
          _localSortedHand.where((t) => serverIds.contains(t.id)).toList();
      final keptIds = kept.map((t) => t.id).toSet();
      for (final t in serverHand) {
        if (!keptIds.contains(t.id)) kept.add(t);
      }
      _localSortedHand = kept;
      if (_selectedTileId != null && !serverIds.contains(_selectedTileId)) {
        _selectedTileId = null;
      }
    }
  }

  void _sortBySeries() {
    setState(() {
      _localSortedHand.sort((a, b) {
        final c = a.color.index.compareTo(b.color.index);
        return c != 0 ? c : a.number.compareTo(b.number);
      });
    });
  }

  void _sortByPairs() {
    setState(() {
      _localSortedHand.sort((a, b) {
        final n = a.number.compareTo(b.number);
        return n != 0 ? n : a.color.index.compareTo(b.color.index);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Okey')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final players = (s['players'] as List<dynamic>)
        .map((e) => LanPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final indicator =
        OkeyTile.fromJson(Map<String, dynamic>.from(s['indicator'] as Map));
    final okeyNum = (indicator.number % 13) + 1;
    final deckCount = s['deckCount'] as int? ?? 0;
    final turnPlayerId = s['turnPlayerId'] as String;
    final hasDrawn = s['hasDrawnThisTurn'] as bool? ?? false;
    final isMyTurn = turnPlayerId == widget.session.self.id;
    final winnerId = s['winnerId'] as String?;
    final lastEvent = s['lastEvent'] as String? ?? '';

    final handsMap = Map<String, dynamic>.from(s['hands'] as Map);
    final myHandRaw = (handsMap[widget.session.self.id] as List<dynamic>?) ?? [];
    final serverHand = myHandRaw
        .map((e) => OkeyTile.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    _syncLocalHand(serverHand);

    final topDiscards = Map<String, dynamic>.from(s['topDiscards'] as Map);
    final myIndex = players.indexWhere((p) => p.id == widget.session.self.id);
    final prevIndex = (myIndex - 1 + players.length) % players.length;
    final sideTileRaw = topDiscards[players[prevIndex].id];
    final sideTile = sideTileRaw != null
        ? OkeyTile.fromJson(Map<String, dynamic>.from(sideTileRaw as Map))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Okey (4 Kişilik Masa)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (widget.session.isHost && winnerId != null)
            TextButton(
              onPressed: () {
                _engine = OkeyEngine(players: widget.session.players);
                widget.session.broadcastGameState(_engine!.toStateJson());
              },
              child: const Text('Yeni El'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Masadaki oyuncular
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: players.length,
              itemBuilder: (_, i) {
                final p = players[i];
                final isTurn = p.id == turnPlayerId;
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
                  alignment: Alignment.center,
                  child: Text(
                    p.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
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
                    const Icon(
                      Icons.emoji_events_rounded,
                      size: 52,
                      color: AppTheme.secondary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${players.firstWhere((p) => p.id == winnerId).name} Okeyi Bitirdi!',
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
            // Masa ortası: Gösterge, Deste ve Yandan Al
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    const Text(
                      'Gösterge',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    _TileWidget(
                      tile: indicator,
                      color: _tileColor(indicator.color),
                      isOkey: false,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Okey: $okeyNum',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text(
                      'Orta Deste',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: isMyTurn && !hasDrawn
                          ? () => widget.session.sendAction({'op': 'drawDeck'})
                          : null,
                      child: Container(
                        width: 54,
                        height: 76,
                        decoration: BoxDecoration(
                          color: isMyTurn && !hasDrawn
                              ? AppTheme.primary.withValues(alpha: 0.2)
                              : AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isMyTurn && !hasDrawn
                                ? AppTheme.primary
                                : AppTheme.borderDark,
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$deckCount',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text(
                      'Yandan Al',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: isMyTurn && !hasDrawn && sideTile != null
                          ? () => widget.session.sendAction({'op': 'drawSide'})
                          : null,
                      child: sideTile != null
                          ? _TileWidget(
                              tile: sideTile,
                              color: _tileColor(sideTile.color),
                              isOkey: sideTile.isJoker(indicator),
                            )
                          : Container(
                              width: 54,
                              height: 76,
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceDark,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderDark),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                '-',
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),

          const Spacer(),

          // Aksiyon çubuğu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                TextButton(
                  onPressed: _sortBySeries,
                  child: const Text('Seri Diz'),
                ),
                TextButton(
                  onPressed: _sortByPairs,
                  child: const Text('Çift Diz'),
                ),
                if (_selectedTileId != null) ...[
                  IconButton(
                    tooltip: 'Seçili taşı sola kaydır',
                    onPressed: () {
                      final idx = _localSortedHand
                          .indexWhere((t) => t.id == _selectedTileId);
                      if (idx > 0) {
                        setState(() {
                          final item = _localSortedHand.removeAt(idx);
                          _localSortedHand.insert(idx - 1, item);
                        });
                      }
                    },
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    tooltip: 'Seçili taşı sağa kaydır',
                    onPressed: () {
                      final idx = _localSortedHand
                          .indexWhere((t) => t.id == _selectedTileId);
                      if (idx >= 0 && idx + 1 < _localSortedHand.length) {
                        setState(() {
                          final item = _localSortedHand.removeAt(idx);
                          _localSortedHand.insert(idx + 1, item);
                        });
                      }
                    },
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
                const Spacer(),
                if (isMyTurn && hasDrawn && _selectedTileId != null) ...[
                  OutlinedButton(
                    onPressed: () {
                      widget.session.sendAction({
                        'op': 'discard',
                        'tileId': _selectedTileId,
                        'win': false,
                      });
                    },
                    child: const Text('Taş At'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      widget.session.sendAction({
                        'op': 'discard',
                        'tileId': _selectedTileId,
                        'win': true,
                      });
                    },
                    child: const Text('Bitir'),
                  ),
                ] else
                  Text(
                    isMyTurn
                        ? (hasDrawn ? 'Atacağın taşı seç' : 'Taş çek (orta/yan)')
                        : 'Sıra: ${players.firstWhere((p) => p.id == turnPlayerId).name}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isMyTurn ? AppTheme.primary : AppTheme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),

          // Istaka (2 satır grid)
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF2D2218), // Ahşap ıstaka tonu
              border: Border(top: BorderSide(color: Color(0xFF5C442E), width: 2)),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: _localSortedHand.map((tile) {
                final selected = _selectedTileId == tile.id;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedTileId = selected ? null : tile.id;
                    });
                  },
                  child: Transform.translate(
                    offset: Offset(0, selected ? -6 : 0),
                    child: _TileWidget(
                      tile: tile,
                      color: _tileColor(tile.color),
                      isOkey: tile.isJoker(indicator),
                      isSelected: selected,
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

class _TileWidget extends StatelessWidget {
  final OkeyTile tile;
  final Color color;
  final bool isOkey;
  final bool isSelected;

  const _TileWidget({
    required this.tile,
    required this.color,
    required this.isOkey,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 62,
      decoration: BoxDecoration(
        color: const Color(0xFFF5EFE6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected
              ? AppTheme.primary
              : isOkey
                  ? AppTheme.secondary
                  : const Color(0xFFD6CEC2),
          width: isSelected || isOkey ? 2.5 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            tile.isFakeOkey ? '★' : '${tile.number}',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: tile.isFakeOkey ? AppTheme.purple : color,
            ),
          ),
          if (isOkey)
            const Text(
              'OKEY',
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w900,
                color: AppTheme.secondary,
              ),
            ),
        ],
      ),
    );
  }
}
