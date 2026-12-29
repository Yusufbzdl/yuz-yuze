import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

const List<String> _bombCategories = [
  'Meyve veya Sebze',
  'Şehir veya Ülke',
  'Hayvan',
  'Ünlü Kişi',
  'Mutfak Eşyası',
  'Meslek',
  'Film veya Dizi',
  'Spor Dalı',
];

const List<String> _bombLetters = [
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'K', 'M', 'S', 'T', 'Y',
];

/// Bom! (Sıcak Patates) - Elden ele dolaşırken rastgele sürede patlayan kelime oyunu.
class BombPassScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const BombPassScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<BombPassScreen> createState() => _BombPassScreenState();
}

class _BombPassScreenState extends State<BombPassScreen> {
  final Random _rng = Random();
  Timer? _timer;
  int _playerIndex = 0;
  String _category = '';
  String _letter = '';
  bool _running = false;
  bool _exploded = false;
  int _hiddenSecondsLeft = 0;
  int _passes = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startBomb() {
    _timer?.cancel();
    setState(() {
      _category = _bombCategories[_rng.nextInt(_bombCategories.length)];
      _letter = _bombLetters[_rng.nextInt(_bombLetters.length)];
      _hiddenSecondsLeft = 14 + _rng.nextInt(15); // 14..28 sn gizli!
      _running = true;
      _exploded = false;
      _passes = 0;
      _playerIndex = _rng.nextInt(widget.group.players.length);
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      HapticFeedback.selectionClick();
      if (_hiddenSecondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _running = false;
          _exploded = true;
        });
      } else {
        _hiddenSecondsLeft--;
      }
    });
  }

  void _passBomb() {
    if (!_running) return;
    HapticFeedback.lightImpact();
    setState(() {
      _passes++;
      _playerIndex = (_playerIndex + 1) % widget.group.players.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final holder = widget.group.players[_playerIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bom! (Sıcak Patates)', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_running && !_exploded) ...[
              const Spacer(),
              const Icon(Icons.bolt_rounded, size: 72, color: AppTheme.danger),
              const SizedBox(height: 14),
              const Text(
                'Bomba Rastgele Patlar!',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Verilen harfle başlayan uygun kelimeyi söyle ve "Pasla"ya basıp telefonu uzat. Elinde patlayan kaybeder!',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _startBomb,
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger, foregroundColor: Colors.white),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Bombayı Başlat'),
              ),
            ] else if (_running) ...[
              Text(
                'Pas Sayısı: $_passes',
                style: const TextStyle(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppTheme.danger, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Text(
                        'Bomba Elinde: ${holder.name}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.secondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '"$_letter" ile başlayan',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.danger,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _category,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _passBomb,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                ),
                icon: const Icon(Icons.forward_rounded),
                label: const Text('SÖYLEDİM · PASLA!'),
              ),
            ] else ...[
              const Spacer(),
              Card(
                color: AppTheme.danger.withValues(alpha: 0.16),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 64, color: AppTheme.danger),
                      const SizedBox(height: 10),
                      const Text(
                        'BOOM!!',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.danger,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Bomba ${holder.name} elinde patladı!',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              GameEndActions(
                onPlayAgain: _startBomb,
                onSwitchGame: widget.onSwitchGame,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
