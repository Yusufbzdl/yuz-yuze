import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

const List<String> _starterWords = [
  'KAMP',
  'KAHVE',
  'DENİZ',
  'YILDIZ',
  'MASA',
  'KİTAP',
  'ORMAN',
  'RADYO',
];

/// Kelime Zinciri (Son Harften Türet) - Hızlı Refleks Masa Oyunu.
class WordChainScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const WordChainScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<WordChainScreen> createState() => _WordChainScreenState();
}

class _WordChainScreenState extends State<WordChainScreen> {
  final _wordCtrl = TextEditingController();
  late List<Player> _alivePlayers;
  int _turnIndex = 0;
  String _currentWord = '';
  final Set<String> _usedWords = {};
  Timer? _timer;
  int _secondsLeft = 10;
  bool _finished = false;
  String? _errorMsg;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wordCtrl.dispose();
    super.dispose();
  }

  void _startNewGame() {
    _timer?.cancel();
    _alivePlayers = List<Player>.from(widget.group.players);
    _turnIndex = 0;
    _usedWords.clear();
    _currentWord = _starterWords[_rng.nextInt(_starterWords.length)];
    _usedWords.add(_currentWord);
    _finished = false;
    _errorMsg = null;
    _startTurnTimer();
  }

  String get _requiredLetter {
    final last = _currentWord[_currentWord.length - 1];
    // Türkçe yumuşak g için kural kolaylığı
    return last == 'Ğ' ? 'G' : last;
  }

  void _startTurnTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 10);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        _eliminateCurrent();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _eliminateCurrent() {
    _alivePlayers.removeAt(_turnIndex);
    if (_alivePlayers.length <= 1) {
      _timer?.cancel();
      setState(() => _finished = true);
      return;
    }
    if (_turnIndex >= _alivePlayers.length) _turnIndex = 0;
    _wordCtrl.clear();
    _errorMsg = null;
    _startTurnTimer();
  }

  void _submitWord() {
    final word = _wordCtrl.text.trim().toUpperCase();
    if (word.length < 2) {
      setState(() => _errorMsg = 'En az 2 harfli bir kelime yaz.');
      return;
    }
    if (!word.startsWith(_requiredLetter)) {
      setState(() => _errorMsg = '"$_requiredLetter" harfiyle başlamalı!');
      return;
    }
    if (_usedWords.contains(word)) {
      setState(() => _errorMsg = 'Bu kelime daha önce kullanıldı!');
      return;
    }

    HapticFeedback.lightImpact();
    _usedWords.add(word);
    _currentWord = word;
    _turnIndex = (_turnIndex + 1) % _alivePlayers.length;
    _wordCtrl.clear();
    _errorMsg = null;
    _startTurnTimer();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      final winner =
          _alivePlayers.isNotEmpty ? _alivePlayers.first.name : 'Kimse';
      return Scaffold(
        appBar: AppBar(title: const Text('Kelime Zinciri')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 52,
                        color: AppTheme.secondary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$winner Kazandı!',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Toplam ${_usedWords.length} kelimelik zincir kuruldu.',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              GameEndActions(
                onPlayAgain: () => setState(_startNewGame),
                onSwitchGame: widget.onSwitchGame,
              ),
            ],
          ),
        ),
      );
    }

    final current = _alivePlayers[_turnIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Kelime Zinciri',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(label: Text('Kalan: ${_alivePlayers.length} kişi')),
                Text(
                  '$_secondsLeft sn',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: _secondsLeft <= 3 ? AppTheme.danger : AppTheme.primary,
                  ),
                ),
                Chip(label: Text('Zincir: ${_usedWords.length}')),
              ],
            ),
            const Spacer(),
            Text(
              'Sıra: ${current.name}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.secondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      _currentWord,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sonraki kelime "$_requiredLetter" ile başlamalı',
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _wordCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _submitWord(),
              decoration: InputDecoration(
                hintText: '$_requiredLetter... ile başlayan kelime yaz',
                errorText: _errorMsg,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _submitWord,
              icon: const Icon(Icons.send_rounded),
              label: const Text('Onayla & Pasla'),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
