import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

const List<String> defaultForeheadWords = [
  'Mustafa Kemal Atatürk',
  'Barış Manço',
  'Harry Potter',
  'Spider-Man',
  'Penguen',
  'Astronot',
  'Kahve Makinesi',
  'Tarkan',
  'Einstein',
  'Şrek',
  'Korsan',
  'İtfaiyeci',
  'Dondurma',
  'Messi',
  'Ahtapot',
  'Nasreddin Hoca',
  'Batman',
  'Robot',
  'Piyanist',
  'Kaplumbağa',
];

enum _ForeheadPhase { ready, playing, finished }

/// Ben Kimim? (Alına Koyma) - Tek Telefon Oyunu.
/// Oyuncu telefonu alnına tutar; diğerleri ipucu verir.
class ForeheadGuessScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const ForeheadGuessScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<ForeheadGuessScreen> createState() => _ForeheadGuessScreenState();
}

class _ForeheadGuessScreenState extends State<ForeheadGuessScreen> {
  _ForeheadPhase _phase = _ForeheadPhase.ready;
  int _playerIndex = 0;
  int _durationSeconds = 60;
  int _secondsLeft = 60;
  Timer? _timer;

  late List<String> _words;
  int _wordIndex = 0;
  final List<String> _correctWords = [];
  final List<String> _passedWords = [];
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _words = List<String>.from(defaultForeheadWords)..shuffle(_rng);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRound() {
    _timer?.cancel();
    _correctWords.clear();
    _passedWords.clear();
    setState(() {
      _secondsLeft = _durationSeconds;
      _phase = _ForeheadPhase.playing;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() => _phase = _ForeheadPhase.finished);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _nextWord() {
    _wordIndex++;
    if (_wordIndex >= _words.length) {
      _words.shuffle(_rng);
      _wordIndex = 0;
    }
  }

  void _markCorrect() {
    HapticFeedback.lightImpact();
    setState(() {
      _correctWords.add(_words[_wordIndex]);
      _nextWord();
    });
  }

  void _markPass() {
    HapticFeedback.selectionClick();
    setState(() {
      _passedWords.add(_words[_wordIndex]);
      _nextWord();
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.group.players[_playerIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ben Kimim? (Alına Koyma)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: switch (_phase) {
        _ForeheadPhase.ready => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Text(
                  player.name,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Telefonu ekranı arkadaşlarına bakacak şekilde alnına koy.\nArkadaşlarının ipuçlarıyla kelimeyi bil!',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 45, label: Text('45 sn')),
                    ButtonSegment(value: 60, label: Text('60 sn')),
                    ButtonSegment(value: 90, label: Text('90 sn')),
                  ],
                  selected: {_durationSeconds},
                  onSelectionChanged: (s) =>
                      setState(() => _durationSeconds = s.first),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _startRound,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Başlat'),
                ),
              ],
            ),
          ),
        _ForeheadPhase.playing => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Chip(label: Text('Doğru: ${_correctWords.length}')),
                    Text(
                      '$_secondsLeft sn',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: _secondsLeft <= 10
                            ? AppTheme.danger
                            : AppTheme.primary,
                      ),
                    ),
                    Chip(label: Text('Pas: ${_passedWords.length}')),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 48,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppTheme.primary, width: 2),
                  ),
                  child: Text(
                    _words[_wordIndex],
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _markPass,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                        icon: const Icon(Icons.skip_next_rounded),
                        label: const Text('PAS'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _markCorrect,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('BİLDİM!'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        _ForeheadPhase.finished => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          '${player.name}: ${_correctWords.length} Doğru!',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pas geçilen: ${_passedWords.length}',
                          style: const TextStyle(color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      ..._correctWords.map(
                        (w) => ListTile(
                          leading: const Icon(
                            Icons.check_circle_rounded,
                            color: AppTheme.primary,
                          ),
                          title: Text(w),
                        ),
                      ),
                      ..._passedWords.map(
                        (w) => ListTile(
                          leading: const Icon(
                            Icons.cancel_outlined,
                            color: AppTheme.textSecondary,
                          ),
                          title: Text(
                            w,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _playerIndex =
                          (_playerIndex + 1) % widget.group.players.length;
                      _phase = _ForeheadPhase.ready;
                    });
                  },
                  icon: const Icon(Icons.person_rounded),
                  label: const Text('Sıradaki Oyuncuya Geç'),
                ),
                const SizedBox(height: 10),
                GameEndActions(
                  onPlayAgain: _startRound,
                  onSwitchGame: widget.onSwitchGame,
                ),
              ],
            ),
          ),
      },
    );
  }
}
