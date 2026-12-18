import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Oyuncu isimlerinden tutarlı gradient renkler ve opsiyonel DiceBear avatarı üreten bileşen.
class PlayerAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool useNetworkAvatar;

  const PlayerAvatar({
    super.key,
    required this.name,
    this.size = 38,
    this.useNetworkAvatar = true,
  });

  static const _palettes = [
    [Color(0xFF10B981), Color(0xFF059669)],
    [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
    [Color(0xFFF59E0B), Color(0xFFD97706)],
    [Color(0xFFEC4899), Color(0xFFBE185D)],
    [Color(0xFF06B6D4), Color(0xFF0E7490)],
  ];

  @override
  Widget build(BuildContext context) {
    final hash = name.codeUnits.fold<int>(0, (a, b) => a + b);
    final colors = _palettes[hash % _palettes.length];
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    final seed = Uri.encodeComponent(name.trim().toLowerCase());
    final avatarUrl =
        'https://api.dicebear.com/9.x/thumbs/png?seed=$seed&size=96';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: useNetworkAvatar
          ? Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: size * 0.44,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: size * 0.44,
                ),
              ),
            ),
    );
  }
}

/// İnternetten kapak görseli yükleyen, yüklenemezse şık gradient + ikon gösteren widget.
class GameCoverImage extends StatelessWidget {
  final String? imageUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final double height;
  final BorderRadius? borderRadius;

  const GameCoverImage({
    super.key,
    required this.imageUrl,
    required this.fallbackIcon,
    required this.accentColor,
    this.height = 130,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accentColor.withValues(alpha: 0.45),
                    AppTheme.cardDark,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            if (imageUrl != null && imageUrl!.isNotEmpty)
              Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(
                    fallbackIcon,
                    size: 48,
                    color: accentColor.withValues(alpha: 0.9),
                  ),
                ),
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return Center(
                    child: Icon(
                      fallbackIcon,
                      size: 44,
                      color: accentColor.withValues(alpha: 0.5),
                    ),
                  );
                },
              )
            else
              Center(
                child: Icon(fallbackIcon, size: 48, color: accentColor),
              ),
            // Alt karartma gradyanı (yazı okunabilirliği için)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
