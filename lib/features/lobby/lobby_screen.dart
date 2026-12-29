import 'package:flutter/material.dart';
import 'dart:math';
import '../../core/models/game_info.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/network_visuals.dart';
import '../lan_lobby/lan_lobby_screen.dart';
import 'group_editor_sheet.dart';

/// 3 Ana Oyun Modlu (Tek Başına · Yanındaki Arkadaşlarla · Online Aktif Oyuncular)
/// Modern Ana Lobi Ekranı.
class LobbyScreen extends StatefulWidget {
  final StorageService storage;
  final bool lowAnimationMode;
  final ValueChanged<bool> onToggleLowAnimation;
  final ValueChanged<PlayerGroup> onStartWithGroup;

  const LobbyScreen({
    super.key,
    required this.storage,
    required this.lowAnimationMode,
    required this.onToggleLowAnimation,
    required this.onStartWithGroup,
  });

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  late List<PlayerGroup> _groups;
  String? _activeGroupId;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _reloadGroups();
  }

  void _reloadGroups() {
    _groups = widget.storage.getGroups();
    _activeGroupId = widget.storage.getActiveGroupId();
    if (_activeGroupId == null && _groups.isNotEmpty) {
      _activeGroupId = _groups.first.id;
    }
  }

  PlayerGroup? get _activeGroup {
    if (_groups.isEmpty) return null;
    return _groups.firstWhere(
      (g) => g.id == _activeGroupId,
      orElse: () => _groups.first,
    );
  }

  void _startSoloMode() {
    final soloGroup = PlayerGroup(
      id: 'solo_quick',
      name: 'Tek Başına (Solo)',
      players: const [Player(id: 'solo_p1', name: 'Sen')],
      updatedAt: DateTime.now(),
    );
    widget.onStartWithGroup(soloGroup);
  }

  Future<void> _openGroupEditor({PlayerGroup? group}) async {
    final saved = await showModalBottomSheet<PlayerGroup>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          GroupEditorSheet(storage: widget.storage, initialGroup: group),
    );
    if (saved != null) {
      setState(() {
        _reloadGroups();
        _activeGroupId = saved.id;
      });
    }
  }

  Future<void> _deleteGroup(PlayerGroup group) async {
    await widget.storage.deleteGroup(group.id);
    setState(_reloadGroups);
  }

  void _showSurpriseGame(PlayerGroup? active) {
    final playerCount = active?.players.length ?? 1;
    final compatible = mvpGames
        .where(
          (game) => playerCount == 1
              ? game.supportsSolo
              : game.supportsPlayerCount(playerCount),
        )
        .toList();

    if (compatible.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu grup için uygun bir oyun bulunamadı.'),
        ),
      );
      return;
    }

    final game = compatible[_random.nextInt(compatible.length)];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardDark,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: GameCoverImage(
                imageUrl: game.coverImageUrl,
                fallbackIcon: game.icon,
                accentColor: game.accentColor,
                height: 150,
                borderRadius: BorderRadius.zero,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Sürpriz seçilim: ${game.title}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              game.description,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.35,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                if (active != null) {
                  widget.onStartWithGroup(active);
                } else {
                  _openGroupEditor();
                }
              },
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Oyun Seçimine Git'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeGroup;
    final totalGames = mvpGames.length + lanGames.length;
    final soloGames = mvpGames.where((g) => g.supportsSolo).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
          children: [
            // Üst Bar
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.info],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.diversity_3_rounded,
                    color: Colors.black,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Yüz Yüze',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Ekrana değil, birbirine bak · $totalGames Oyun',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Pil Dostu Mod (Düşük Animasyon)',
                  onPressed: () =>
                      widget.onToggleLowAnimation(!widget.lowAnimationMode),
                  icon: Icon(
                    widget.lowAnimationMode
                        ? Icons.battery_saver_rounded
                        : Icons.auto_awesome_rounded,
                    color: widget.lowAnimationMode
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 3 Hızlı Mod Kartı
            LayoutBuilder(
              builder: (context, constraints) {
                final gap = constraints.maxWidth < 380 ? 6.0 : 10.0;
                final cardWidth = (constraints.maxWidth - (gap * 2)) / 3;
                return Row(
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _ModeQuickCard(
                        title: 'Tek Başına',
                        subtitle: '${soloGames.length} Solo/Bot',
                        icon: Icons.person_rounded,
                        color: AppTheme.secondary,
                        onTap: _startSoloMode,
                      ),
                    ),
                    SizedBox(width: gap),
                    SizedBox(
                      width: cardWidth,
                      child: _ModeQuickCard(
                        title: 'Arkadaşlarla',
                        subtitle: '${mvpGames.length} Tek Tel',
                        icon: Icons.groups_rounded,
                        color: AppTheme.primary,
                        onTap: active == null
                            ? () => _openGroupEditor()
                            : () => widget.onStartWithGroup(active),
                      ),
                    ),
                    SizedBox(width: gap),
                    SizedBox(
                      width: cardWidth,
                      child: _ModeQuickCard(
                        title: 'Online / Wi-Fi',
                        subtitle: '${lanGames.length} Çoklu Tel',
                        icon: Icons.public_rounded,
                        color: AppTheme.info,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const LanLobbyScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),

            // Görsel Hero Banner + Tek Telefon Başlat
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.45),
                ),
                color: AppTheme.cardDark,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      const GameCoverImage(
                        imageUrl:
                            'https://images.unsplash.com/photo-1511632765486-a01980e01a18?auto=format&fit=crop&w=1000&q=75',
                        fallbackIcon: Icons.celebration_rounded,
                        accentColor: AppTheme.primary,
                        height: 130,
                        borderRadius: BorderRadius.zero,
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'YÜZ YÜZE & SOLO OYUN KUTUSU',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              active == null
                                  ? '30 saniyede masayı kur veya tek başına oyna'
                                  : 'Aktif Grup: ${active.name} (${active.players.length} kişi)',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (active != null) ...[
                          SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: active.players.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, i) {
                                final p = active.players[i];
                                return Row(
                                  children: [
                                    PlayerAvatar(name: p.name, size: 30),
                                    const SizedBox(width: 6),
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                        ] else ...[
                          const Text(
                            'İster tek başına Bot’a karşı, ister yanındaki arkadaşlarınla tek telefonda, ister Wi-Fi / Online odada oyna.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: active == null
                                    ? () => _openGroupEditor()
                                    : () => widget.onStartWithGroup(active),
                                icon: Icon(
                                  active == null
                                      ? Icons.group_add_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                                label: Text(
                                  active == null
                                      ? 'Oyuncu / Grup Ekle'
                                      : '${mvpGames.length} Oyunu Gör ve Başla',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Sürpriz Oyun',
                              onPressed: () => _showSurpriseGame(active),
                              icon: const Icon(Icons.shuffle_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Tek Telefon Oyunları Vitrini (20 Oyun)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tek Telefon Oyunları (${mvpGames.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextButton(
                  onPressed: active == null
                      ? _startSoloMode
                      : () => widget.onStartWithGroup(active),
                  child: const Text('Tümünü Gör'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 148,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: mvpGames.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final game = mvpGames[i];
                  return GestureDetector(
                    onTap: active == null
                        ? (game.supportsSolo
                              ? _startSoloMode
                              : () => _openGroupEditor())
                        : () => widget.onStartWithGroup(active),
                    child: Container(
                      width: 210,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.borderDark),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          GameCoverImage(
                            imageUrl: game.coverImageUrl,
                            fallbackIcon: game.icon,
                            accentColor: game.accentColor,
                            height: 148,
                            borderRadius: BorderRadius.zero,
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                game.supportsSolo
                                    ? 'SOLO / GRUP'
                                    : game.category.label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: game.accentColor,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 12,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  game.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  game.modeTag,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 22),

            // Online / Wi-Fi Oda Oyunları Vitrini (11 Oyun)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Online / Wi-Fi Oyunları (${lanGames.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LanLobbyScreen(),
                      ),
                    );
                  },
                  child: const Text('Aktif Lobiyi Aç'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 138,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: lanGames.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final lg = lanGames[i];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LanLobbyScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: 195,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppTheme.info.withValues(alpha: 0.4),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          GameCoverImage(
                            imageUrl: lg.coverImageUrl,
                            fallbackIcon: lg.icon,
                            accentColor: lg.accentColor,
                            height: 138,
                            borderRadius: BorderRadius.zero,
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.info.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'ONLINE / WI-FI',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 10,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lg.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${lg.minPlayers}–${lg.maxPlayers} kişi',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 22),

            // Çoklu Telefon (Yerel Wi-Fi Oda) Kartı
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LanLobbyScreen(),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.info.withValues(alpha: 0.5),
                  ),
                  color: AppTheme.cardDark,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        const GameCoverImage(
                          imageUrl:
                              'https://images.unsplash.com/photo-1610890716171-6b1bb98ffd09?auto=format&fit=crop&w=900&q=70',
                          fallbackIcon: Icons.wifi_tethering_rounded,
                          accentColor: AppTheme.info,
                          height: 96,
                          borderRadius: BorderRadius.zero,
                        ),
                        Positioned(
                          left: 16,
                          bottom: 12,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_tethering_rounded,
                                color: AppTheme.info,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Çoklu Telefon Modu (Wi-Fi Oda)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Aktif online oyuncularla eşleş veya aynı Wi-Fi’da Oda Kur: Okey, Pişti, Son Kart, Bluff, XOX, SOS, 4’lü Sıra, Amiral Battı, Quiz Arena.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: AppTheme.info,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            // Kayıtlı Gruplar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kayıtlı Gruplar & Profiller',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                TextButton.icon(
                  onPressed: () => _openGroupEditor(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Yeni Ekle'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_groups.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: const Text(
                    'Henüz kayıtlı grup yok. Tek kişi (Solo) veya arkadaş grubu eklediğinde avatarlarıyla burada saklanır.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              )
            else
              ..._groups.map((group) {
                final isSelected = active?.id == group.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      await widget.storage.setActiveGroupId(group.id);
                      setState(() => _activeGroupId = group.id);
                    },
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.borderDark,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: isSelected
                                  ? AppTheme.primary
                                  : AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            if (group.players.isNotEmpty)
                              PlayerAvatar(
                                name: group.players.first.name,
                                size: 34,
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${group.name} (${group.players.length})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    group.players.map((p) => p.name).join(', '),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Düzenle',
                              onPressed: () => _openGroupEditor(group: group),
                              icon: const Icon(Icons.edit_outlined, size: 20),
                            ),
                            IconButton(
                              tooltip: 'Sil',
                              onPressed: () => _deleteGroup(group),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ModeQuickCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModeQuickCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withValues(alpha: 0.22), AppTheme.cardDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
