import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Elden ele dolaşan modlarda gizlilik koruması:
/// Kullanıcı parmağını basılı tuttuğu sürece gizli içeriği gösterir,
/// bıraktığı anda anında kapatır.
class HoldToReveal extends StatefulWidget {
  final String playerName;
  final String promptText;
  final Widget revealedContent;
  final Color accentColor;
  final VoidCallback? onRevealedOnce;

  const HoldToReveal({
    super.key,
    required this.playerName,
    required this.revealedContent,
    this.promptText = 'Rolünü görmek için basılı tut',
    this.accentColor = AppTheme.primary,
    this.onRevealedOnce,
  });

  @override
  State<HoldToReveal> createState() => _HoldToRevealState();
}

class _HoldToRevealState extends State<HoldToReveal> {
  bool _isRevealing = false;
  bool _hasRevealed = false;

  void _startReveal() {
    if (_isRevealing) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isRevealing = true;
      if (!_hasRevealed) {
        _hasRevealed = true;
        widget.onRevealedOnce?.call();
      }
    });
  }

  void _stopReveal() {
    if (!_isRevealing) return;
    HapticFeedback.lightImpact();
    setState(() {
      _isRevealing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _startReveal(),
      onPointerUp: (_) => _stopReveal(),
      onPointerCancel: (_) => _stopReveal(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _isRevealing
              ? widget.accentColor.withValues(alpha: 0.14)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isRevealing ? widget.accentColor : AppTheme.borderDark,
            width: _isRevealing ? 2 : 1.5,
          ),
        ),
        child: _isRevealing
            ? widget.revealedContent
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.fingerprint_rounded,
                      size: 48,
                      color: widget.accentColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.playerName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.promptText,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppTheme.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderDark),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.visibility_off_rounded,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Bırakınca otomatik gizlenir',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
