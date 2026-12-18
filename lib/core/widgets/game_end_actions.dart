import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Oyun bittiğinde kullanıcıları lobiye atmak yerine sunulan
/// kesintisiz oyun değişimi aksiyonları.
class GameEndActions extends StatelessWidget {
  final VoidCallback onPlayAgain;
  final VoidCallback onSwitchGame;

  const GameEndActions({
    super.key,
    required this.onPlayAgain,
    required this.onSwitchGame,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: onPlayAgain,
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Aynı grupla tekrar oyna'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onSwitchGame,
          icon: const Icon(Icons.grid_view_rounded),
          label: const Text('Başka bir oyuna geç'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
