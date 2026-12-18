import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';

/// Tek telefon modunda hızlı oyuncu ekleme ve Kayıtlı Gruplar yönetimi.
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

  void _addPlayer() {
    final name = _playerNameController.text.trim();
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
      _playerNameController.clear();
    });
  }

  Future<void> _save() async {
    if (_players.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az 2 oyuncu eklemelisiniz.')),
      );
      return;
    }
    final groupName = _groupNameController.text.trim().isEmpty
        ? 'Masamız (${_players.length} kişi)'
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
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderDark,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.initialGroup == null ? 'Yeni Grup Oluştur' : 'Grubu Düzenle',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _groupNameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Grup Adı (isteğe bağlı)',
              hintText: 'Örn: Kamp Tayfası, Kafe Ekibi',
              prefixIcon: Icon(Icons.groups_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _playerNameController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addPlayer(),
                  decoration: const InputDecoration(
                    labelText: 'Oyuncu İsmi',
                    hintText: 'İsim yazıp + tuşuna bas',
                    prefixIcon: Icon(Icons.person_add_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _addPlayer,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.all(15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_players.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderDark),
              ),
              child: const Text(
                'Henüz oyuncu eklenmedi. En az 2 kişi ekleyin.',
                style: TextStyle(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 190),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _players.map((p) {
                    return Chip(
                      label: Text(p.name),
                      deleteIcon: const Icon(Icons.close_rounded, size: 18),
                      onDeleted: () {
                        setState(() => _players.remove(p));
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _save,
            child: Text('Kaydet (${_players.length} Oyuncu)'),
          ),
        ],
      ),
    );
  }
}
