import 'package:flutter/material.dart';
import '../../core/models/game_info.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/network_visuals.dart';
import '../lobby/group_editor_sheet.dart';

/// Görsel kapaklı, kategorili ve filtrelenebilir Oyun Seçici (Hub) ekranı.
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
  GameCategory? _categoryFilter;
  GameDuration? _durationFilter;
  GameEnergy? _energyFilter;
  bool _onlyCompatiblePlayers = false;
  String _searchQuery = '';

  List<GameInfo> get _filteredGames {
    final count = widget.activeGroup.players.length;
    final q = _searchQuery.trim().toLowerCase();
    return mvpGames.where((g) {
      if (_categoryFilter != null && g.category != _categoryFilter) return false;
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
        title: Text(
          'Oyun Seç (${games.length})',
          style: const TextStyle(fontWeight: FontWeight.w900),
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
              hintText: 'Oyun ara (Vampir, Avalon, Ünlü, Tabu...)',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),

          // Kategoriler
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tümü'),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                ...GameCategory.values.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.label),
                      selected: _categoryFilter == c,
                      onSelected: (_) => setState(
                        () => _categoryFilter = _categoryFilter == c ? null : c,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Süre & Enerji & Oyuncu uyumu
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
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
                          _categoryFilter = null;
                          _durationFilter = null;
                          _energyFilter = null;
                          _onlyCompatiblePlayers = false;
                          _searchQuery = '';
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
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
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
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: compatible
                            ? game.accentColor.withValues(alpha: 0.45)
                            : AppTheme.borderDark,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          children: [
                            GameCoverImage(
                              imageUrl: game.coverImageUrl,
                              fallbackIcon: game.icon,
                              accentColor: game.accentColor,
                              height: 120,
                              borderRadius: BorderRadius.zero,
                            ),
                            Positioned(
                              top: 10,
                              left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  game.category.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: game.accentColor,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  compatible
                                      ? Icons.play_arrow_rounded
                                      : Icons.lock_outline_rounded,
                                  color: compatible
                                      ? game.accentColor
                                      : AppTheme.textSecondary,
                                  size: 22,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 14,
                              right: 14,
                              bottom: 10,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    game.title,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    game.subtitle,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                game.description,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppTheme.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 10),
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
                      ],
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
