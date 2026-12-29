import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/network_visuals.dart';

/// Tek başına (1 kişi) veya arkadaş grubu (2+ kişi) için modern oyuncu ekleme ekranı.
class GroupEditorSheet extends StatefulWidget {
  final StorageService storage;
  final PlayerGroup? initialGroup;

  const GroupEditorSheet({
    super.key,
    required this.storage,
    this.initialGroup,
  });

  @override
  State<GroupEditorSheet> createState() => _GroupEditorSheetState();
}

class _GroupEditorSheetState extends State<GroupEditorSheet> {
  late final TextEditingController _groupNameController;
  final TextEditingController _playerNameController = TextEditingController();
  late List<Player> _players;

  static const _quickNames = ['Ben', 'Ali', 'Ayşe', 'Can', 'Ece', 'Mert', 'Zeynep'];

  @override
  void initState() {
    super.initState();
    _groupNameController = TextEditingController(
      text: widget.initialGroup?.name ?? '',
    );
    _players = List<Player>.from(widget.initialGroup?.players ?? []);
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _playerNameController.dispose();
    super.dispose();
  }

  void _addPlayer([String? presetName]) {
    final name = (presetName ?? _playerNameController.text).trim();
    if (name.isEmpty) return;
    if (_players.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu isim zaten listede var.')),
      );
      return;
    }
    setState(() {
      _players.add(
        Player(
          id: 'p_${DateTime.now().microsecondsSinceEpoch}_${_players.length}',
          name: name,
        ),
      );
      if (presetName == null) _playerNameController.clear();
    });
  }

  Future<void> _save() async {
    if (_players.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az 1 oyuncu eklemelisiniz.')),
      );
      return;
    }
    final defaultName = _players.length == 1
        ? '${_players.first.name} (Solo)'
        : 'Masamız (${_players.length} kişi)';
    final groupName = _groupNameController.text.trim().isEmpty
        ? defaultName
        : _groupNameController.text.trim();

    final group = PlayerGroup(
      id: widget.initialGroup?.id ??
          'grp_${DateTime.now().microsecondsSinceEpoch}',
      name: groupName,
      players: _players,
      updatedAt: DateTime.now(),
    );

    await widget.storage.upsertGroup(group);
    await widget.storage.setActiveGroupId(group.id);
    if (mounted) Navigator.of(context).pop(group);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final availablePresets = _quickNames
        .where((n) => !_players.any((p) => p.name.toLowerCase() == n.toLowerCase()))
        .toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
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
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.primary),
              const SizedBox(width: 10),
              Text(
                widget.initialGroup == null
                    ? 'Oyuncu / Grup Oluştur'
                    : 'Grubu Düzenle',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _players.length == 1
                ? '1 kişi: Tek Başına (Solo & Bot) oyunlar hazır!'
                : 'Tek başına (1 kişi) veya arkadaşlarınla (2+ kişi) ekle.',
            style: TextStyle(
              fontSize: 12.5,
              color: _players.length == 1
                  ? AppTheme.primary
                  : AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _groupNameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Grup / Profil Adı (isteğe bağlı)',
              hintText: 'Örn: Kamp Tayfası, Solo Profilim',
              prefixIcon: Icon(Icons.groups_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _playerNameController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addPlayer(),
                  decoration: const InputDecoration(
                    labelText: 'Oyuncu İsmi',
                    hintText: 'İsim yaz ve + tuşuna bas',
                    prefixIcon: Icon(Icons.badge_rounded),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _addPlayer,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.all(14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (availablePresets.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: availablePresets.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final name = availablePresets[i];
                  return ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 15),
                    label: Text(name, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _addPlayer(name),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (_players.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderDark),
              ),
              child: const Text(
                'Henüz oyuncu eklenmedi. En az 1 kişi ekleyin.',
                style: TextStyle(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 170),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _players.map((p) {
                    return Container(
                      padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PlayerAvatar(name: p.name, size: 28),
                          const SizedBox(width: 8),
                          Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => setState(() => _players.remove(p)),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              _players.length == 1
                  ? 'Solo Profili Kaydet'
                  : 'Grubu Kaydet (${_players.length} Oyuncu)',
            ),
          ),
        ],
      ),
    );
  }
}
