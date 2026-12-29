import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import 'xox_engine.dart';

/// Hem Tek Telefon (2 Kişi / Bot'a Karşı) hem Çoklu Telefon (Wi-Fi Oda) XOX ekranı.
class XoxScreen extends StatefulWidget {
  final PlayerGroup? group;
  final LanSession? session;
  final VoidCallback? onSwitchGame;

  const XoxScreen({
    super.key,
    this.group,
    this.session,
    this.onSwitchGame,
  }) : assert(group != null || session != null);

  @override
  State<XoxScreen> createState() => _XoxScreenState();
}

class _XoxScreenState extends State<XoxScreen> {
  XoxEngine _engine = XoxEngine(size: 3);
  bool _vsBot = false;
  int _scoreX = 0;
  int _scoreO = 0;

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
    final p0 = s.players.first;
    final p1 = s.players.length > 1 ? s.players[1] : p0;
    final payload = _engine.toJson(
      playerXId: p0.id,
      playerOId: p1.id,
      playerXName: p0.name,
      playerOName: p1.name,
    );
    payload['scoreX'] = _scoreX;
    payload['scoreO'] = _scoreO;
    s.broadcastGameState(payload);
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final s = widget.session!;
    final p0 = s.players.first;
    final p1 = s.players.length > 1 ? s.players[1] : p0;
    final op = ev.action['op'] as String?;
    if (op == 'move') {
      final idx = ev.action['index'] as int;
      final symbol = ev.playerId == p0.id ? 'X' : (ev.playerId == p1.id ? 'O' : '');
      if (symbol.isEmpty) return;
      if (_engine.playAt(idx, expectedSymbol: symbol)) {
        if (_engine.winner == 'X') _scoreX++;
        if (_engine.winner == 'O') _scoreO++;
        _broadcastNet();
      }
    } else if (op == 'reset' && ev.playerId == s.self.id) {
      final sz = ev.action['size'] as int? ?? _engine.size;
      _engine = XoxEngine(size: sz);
      _broadcastNet();
    }
  }

  void _onLocalTap(int index) {
    if (_engine.winner != null) return;
    if (_vsBot && _engine.currentTurn == 'O') return;

    if (_engine.playAt(index)) {
      HapticFeedback.lightImpact();
      if (_engine.winner == 'X') _scoreX++;
      if (_engine.winner == 'O') _scoreO++;
      setState(() {});

      if (_vsBot && _engine.winner == null && _engine.currentTurn == 'O') {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          final botIdx = _engine.pickBotMove();
          if (botIdx >= 0 && _engine.playAt(botIdx)) {
            if (_engine.winner == 'O') _scoreO++;
            setState(() {});
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOnline) {
      return _buildOnline();
    }
    return _buildLocal();
  }

  Widget _buildOnline() {
    final st = _netState;
    if (st == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('XOX (Online)')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final size = st['size'] as int;
    final board = (st['board'] as List<dynamic>).cast<String>();
    final turn = st['currentTurn'] as String;
    final winner = st['winner'] as String?;
    final winLine = (st['winningLine'] as List<dynamic>).cast<int>().toSet();
    final xId = st['playerXId'] as String;
    final oId = st['playerOId'] as String;
    final xName = st['playerXName'] as String;
    final oName = st['playerOName'] as String;
    final sx = st['scoreX'] as int? ?? 0;
    final so = st['scoreO'] as int? ?? 0;

    final myId = widget.session!.self.id;
    final mySymbol = myId == xId ? 'X' : (myId == oId ? 'O' : 'İzleyici');
    final isMyTurn = winner == null && mySymbol == turn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('XOX (Wi-Fi Online)', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (widget.session!.isHost)
            TextButton(
              onPressed: () => widget.session!.sendAction({'op': 'reset', 'size': size}),
              child: const Text('Yeni El'),
            ),
        ],
      ),
      body: _XoxBoardBody(
        size: size,
        board: board,
        winningLine: winLine,
        winner: winner,
        statusText: winner != null
            ? (winner == 'DRAW'
                ? 'Berabere!'
                : '${winner == 'X' ? xName : oName} ($winner) Kazandı!')
            : (isMyTurn
                ? 'SENİN SIRAN ($mySymbol)'
                : 'Sıra: ${turn == 'X' ? xName : oName} ($turn)'),
        scoreXLabel: '$xName (X): $sx',
        scoreOLabel: '$oName (O): $so',
        onTapCell: (i) {
          if (isMyTurn && board[i].isEmpty) {
            widget.session!.sendAction({'op': 'move', 'index': i});
          }
        },
      ),
    );
  }

  Widget _buildLocal() {
    final p1 = widget.group!.players.first.name;
    final p2 = _vsBot
        ? 'Bot'
        : (widget.group!.players.length > 1
            ? widget.group!.players[1].name
            : 'Oyuncu 2');

    return Scaffold(
      appBar: AppBar(
        title: const Text('XOX (Tic-Tac-Toe)', style: TextStyle(fontWeight: FontWeight.w800)),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 3, label: Text('3×3 Klasik')),
                ButtonSegment(value: 4, label: Text('4×4 Geniş')),
              ],
              selected: {_engine.size},
              onSelectionChanged: (s) => setState(() {
                _engine = XoxEngine(size: s.first);
              }),
            ),
          ),
          Expanded(
            child: _XoxBoardBody(
              size: _engine.size,
              board: _engine.board,
              winningLine: _engine.winningLine.toSet(),
              winner: _engine.winner,
              statusText: _engine.winner != null
                  ? (_engine.winner == 'DRAW'
                      ? 'Berabere!'
                      : '${_engine.winner == 'X' ? p1 : p2} (${_engine.winner}) Kazandı!')
                  : 'Sıra: ${_engine.currentTurn == 'X' ? p1 : p2} (${_engine.currentTurn})',
              scoreXLabel: '$p1 (X): $_scoreX',
              scoreOLabel: '$p2 (O): $_scoreO',
              onTapCell: _onLocalTap,
            ),
          ),
          if (_engine.winner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: GameEndActions(
                onPlayAgain: () => setState(() => _engine.reset()),
                onSwitchGame: widget.onSwitchGame ?? () => Navigator.pop(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _XoxBoardBody extends StatelessWidget {
  final int size;
  final List<String> board;
  final Set<int> winningLine;
  final String? winner;
  final String statusText;
  final String scoreXLabel;
  final String scoreOLabel;
  final ValueChanged<int> onTapCell;

  const _XoxBoardBody({
    required this.size,
    required this.board,
    required this.winningLine,
    required this.winner,
    required this.statusText,
    required this.scoreXLabel,
    required this.scoreOLabel,
    required this.onTapCell,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Chip(label: Text(scoreXLabel)),
              Chip(label: Text(scoreOLabel)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: winner != null ? AppTheme.primary : AppTheme.textPrimary,
            ),
          ),
          const Spacer(),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340, maxHeight: 340),
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: size,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: size * size,
                itemBuilder: (_, i) {
                  final val = board[i];
                  final isWin = winningLine.contains(i);
                  final color = val == 'X' ? AppTheme.primary : AppTheme.secondary;
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onTapCell(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        color: isWin
                            ? color.withValues(alpha: 0.25)
                            : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isWin ? color : AppTheme.borderDark,
                          width: isWin ? 2.5 : 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        val,
                        style: TextStyle(
                          fontSize: size == 3 ? 48 : 34,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
