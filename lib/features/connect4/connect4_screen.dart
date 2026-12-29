import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import 'connect4_engine.dart';

/// Hem Tek Telefon (2 Kişi / Bot) hem Online Wi-Fi Oda 4'lü Sıra (Connect 4).
class Connect4Screen extends StatefulWidget {
  final PlayerGroup? group;
  final LanSession? session;
  final VoidCallback? onSwitchGame;

  const Connect4Screen({
    super.key,
    this.group,
    this.session,
    this.onSwitchGame,
  }) : assert(group != null || session != null);

  @override
  State<Connect4Screen> createState() => _Connect4ScreenState();
}

class _Connect4ScreenState extends State<Connect4Screen> {
  final Connect4Engine _engine = Connect4Engine();
  bool _vsBot = false;

  Map<String, dynamic>? _netState;
  StreamSubscription<({String playerId, Map<String, dynamic> action})>?
      _actionSub;
  StreamSubscription<Map<String, dynamic>>? _stateSub;

  bool get _isOnline => widget.session != null;

  @override
  void initState() {
    super.initState();
    if (!_isOnline && widget.group!.players.length <= 1) {
      _vsBot = true;
    }
    if (_isOnline) {
      final s = widget.session!;
      _stateSub = s.onGameState.listen((st) {
        if (mounted) setState(() => _netState = st);
      });
      if (s.isHost) {
        _actionSub = s.onClientAction.listen(_handleHostAction);
        WidgetsBinding.instance.addPostFrameCallback((_) => _broadcastNet());
      }
    }
  }

  @override
  void dispose() {
    _actionSub?.cancel();
    _stateSub?.cancel();
    super.dispose();
  }

  void _broadcastNet() {
    final s = widget.session!;
    final p1 = s.players.first;
    final p2 = s.players.length > 1 ? s.players[1] : p1;
    s.broadcastGameState(
      _engine.toJson(
        p1Id: p1.id,
        p2Id: p2.id,
        p1Name: p1.name,
        p2Name: p2.name,
      ),
    );
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final s = widget.session!;
    final p1 = s.players.first;
    final p2 = s.players.length > 1 ? s.players[1] : p1;
    final op = ev.action['op'] as String?;
    if (op == 'drop') {
      final expected = ev.playerId == p1.id ? 1 : (ev.playerId == p2.id ? 2 : -1);
      if (expected < 0) return;
      if (_engine.dropInColumn(ev.action['col'] as int, expectedPlayer: expected) >=
          0) {
        _broadcastNet();
      }
    } else if (op == 'reset' && ev.playerId == s.self.id) {
      _engine.reset();
      _broadcastNet();
    }
  }

  void _onLocalColTap(int col) {
    if (_engine.winner != null) return;
    if (_vsBot && _engine.currentPlayer == 2) return;

    if (_engine.dropInColumn(col) >= 0) {
      HapticFeedback.lightImpact();
      setState(() {});
      if (_vsBot && _engine.winner == null && _engine.currentPlayer == 2) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          final botCol = _engine.pickBotColumn();
          if (botCol >= 0) {
            _engine.dropInColumn(botCol);
            setState(() {});
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOnline) {
      final st = _netState;
      if (st == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('4’lü Sıra (Online)')),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final board = (st['board'] as List<dynamic>).cast<int>();
      final turn = st['currentPlayer'] as int;
      final winner = st['winner'] as int?;
      final p1Id = st['p1Id'] as String;
      final p2Id = st['p2Id'] as String;
      final p1Name = st['p1Name'] as String;
      final p2Name = st['p2Name'] as String;
      final myId = widget.session!.self.id;
      final myNum = myId == p1Id ? 1 : (myId == p2Id ? 2 : 0);
      final isMyTurn = winner == null && myNum == turn;

      return Scaffold(
        appBar: AppBar(
          title: const Text('4’lü Sıra (Wi-Fi Online)', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            if (widget.session!.isHost)
              TextButton(
                onPressed: () => widget.session!.sendAction({'op': 'reset'}),
                child: const Text('Yeni El'),
              ),
          ],
        ),
        body: _buildBoard(
          board: board,
          status: winner != null
              ? (winner == 0 ? 'Berabere!' : '${winner == 1 ? p1Name : p2Name} Kazandı!')
              : (isMyTurn ? 'SENİN SIRAN' : 'Sıra: ${turn == 1 ? p1Name : p2Name}'),
          winner: winner,
          onTapCol: (c) {
            if (isMyTurn) {
              widget.session!.sendAction({'op': 'drop', 'col': c});
            }
          },
        ),
      );
    }

    final p1 = widget.group!.players.first.name;
    final p2 = _vsBot
        ? 'Bot'
        : (widget.group!.players.length > 1
            ? widget.group!.players[1].name
            : 'Oyuncu 2');

    return Scaffold(
      appBar: AppBar(
        title: const Text('4’lü Sıra (Connect 4)', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _vsBot = !_vsBot;
              _engine.reset();
            }),
            child: Text(_vsBot ? '2 Kişi Oyna' : 'Bot’a Karşı'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _buildBoard(
              board: _engine.board,
              status: _engine.winner != null
                  ? (_engine.winner == 0
                      ? 'Berabere!'
                      : '${_engine.winner == 1 ? p1 : p2} Kazandı!')
                  : 'Sıra: ${_engine.currentPlayer == 1 ? p1 : p2}',
              winner: _engine.winner,
              onTapCol: _onLocalColTap,
            ),
          ),
          if (_engine.winner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: GameEndActions(
                onPlayAgain: () => setState(_engine.reset),
                onSwitchGame: widget.onSwitchGame ?? () => Navigator.pop(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBoard({
    required List<int> board,
    required String status,
    required int? winner,
    required ValueChanged<int> onTapCol,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            status,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: winner != null ? AppTheme.primary : AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 7 / 6,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.info, width: 2),
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: Connect4Engine.cols,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: Connect4Engine.rows * Connect4Engine.cols,
                    itemBuilder: (_, i) {
                      final col = i % Connect4Engine.cols;
                      final val = board[i];
                      final color = val == 1
                          ? AppTheme.danger
                          : (val == 2 ? AppTheme.secondary : AppTheme.bgDark);
                      return InkWell(
                        onTap: () => onTapCol(col),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
