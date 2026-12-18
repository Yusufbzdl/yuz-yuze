import 'package:flutter/material.dart';
import '../../core/models/game_info.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../lobby/group_editor_sheet.dart';

/// Filtrelenebilir Oyun Seçici (Hub) ekranı.
/// Oyuncu sayısı, Süre (5 dk / 15 dk / Uzun) ve Enerji (Sakin / Hareketli / Kaos)
/// filtreleriyle tek dokunuşla oyuna geçiş sağlar.
class GameHubScreen extends StatefulWidget {
  final StorageService storage;
  final PlayerGroup activeGroup;
  final ValueChanged<PlayerGroup> onGroupChanged;
  final void Function(GameInfo game, PlayerGroup group) onSelectGame;

  const GameHubScreen({
    super.key,
    required this.storage,
    required this.activeGroup,
    required this.onGroupChanged,
    required this.onSelectGame,
  });

  @override
  State<GameHubScreen> createState() => _GameHubScreenState();
}

class _GameHubScreenState extends State<GameHubScreen> {
  GameDuration? _durationFilter;
  GameEnergy? _energyFilter;
  bool _onlyCompatiblePlayers = true;
  String _searchQuery = '';

  List<GameInfo> get _filteredGames {
    final count = widget.activeGroup.players.length;
    final q = _searchQuery.trim().toLowerCase();
    return mvpGames.where((g) {
      if (_durationFilter != null && g.duration != _durationFilter) return false;
      if (_energyFilter != null && g.energy != _energyFilter) return false;
      if (_onlyCompatiblePlayers && !g.supportsPlayerCount(count)) {
        return false;
      }
      if (q.isNotEmpty &&
          !g.title.toLowerCase().contains(q) &&
          !g.subtitle.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _editCurrentGroup() async {
    final updated = await showModalBottomSheet<PlayerGroup>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GroupEditorSheet(
        storage: widget.storage,
        initialGroup: widget.activeGroup,
      ),
    );
    if (updated != null) {
      widget.onGroupChanged(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final games = _filteredGames;
    final playerCount = widget.activeGroup.players.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Oyun Seç',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: _editCurrentGroup,
            icon: const Icon(Icons.group_rounded, size: 18),
            label: Text('${widget.activeGroup.name} ($playerCount)'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: const InputDecoration(
              hintText: 'Oyun ara...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          // Filtreler
          const Text(
            'Süre',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Tümü'),
                  selected: _durationFilter == null,
                  onSelected: (_) => setState(() => _durationFilter = null),
                ),
                const SizedBox(width: 8),
                ...GameDuration.values.map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(d.label),
                      selected: _durationFilter == d,
                      onSelected: (_) => setState(
                        () => _durationFilter = _durationFilter == d ? null : d,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Enerji Seviyesi',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Tümü'),
                  selected: _energyFilter == null,
                  onSelected: (_) => setState(() => _energyFilter = null),
                ),
                const SizedBox(width: 8),
                ...GameEnergy.values.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(e.label),
                      selected: _energyFilter == e,
                      onSelected: (_) => setState(
                        () => _energyFilter = _energyFilter == e ? null : e,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text('$playerCount kişiye uygun'),
                  selected: _onlyCompatiblePlayers,
                  onSelected: (v) =>
                      setState(() => _onlyCompatiblePlayers = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (games.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.filter_alt_off_rounded,
                      size: 40,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Bu filtrelere uyan oyun bulunamadı.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Grup kişi sayınız ($playerCount) veya seçili filtreler nedeniyle gizlenen oyunlar olabilir.',
                      style: const TextStyle(color: AppTheme.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _durationFilter = null;
                          _energyFilter = null;
                          _onlyCompatiblePlayers = false;
                        });
                      },
                      child: const Text('Filtreleri Temizle'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...games.map((game) {
              final compatible = game.supportsPlayerCount(playerCount);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: compatible
                      ? () => widget.onSelectGame(game, widget.activeGroup)
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${game.title} için en az ${game.minPlayers}, en fazla ${game.maxPlayers} oyuncu gerekir (şu an $playerCount).',
                              ),
                            ),
                          );
                        },
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: game.accentColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  game.icon,
                                  color: game.accentColor,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      game.title,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      game.subtitle,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                compatible
                                    ? Icons.play_circle_fill_rounded
                                    : Icons.lock_outline_rounded,
                                color: compatible
                                    ? game.accentColor
                                    : AppTheme.textSecondary,
                                size: 32,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            game.description,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.textSecondary,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _TagChip(label: game.modeTag),
                              _TagChip(label: game.duration.label),
                              _TagChip(label: game.energy.label),
                            ],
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
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
      ),
    );
  }
}
