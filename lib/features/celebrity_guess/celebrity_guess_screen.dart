import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/services/celebrity_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

/// Ünlü Kim? - İnternetten gerçek ünlü fotoğrafları ve Wikipedia özetiyle tahmin oyunu.
class CelebrityGuessScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const CelebrityGuessScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<CelebrityGuessScreen> createState() => _CelebrityGuessScreenState();
}

class _CelebrityGuessScreenState extends State<CelebrityGuessScreen> {
  late List<CelebrityEntry> _deck;
  int _index = 0;
  bool _revealed = false;
  bool _showHint = false;
  bool _finished = false;
  final Map<String, int> _scores = {};
  final Random _rng = Random();

  String? _loadedImageUrl;
  String? _loadedSummary;

  @override
  void initState() {
    super.initState();
    _initRound();
  }

  void _initRound() {
    _deck = List<CelebrityEntry>.from(defaultCelebrities)..shuffle(_rng);
    _index = 0;
    _revealed = false;
    _showHint = false;
    _finished = false;
    for (final p in widget.group.players) {
      _scores[p.id] = 0;
    }
    _loadCurrentDetails();
  }

  Future<void> _loadCurrentDetails() async {
    final entry = _deck[_index];
    setState(() {
      _loadedImageUrl = entry.fallbackImageUrl;
      _loadedSummary = entry.hint;
    });
    final details = await CelebrityService.fetchDetails(entry);
    if (mounted && _deck[_index].name == entry.name) {
      setState(() {
        _loadedImageUrl = details.imageUrl;
        _loadedSummary = details.summary;
      });
    }
  }

  void _awardAndNext(Player? winner) {
    if (winner != null) {
      _scores[winner.id] = (_scores[winner.id] ?? 0) + 1;
    }
    if (_index + 1 >= _deck.length) {
      setState(() => _finished = true);
    } else {
      setState(() {
        _index++;
        _revealed = false;
        _showHint = false;
      });
      _loadCurrentDetails();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      final sorted = List<Player>.from(widget.group.players)
        ..sort((a, b) => (_scores[b.id] ?? 0).compareTo(_scores[a.id] ?? 0));
      return Scaffold(
        appBar: AppBar(title: const Text('Ünlü Kim? · Sonuç')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.emoji_events_rounded, size: 52, color: AppTheme.secondary),
                      const SizedBox(height: 8),
                      const Text(
                        'Ünlü Tahmin Sıralaması',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      ...sorted.map((p) => ListTile(
                            dense: true,
                            title: Text(p.name),
                            trailing: Chip(label: Text('${_scores[p.id] ?? 0} puan')),
                          )),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              GameEndActions(
                onPlayAgain: () => setState(_initRound),
                onSwitchGame: widget.onSwitchGame,
              ),
            ],
          ),
        ),
      );
    }

    final entry = _deck[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Ünlü Kim? (${_index + 1}/${_deck.length})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _finished = true),
            child: const Text('Bitir'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Chip(label: Text(entry.category))),
            const SizedBox(height: 10),
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppTheme.borderDark),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      _loadedImageUrl ?? entry.fallbackImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.person_rounded, size: 80, color: AppTheme.textSecondary),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.9),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_revealed)
                              Text(
                                entry.name,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.primary,
                                ),
                              ),
                            if (_showHint || _revealed)
                              Text(
                                _loadedSummary ?? entry.hint,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, color: Colors.white70),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (!_revealed)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _showHint = true),
                      icon: const Icon(Icons.lightbulb_outline_rounded),
                      label: const Text('İpucu Göster'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => setState(() => _revealed = true),
                      icon: const Icon(Icons.visibility_rounded),
                      label: const Text('Kim Olduğunu Aç'),
                    ),
                  ),
                ],
              )
            else ...[
              const Text(
                'İlk kim bildi? (Puan ver):',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...widget.group.players.map((p) => ActionChip(
                        label: Text(p.name),
                        onPressed: () => _awardAndNext(p),
                      )),
                  ActionChip(
                    label: const Text('Kimse Bilemedi'),
                    onPressed: () => _awardAndNext(null),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
