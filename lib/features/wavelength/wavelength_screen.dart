import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';

const List<(String left, String right)> _spectrums = [
  ('Soğuk', 'Sıcak'),
  ('Kötü Film', 'Başyapıt'),
  ('Ucuz', 'Lüks'),
  ('Sıkıcı', 'Heyecanlı'),
  ('Masum', 'Tehlikeli'),
  ('Eski Moda', 'Fütüristik'),
  ('Hafif', 'Ağır'),
  ('Kolay', 'İmkansız'),
];

/// Dalga Boyu (Wavelength Tarzı) - Telepati & Spektrum Tahmin Oyunu.
class WavelengthScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const WavelengthScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<WavelengthScreen> createState() => _WavelengthScreenState();
}

class _WavelengthScreenState extends State<WavelengthScreen> {
  final Random _rng = Random();
  int _round = 1;
  int _score = 0;
  int _psychicIdx = 0;
  late (String, String) _spectrum;
  late double _target;
  double _guess = 50;
  bool _revealed = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _nextRound(resetScore: true);
  }

  void _nextRound({bool resetScore = false}) {
    if (resetScore) {
      _round = 1;
      _score = 0;
      _psychicIdx = 0;
      _finished = false;
    } else {
      _round++;
      _psychicIdx = (_psychicIdx + 1) % widget.group.players.length;
    }
    _spectrum = _spectrums[_rng.nextInt(_spectrums.length)];
    _target = 10 + _rng.nextInt(81).toDouble(); // 10..90
    _guess = 50;
    _revealed = false;
  }

  void _lockGuess() {
    final diff = (_guess - _target).abs();
    final pts = diff <= 5
        ? 4
        : diff <= 12
            ? 3
            : diff <= 20
                ? 2
                : 0;
    setState(() {
      _score += pts;
      _revealed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dalga Boyu · Sonuç')),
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
                      const Icon(Icons.graphic_eq_rounded, size: 52, color: AppTheme.primary),
                      const SizedBox(height: 10),
                      Text(
                        'Grup Telepati Skoru: $_score',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              GameEndActions(
                onPlayAgain: () => setState(() => _nextRound(resetScore: true)),
                onSwitchGame: widget.onSwitchGame,
              ),
            ],
          ),
        ),
      );
    }

    final psychic = widget.group.players[_psychicIdx];
    final diff = (_guess - _target).abs();

    return Scaffold(
      appBar: AppBar(
        title: Text('Dalga Boyu · Tur $_round (Skor: $_score)',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        actions: [
          TextButton(
            onPressed: () => setState(() => _finished = true),
            child: const Text('Bitir'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HoldToReveal(
              key: ValueKey('wl_$_round'),
              playerName: 'Medyum: ${psychic.name}',
              promptText: 'Gizli hedefi görmek için basılı tut ve ipucu ver',
              revealedContent: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${_spectrum.$1}  ↔  ${_spectrum.$2}'),
                  const SizedBox(height: 8),
                  Text(
                    'Hedef Nokta: ${_target.round()} / 100',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_spectrum.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(_spectrum.$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
            Slider(
              value: _guess,
              min: 0,
              max: 100,
              divisions: 100,
              label: '${_guess.round()}',
              onChanged: _revealed ? null : (v) => setState(() => _guess = v),
            ),
            Text(
              'Grup Tahmini: ${_guess.round()}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (_revealed) ...[
              const SizedBox(height: 12),
              Card(
                color: AppTheme.primary.withValues(alpha: 0.16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Gerçek Hedef: ${_target.round()} (Fark: ${diff.round()})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
            ],
            const Spacer(),
            ElevatedButton(
              onPressed: _revealed
                  ? () => setState(() => _nextRound())
                  : _lockGuess,
              child: Text(_revealed ? 'Sonraki Tur' : 'Tahmini Kilitle'),
            ),
          ],
        ),
      ),
    );
  }
}
