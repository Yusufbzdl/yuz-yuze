import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../lan_lobby/lan_lobby_screen.dart';
import 'group_editor_sheet.dart';

/// Hızlı Başlangıç (Lobi) ekranı.
/// Zorunlu üyelik olmadan 30 saniyeden kısa sürede ilk oyuna geçiş sağlar.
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

  Future<void> _openGroupEditor({PlayerGroup? group}) async {
    final saved = await showModalBottomSheet<PlayerGroup>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GroupEditorSheet(
        storage: widget.storage,
        initialGroup: group,
      ),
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

  @override
  Widget build(BuildContext context) {
    final active = _activeGroup;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            // Başlık & Vizyon
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.diversity_3_rounded,
                    color: AppTheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yüz Yüze',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Ekrana değil, birbirine bak · 14 Oyun',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w600,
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
            const SizedBox(height: 22),

            // Ana Eylem Kartı: Tek Telefon Modu (Pass & Play)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primary.withValues(alpha: 0.18),
                    AppTheme.cardDark,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.smartphone_rounded,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Tek Telefon Modu (Pass & Play)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    active == null
                        ? 'İnternet gerekmez. Arkadaşlarının isimlerini gir ve 30 saniyede oyuna başla.'
                        : 'Seçili Grup: ${active.name} (${active.players.length} kişi)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (active != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      active.players.map((p) => p.name).join(' · '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: active == null
                        ? () => _openGroupEditor()
                        : () => widget.onStartWithGroup(active),
                    icon: Icon(
                      active == null
                          ? Icons.group_add_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      active == null ? 'Oyuncu Grubu Oluştur' : 'Oyun Seç ve Başla',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kayıtlı Gruplar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kayıtlı Gruplar',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                TextButton.icon(
                  onPressed: () => _openGroupEditor(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Yeni Grup'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_groups.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: const Text(
                    'Henüz kayıtlı grup yok. Bir kez isimleri eklediğinde burada saklanır.',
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${group.name} (${group.players.length})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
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

            const SizedBox(height: 16),

            // Çoklu Telefon (Yerel Wi-Fi Oda) Kartı
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LanLobbyScreen(),
                  ),
                );
              },
              child: Card(
                color: AppTheme.surfaceDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: AppTheme.info.withValues(alpha: 0.5)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.info.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.wifi_tethering_rounded,
                          color: AppTheme.info,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Çoklu Telefon Modu (Wi-Fi Oda)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppTheme.info,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Aynı Wi-Fi’da Oda Kur veya Katıl: Okey, Son Kart, Bluff, Çiz & Tahmin Et ve Quiz Arena.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: AppTheme.info,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
