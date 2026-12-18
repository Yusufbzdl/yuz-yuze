import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

const List<String> defaultMostLikelyQuestions = [
  'Bu grupta en çok kim ıssız bir adada hayatta kalır?',
  'Bu grupta en çok kim mesajlara 3 gün sonra cevap verir?',
  'Bu grupta en çok kim bir korku filminde ilk elenen olur?',
  'Bu grupta en çok kim spontane bir yurt dışı bileti alır?',
  'Bu grupta en çok kim kendi şakasına herkesten önce güler?',
  'Bu grupta en çok kim gizli bir milyoner çıkabilir?',
  'Bu grupta en çok kim alarmını 10 kez erteleyip yine geç kalır?',
  'Bu grupta en çok kim bir yarışma programını kazanır?',
  'Bu grupta en çok kim gecenin sonunda hâlâ enerji doludur?',
  'Bu grupta en çok kim yemek siparişini 20 dakikada seçer?',
];

enum _VotePhase { voting, revealResult, finished }

/// Oylama / En Çok Kim? - Tek Telefon Gizli Oylama Oyunu.
class MostLikelyScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const MostLikelyScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<MostLikelyScreen> createState() => _MostLikelyScreenState();
}

class _MostLikelyScreenState extends State<MostLikelyScreen> {
  _VotePhase _phase = _VotePhase.voting;
  late List<String> _questions;
  int _qIndex = 0;
  int _voterIndex = 0;
  final Map<String, int> _votes = {};
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _questions = List<String>.from(defaultMostLikelyQuestions)..shuffle(_rng);
  }

  void _castVote(Player target) {
    HapticFeedback.lightImpact();
    _votes[target.id] = (_votes[target.id] ?? 0) + 1;
    if (_voterIndex + 1 < widget.group.players.length) {
      setState(() => _voterIndex++);
    } else {
      setState(() => _phase = _VotePhase.revealResult);
    }
  }

  void _nextQuestion() {
    if (_qIndex + 1 >= _questions.length) {
      setState(() => _phase = _VotePhase.finished);
      return;
    }
    setState(() {
      _qIndex++;
      _voterIndex = 0;
      _votes.clear();
      _phase = _VotePhase.voting;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'En Çok Kim?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (_phase != _VotePhase.finished)
            TextButton(
              onPressed: () => setState(() => _phase = _VotePhase.finished),
              child: const Text('Bitir'),
            ),
        ],
      ),
      body: switch (_phase) {
        _VotePhase.voting => _buildVoting(),
        _VotePhase.revealResult => _buildResult(),
        _VotePhase.finished => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Icon(
                  Icons.how_to_vote_rounded,
                  size: 56,
                  color: AppTheme.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Oylama Tamamlandı!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                GameEndActions(
                  onPlayAgain: () => setState(() {
                    _questions.shuffle(_rng);
                    _qIndex = 0;
                    _voterIndex = 0;
                    _votes.clear();
                    _phase = _VotePhase.voting;
                  }),
                  onSwitchGame: widget.onSwitchGame,
                ),
              ],
            ),
          ),
      },
    );
  }

  Widget _buildVoting() {
    final voter = widget.group.players[_voterIndex];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Soru ${_qIndex + 1} · Oy veren: ${voter.name}',
            style: const TextStyle(
              color: AppTheme.secondary,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _questions[_qIndex],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Gizlice oy ver ve telefonu sıradaki kişiye uzat:',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: widget.group.players.length,
              itemBuilder: (_, i) {
                final p = widget.group.players[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(Icons.touch_app_rounded),
                    onTap: () => _castVote(p),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final sorted = List<Player>.from(widget.group.players)
      ..sort((a, b) => (_votes[b.id] ?? 0).compareTo(_votes[a.id] ?? 0));

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                _questions[_qIndex],
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.builder(
              itemCount: sorted.length,
              itemBuilder: (_, i) {
                final p = sorted[i];
                final count = _votes[p.id] ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: i == 0
                          ? AppTheme.secondary.withValues(alpha: 0.25)
                          : AppTheme.surfaceDark,
                      child: Text(
                        '#${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: i == 0
                              ? AppTheme.secondary
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: Chip(label: Text('$count oy')),
                  ),
                );
              },
            ),
          ),
          ElevatedButton.icon(
            onPressed: _nextQuestion,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Sonraki Soru'),
          ),
        ],
      ),
    );
  }
}
