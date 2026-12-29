import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import 'sos_engine.dart';

/// Hem Tek Telefon hem Çoklu Telefon (Wi-Fi Oda) SOS ekranı.
class SosScreen extends StatefulWidget {
  final PlayerGroup? group;
  final LanSession? session;
  final VoidCallback? onSwitchGame;

  const SosScreen({
    super.key,
    this.group,
    this.session,
    this.onSwitchGame,
  }) : assert(group != null || session != null);

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  SosEngine _engine = SosEngine(size: 5);
  String _selectedLetter = 'S';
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
    final p0 = s.players.first;
    final p1 = s.players.length > 1 ? s.players[1] : p0;
    s.broadcastGameState(
      _engine.toJson(
        p0Id: p0.id,
        p1Id: p1.id,
        p0Name: p0.name,
        p1Name: p1.name,
      ),
    );
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final s = widget.session!;
    final p0 = s.players.first;
    final p1 = s.players.length > 1 ? s.players[1] : p0;
    final op = ev.action['op'] as String?;
    if (op == 'move') {
      final expected = ev.playerId == p0.id ? 0 : (ev.playerId == p1.id ? 1 : -1);
      if (expected < 0) return;
      final res = _engine.playAt(
        ev.action['index'] as int,
        ev.action['letter'] as String,
        expectedTurn: expected,
      );
      if (res >= 0) _broadcastNet();
    } else if (op == 'reset' && ev.playerId == s.self.id) {
      _engine = SosEngine(size: ev.action['size'] as int? ?? _engine.size);
      _broadcastNet();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOnline) return _buildOnline();
    return _buildLocal();
  }

  Widget _buildOnline() {
    final st = _netState;
    if (st == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('SOS (Online)')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final size = st['size'] as int;
    final board = (st['board'] as List<dynamic>).cast<String>();
    final turnIdx = st['turnIndex'] as int;
    final s0 = st['score0'] as int;
    final s1 = st['score1'] as int;
    final finished = st['finished'] as bool;
    final p0Id = st['p0Id'] as String;
    final p1Id = st['p1Id'] as String;
    final p0Name = st['p0Name'] as String;
    final p1Name = st['p1Name'] as String;

    final myId = widget.session!.self.id;
    final myIdx = myId == p0Id ? 0 : (myId == p1Id ? 1 : -1);
    final isMyTurn = !finished && myIdx == turnIdx;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS (Wi-Fi Online)', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (widget.session!.isHost)
            TextButton(
              onPressed: () => widget.session!.sendAction({'op': 'reset', 'size': size}),
              child: const Text('Yeni El'),
            ),
        ],
      ),
      body: _buildBody(
        size: size,
        board: board,
        turnName: turnIdx == 0 ? p0Name : p1Name,
        p0Score: '$p0Name: $s0',
        p1Score: '$p1Name: $s1',
        finished: finished,
        winnerText: s0 == s1
            ? 'Berabere!'
            : '${s0 > s1 ? p0Name : p1Name} Kazandı!',
        canTap: isMyTurn,
        onTapCell: (i) {
          if (isMyTurn && board[i].isEmpty) {
            widget.session!.sendAction({
              'op': 'move',
              'index': i,
              'letter': _selectedLetter,
            });
          }
        },
      ),
    );
  }

  void _triggerBotIfNeeded() {
    if (!_vsBot || _engine.finished || _engine.turnIndex != 1) return;
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted || _engine.finished || _engine.turnIndex != 1) return;
      final move = _engine.pickBotMove();
      if (move != null) {
        _engine.playAt(move.$1, move.$2);
        setState(() {});
        _triggerBotIfNeeded(); // Bot SOS yaptıysa tekrar oynar!
      }
    });
  }

  Widget _buildLocal() {
    final p0 = widget.group!.players.first.name;
    final p1 = _vsBot
        ? 'Bot'
        : (widget.group!.players.length > 1
            ? widget.group!.players[1].name
            : 'Oyuncu 2');

    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS', style: TextStyle(fontWeight: FontWeight.w800)),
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
                ButtonSegment(value: 5, label: Text('5×5')),
                ButtonSegment(value: 6, label: Text('6×6')),
                ButtonSegment(value: 7, label: Text('7×7')),
              ],
              selected: {_engine.size},
              onSelectionChanged: (s) => setState(() {
                _engine = SosEngine(size: s.first);
              }),
            ),
          ),
          Expanded(
            child: _buildBody(
              size: _engine.size,
              board: _engine.board,
              turnName: _engine.turnIndex == 0 ? p0 : p1,
              p0Score: '$p0: ${_engine.score0}',
              p1Score: '$p1: ${_engine.score1}',
              finished: _engine.finished,
              winnerText: _engine.score0 == _engine.score1
                  ? 'Berabere!'
                  : '${_engine.score0 > _engine.score1 ? p0 : p1} Kazandı!',
              canTap: !_engine.finished && (!(_vsBot && _engine.turnIndex == 1)),
              onTapCell: (i) {
                final res = _engine.playAt(i, _selectedLetter);
                if (res >= 0) {
                  HapticFeedback.lightImpact();
                  setState(() {});
                  _triggerBotIfNeeded();
                }
              },
            ),
          ),
          if (_engine.finished)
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

  Widget _buildBody({
    required int size,
    required List<String> board,
    required String turnName,
    required String p0Score,
    required String p1Score,
    required bool finished,
    required String winnerText,
    required bool canTap,
    required ValueChanged<int> onTapCell,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Chip(label: Text(p0Score)),
              Chip(label: Text(p1Score)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            finished ? winnerText : 'Sıra: $turnName (SOS yapan tekrar oynar!)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: finished ? AppTheme.primary : AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'S', label: Text('S Koy')),
              ButtonSegment(value: 'O', label: Text('O Koy')),
            ],
            selected: {_selectedLetter},
            onSelectionChanged: (s) => setState(() => _selectedLetter = s.first),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: size,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: size * size,
                  itemBuilder: (_, i) {
                    final letter = board[i];
                    final color = letter == 'S'
                        ? AppTheme.primary
                        : (letter == 'O' ? AppTheme.secondary : AppTheme.textPrimary);
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: canTap ? () => onTapCell(i) : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: letter.isNotEmpty
                                ? color.withValues(alpha: 0.6)
                                : AppTheme.borderDark,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          letter,
                          style: TextStyle(
                            fontSize: size == 5 ? 24 : 18,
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
          ),
        ],
      ),
    );
  }
}
