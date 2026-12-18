import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

class _EstimateQuestion {
  final String prompt;
  final int answer;
  final String unit;
  const _EstimateQuestion(this.prompt, this.answer, this.unit);
}

const List<_EstimateQuestion> _estimateQuestions = [
  _EstimateQuestion('Eyfel Kulesi kaç basamaktan oluşur?', 1665, 'basamak'),
  _EstimateQuestion('Bir insan ömrü boyunca ortalama kaç yıl uyur?', 26, 'yıl'),
  _EstimateQuestion('Dünya ile Ay arasındaki ortalama mesafe kaç bin km’dir?', 384, 'bin km'),
  _EstimateQuestion('Türkiye’de kaç adet il vardır?', 81, 'il'),
  _EstimateQuestion('Bir futbol maçında top ortalama kaç dakika oyunda kalır?', 55, 'dakika'),
  _EstimateQuestion('Olimpik bir yüzme havuzunun uzunluğu kaç metredir?', 50, 'metre'),
  _EstimateQuestion('İnsan vücudunda yetişkinlikte kaç kemik bulunur?', 206, 'kemik'),
  _EstimateQuestion('Everest Dağı’nın yüksekliği kaç metredir?', 8848, 'metre'),
];

enum _GuessPhase { input, roundResult, finished }

/// Kim Daha Yakın? (Sayısal Tahmin) - Tek Telefon Oyunu.
class ClosestGuessScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const ClosestGuessScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<ClosestGuessScreen> createState() => _ClosestGuessScreenState();
}

class _ClosestGuessScreenState extends State<ClosestGuessScreen> {
  final _ctrl = TextEditingController();
  late List<_EstimateQuestion> _questions;
  int _qIndex = 0;
  int _playerIndex = 0;
  _GuessPhase _phase = _GuessPhase.input;
  final Map<String, int> _guesses = {};
  final Map<String, int> _scores = {};
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _initGame() {
    _questions = List<_EstimateQuestion>.from(_estimateQuestions)..shuffle(_rng);
    _qIndex = 0;
    _playerIndex = 0;
    _guesses.clear();
    _scores.clear();
    for (final p in widget.group.players) {
      _scores[p.id] = 0;
    }
    _phase = _GuessPhase.input;
  }

  void _submitGuess() {
    final val = int.tryParse(_ctrl.text.trim());
    if (val == null) return;
    final player = widget.group.players[_playerIndex];
    _guesses[player.id] = val;
    _ctrl.clear();

    if (_playerIndex + 1 < widget.group.players.length) {
      setState(() => _playerIndex++);
    } else {
      final target = _questions[_qIndex].answer;
      var bestDiff = 1 << 30;
      for (final p in widget.group.players) {
        final diff = ((_guesses[p.id] ?? 0) - target).abs();
        if (diff < bestDiff) bestDiff = diff;
      }
      for (final p in widget.group.players) {
        if (((_guesses[p.id] ?? 0) - target).abs() == bestDiff) {
          _scores[p.id] = (_scores[p.id] ?? 0) + 1;
        }
      }
      setState(() => _phase = _GuessPhase.roundResult);
    }
  }

  void _nextQuestion() {
    if (_qIndex + 1 >= 5 || _qIndex + 1 >= _questions.length) {
      setState(() => _phase = _GuessPhase.finished);
      return;
    }
    setState(() {
      _qIndex++;
      _playerIndex = 0;
      _guesses.clear();
      _phase = _GuessPhase.input;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_qIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Kim Daha Yakın?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: switch (_phase) {
        _GuessPhase.input => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Soru ${_qIndex + 1} / 5',
                  style: const TextStyle(color: AppTheme.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      q.prompt,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Tahmin Sırası: ${widget.group.players[_playerIndex].name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ctrl,
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _submitGuess(),
                  decoration: InputDecoration(
                    labelText: 'Gizli Tahminin (${q.unit})',
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: _submitGuess,
                  child: const Text('Kaydet ve Telefonu Uzat'),
                ),
                const Spacer(),
              ],
            ),
          ),
        _GuessPhase.roundResult => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  color: AppTheme.primary.withValues(alpha: 0.16),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Text(
                          'Gerçek Cevap',
                          style: TextStyle(color: AppTheme.primary),
                        ),
                        Text(
                          '${q.answer} ${q.unit}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: (List<Player>.from(widget.group.players)
                          ..sort((a, b) => ((_guesses[a.id] ?? 0) - q.answer)
                              .abs()
                              .compareTo(
                                  ((_guesses[b.id] ?? 0) - q.answer).abs())))
                        .map((p) {
                      final g = _guesses[p.id] ?? 0;
                      final diff = (g - q.answer).abs();
                      return ListTile(
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('Tahmin: $g (Fark: $diff)'),
                        trailing: Chip(label: Text('${_scores[p.id] ?? 0} puan')),
                      );
                    }).toList(),
                  ),
                ),
                ElevatedButton(
                  onPressed: _nextQuestion,
                  child: const Text('Sonraki Soru'),
                ),
              ],
            ),
          ),
        _GuessPhase.finished => Padding(
            padding: const EdgeInsets.all(20),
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
                        const Text(
                          'Skor Tablosu',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...(List<Player>.from(widget.group.players)
                              ..sort((a, b) => (_scores[b.id] ?? 0)
                                  .compareTo(_scores[a.id] ?? 0)))
                            .map((p) => Text(
                                  '${p.name}: ${_scores[p.id] ?? 0} puan',
                                  style: const TextStyle(fontSize: 16),
                                )),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                GameEndActions(
                  onPlayAgain: () => setState(_initGame),
                  onSwitchGame: widget.onSwitchGame,
                ),
              ],
            ),
          ),
      },
    );
  }
}
