import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

const List<String> _hangmanWords = [
  'KAHRAMAN',
  'OKYANUS',
  'MİMARLIK',
  'TEKNOLOJİ',
  'MACERA',
  'İSTANBUL',
  'BİLİM',
  'GEZEGEN',
  'KÜTÜPHANE',
  'FESTİVAL',
];

const List<String> _turkishAlphabet = [
  'A', 'B', 'C', 'Ç', 'D', 'E', 'F', 'G', 'Ğ', 'H',
  'I', 'İ', 'J', 'K', 'L', 'M', 'N', 'O', 'Ö', 'P',
  'R', 'S', 'Ş', 'T', 'U', 'Ü', 'V', 'Y', 'Z',
];

/// Hem Tek Telefon hem Online Wi-Fi Oda Adam Asmaca (Hangman).
class HangmanScreen extends StatefulWidget {
  final PlayerGroup? group;
  final LanSession? session;
  final VoidCallback? onSwitchGame;

  const HangmanScreen({
    super.key,
    this.group,
    this.session,
    this.onSwitchGame,
  }) : assert(group != null || session != null);

  @override
  State<HangmanScreen> createState() => _HangmanScreenState();
}

class _HangmanScreenState extends State<HangmanScreen> {
  final Random _rng = Random();
  late String _word;
  final Set<String> _guessed = {};
  int _mistakes = 0;
  static const int maxMistakes = 6;

  Map<String, dynamic>? _netState;
  StreamSubscription<({String playerId, Map<String, dynamic> action})>?
      _actionSub;
  StreamSubscription<Map<String, dynamic>>? _stateSub;

  bool get _isOnline => widget.session != null;

  @override
  void initState() {
    super.initState();
    _word = _hangmanWords[_rng.nextInt(_hangmanWords.length)];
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
    widget.session!.broadcastGameState({
      'word': _word,
      'guessed': _guessed.toList(),
      'mistakes': _mistakes,
    });
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final op = ev.action['op'] as String?;
    if (op == 'guess') {
      final letter = ev.action['letter'] as String;
      if (_guessed.contains(letter) || _mistakes >= maxMistakes) return;
      _guessed.add(letter);
      if (!_word.contains(letter)) _mistakes++;
      _broadcastNet();
    } else if (op == 'reset' && ev.playerId == widget.session!.self.id) {
      _word = _hangmanWords[_rng.nextInt(_hangmanWords.length)];
      _guessed.clear();
      _mistakes = 0;
      _broadcastNet();
    }
  }

  void _guessLocal(String letter) {
    if (_guessed.contains(letter) || _mistakes >= maxMistakes) return;
    setState(() {
      _guessed.add(letter);
      if (!_word.contains(letter)) _mistakes++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final word = _isOnline ? (_netState?['word'] as String? ?? '') : _word;
    final guessed = _isOnline
        ? ((_netState?['guessed'] as List<dynamic>?) ?? []).cast<String>().toSet()
        : _guessed;
    final mistakes = _isOnline ? (_netState?['mistakes'] as int? ?? 0) : _mistakes;

    if (_isOnline && _netState == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Adam Asmaca (Online)')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final won = word.isNotEmpty && word.split('').every(guessed.contains);
    final lost = mistakes >= maxMistakes;
    final finished = won || lost;

    final masked = word
        .split('')
        .map((ch) => (guessed.contains(ch) || finished) ? ch : '_')
        .join(' ');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isOnline ? 'Adam Asmaca (Wi-Fi Online)' : 'Adam Asmaca',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_isOnline || widget.session!.isHost)
            TextButton(
              onPressed: () {
                if (_isOnline) {
                  widget.session!.sendAction({'op': 'reset'});
                } else {
                  setState(() {
                    _word = _hangmanWords[_rng.nextInt(_hangmanWords.length)];
                    _guessed.clear();
                    _mistakes = 0;
                  });
                }
              },
              child: const Text('Yeni Kelime'),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Chip(
              label: Text('Kalan Hak: ${maxMistakes - mistakes} / $maxMistakes'),
            ),
            const SizedBox(height: 16),
            Text(
              masked,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                color: won
                    ? AppTheme.primary
                    : (lost ? AppTheme.danger : AppTheme.textPrimary),
              ),
              textAlign: TextAlign.center,
            ),
            if (finished) ...[
              const SizedBox(height: 10),
              Text(
                won ? 'TEBRİKLER! BİLDİNİZ!' : 'KAYBETTİNİZ! Kelime: $word',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: won ? AppTheme.primary : AppTheme.danger,
                ),
              ),
            ],
            const Spacer(),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: _turkishAlphabet.map((letter) {
                final used = guessed.contains(letter);
                return SizedBox(
                  width: 42,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: (used || finished)
                        ? null
                        : () {
                            if (_isOnline) {
                              widget.session!.sendAction({
                                'op': 'guess',
                                'letter': letter,
                              });
                            } else {
                              _guessLocal(letter);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: used
                          ? (word.contains(letter)
                              ? AppTheme.primary.withValues(alpha: 0.3)
                              : AppTheme.danger.withValues(alpha: 0.3))
                          : AppTheme.cardDark,
                      foregroundColor: AppTheme.textPrimary,
                    ),
                    child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            if (finished && !_isOnline)
              GameEndActions(
                onPlayAgain: () => setState(() {
                  _word = _hangmanWords[_rng.nextInt(_hangmanWords.length)];
                  _guessed.clear();
                  _mistakes = 0;
                }),
                onSwitchGame: widget.onSwitchGame ?? () => Navigator.pop(context),
              ),
          ],
        ),
      ),
    );
  }
}
