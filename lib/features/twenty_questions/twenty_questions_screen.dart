import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';

const List<(String word, String category)> _twentyQItems = [
  ('Uçak', 'Araç'),
  ('Karpuz', 'Yiyecek'),
  ('Penguen', 'Hayvan'),
  ('Gitar', 'Müzik'),
  ('Ay', 'Uzay'),
  ('Çaydanlık', 'Ev Eşyası'),
  ('Gözlük', 'Aksesuar'),
  ('Denizaltı', 'Araç'),
  ('Piramit', 'Yapı'),
  ('Kahve', 'İçecek'),
];

/// 20 Soru (Evet / Hayır) - Tek Telefon Oyunu.
class TwentyQuestionsScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const TwentyQuestionsScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<TwentyQuestionsScreen> createState() => _TwentyQuestionsScreenState();
}

class _TwentyQuestionsScreenState extends State<TwentyQuestionsScreen> {
  final Random _rng = Random();
  late Player _keeper;
  late (String, String) _secret;
  int _questionsUsed = 0;
  bool _finished = false;
  bool _guessedRight = false;

  @override
  void initState() {
    super.initState();
    _setupRound();
  }

  void _setupRound() {
    _keeper = widget.group.players[_rng.nextInt(widget.group.players.length)];
    _secret = _twentyQItems[_rng.nextInt(_twentyQItems.length)];
    _questionsUsed = 0;
    _finished = false;
    _guessedRight = false;
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return Scaffold(
        appBar: AppBar(title: const Text('20 Soru · Sonuç')),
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
                      Icon(
                        _guessedRight ? Icons.check_circle_rounded : Icons.help_outline_rounded,
                        size: 56,
                        color: _guessedRight ? AppTheme.primary : AppTheme.danger,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _guessedRight
                            ? 'Tebrikler! $_questionsUsed soruda bildiniz!'
                            : '20 soru doldu, bulunamadı!',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Gizli Kelime: ${_secret.$1} (${_secret.$2})',
                        style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              GameEndActions(
                onPlayAgain: () => setState(_setupRound),
                onSwitchGame: widget.onSwitchGame,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('20 Soru (Evet / Hayır)', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Chip(
                label: Text('Kalan Soru: ${20 - _questionsUsed} / 20'),
              ),
            ),
            const SizedBox(height: 12),
            HoldToReveal(
              playerName: _keeper.name,
              promptText: 'Gizli kelimeyi sadece ${_keeper.name} basılı tutup görsün',
              revealedContent: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _secret.$2,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _secret.$1,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const Text(
              'Grup soru sordukça +1 soru ekle; doğru tahmin edilirse "Bildiler!" de:',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _questionsUsed++;
                        if (_questionsUsed >= 20) {
                          _guessedRight = false;
                          _finished = true;
                        }
                      });
                    },
                    child: const Text('+1 Soru Soruldu'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _guessedRight = true;
                        _finished = true;
                      });
                    },
                    child: const Text('Bildiler!'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
