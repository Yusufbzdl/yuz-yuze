import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';
import 'spy_models.dart';

enum _SpyPhase { setup, reveal, discussion, vote, finished }

class SpyWhoScreen extends StatefulWidget {
  final StorageService storage;
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const SpyWhoScreen({
    super.key,
    required this.storage,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<SpyWhoScreen> createState() => _SpyWhoScreenState();
}

class _SpyWhoScreenState extends State<SpyWhoScreen> {
  _SpyPhase _phase = _SpyPhase.setup;
  int _spyCount = 1;
  int _durationSeconds = 300;

  late List<SpyAssignment> _assignments;
  late SpyLocation _currentLocation;
  int _revealIndex = 0;
  bool _revealedCurrent = false;

  Timer? _timer;
  int _secondsLeft = 300;
  bool _timerRunning = false;
  Player? _votedPlayer;
  String? _spyGuessedLocation;

  final Random _rng = Random();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _startRound() async {
    final seen = widget.storage.getSeenPromptIds();
    var unseen =
        defaultSpyLocations.where((l) => !seen.contains(l.id)).toList();

    if (unseen.isEmpty) {
      await widget.storage.clearSeenPromptsByPrefix('spy_loc_');
      unseen = List<SpyLocation>.from(defaultSpyLocations);
    }

    final location = unseen[_rng.nextInt(unseen.length)];
    await widget.storage.markPromptSeen(location.id);

    setState(() {
      _currentLocation = location;
      _assignments = assignSpyRound(
        players: widget.group.players,
        location: location,
        spyCount: _spyCount,
        rng: _rng,
      );
      _revealIndex = 0;
      _revealedCurrent = false;
      _votedPlayer = null;
      _spyGuessedLocation = null;
      _phase = _SpyPhase.reveal;
    });
  }

  void _nextOrStartDiscussion() {
    if (_revealIndex + 1 < _assignments.length) {
      setState(() {
        _revealIndex++;
        _revealedCurrent = false;
      });
    } else {
      _startDiscussionTimer();
    }
  }

  void _startDiscussionTimer() {
    _timer?.cancel();
    setState(() {
      _secondsLeft = _durationSeconds;
      _timerRunning = true;
      _phase = _SpyPhase.discussion;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _secondsLeft = 0;
          _timerRunning = false;
        });
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _toggleTimer() {
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
    } else {
      setState(() => _timerRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (_secondsLeft <= 1) {
          t.cancel();
          HapticFeedback.heavyImpact();
          setState(() {
            _secondsLeft = 0;
            _timerRunning = false;
          });
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  Future<void> _showLocationsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Olası Mekanlar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: defaultSpyLocations
                  .map((l) => Chip(label: Text(l.name)))
                  .toList(),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Casus Kim?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (_phase == _SpyPhase.discussion)
            IconButton(
              tooltip: 'Mekan Listesi',
              onPressed: _showLocationsSheet,
              icon: const Icon(Icons.map_outlined),
            ),
        ],
      ),
      body: switch (_phase) {
        _SpyPhase.setup => _buildSetup(),
        _SpyPhase.reveal => _buildReveal(),
        _SpyPhase.discussion => _buildDiscussion(),
        _SpyPhase.vote => _buildVote(),
        _SpyPhase.finished => _buildFinished(),
      },
    );
  }

  Widget _buildSetup() {
    final maxSpies = widget.group.players.length >= 7 ? 2 : 1;
    if (_spyCount > maxSpies) _spyCount = 1;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: const Text(
              'Herkese aynı gizli mekan ve bir rol verilir, yalnızca casusa verilmez. Sırayla birbirinize sorular sorarak casusu bulun!',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Casus Sayısı',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: [
            const ButtonSegment(value: 1, label: Text('1 Casus')),
            if (maxSpies >= 2)
              const ButtonSegment(value: 2, label: Text('2 Casus')),
          ],
          selected: {_spyCount},
          onSelectionChanged: (s) => setState(() => _spyCount = s.first),
        ),
        const SizedBox(height: 20),
        const Text(
          'Tartışma Süresi',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 180, label: Text('3 dk')),
            ButtonSegment(value: 300, label: Text('5 dk')),
            ButtonSegment(value: 420, label: Text('7 dk')),
          ],
          selected: {_durationSeconds},
          onSelectionChanged: (s) =>
              setState(() => _durationSeconds = s.first),
        ),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: _startRound,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Kartları Dağıt'),
        ),
      ],
    );
  }

  Widget _buildReveal() {
    final current = _assignments[_revealIndex];
    final accent = current.isSpy ? AppTheme.danger : AppTheme.info;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Oyuncu ${_revealIndex + 1} / ${_assignments.length}',
            style: const TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          HoldToReveal(
            key: ValueKey(current.player.id),
            playerName: current.player.name,
            promptText: 'Mekanını görmek için basılı tut',
            accentColor: accent,
            onRevealedOnce: () => setState(() => _revealedCurrent = true),
            revealedContent: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  current.isSpy
                      ? Icons.visibility_off_rounded
                      : Icons.location_on_rounded,
                  size: 52,
                  color: accent,
                ),
                const SizedBox(height: 12),
                Text(
                  current.isSpy ? 'SEN CASUSSUN!' : current.location.name,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  current.isSpy
                      ? 'Mekanı bilmiyorsun. Sorulara mantıklı cevap verip mekanı tahmin etmeye çalış!'
                      : 'Rolün: ${current.role}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
              ],
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _revealedCurrent ? _nextOrStartDiscussion : null,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              _revealIndex + 1 < _assignments.length
                  ? 'Telefonu Sonraki Oyuncuya Ver'
                  : 'Süreyi Başlat',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscussion() {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    final starter = _assignments.first.player.name;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'İlk soruyu $starter sorabilir',
            style: const TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          Text(
            '$mins:$secs',
            style: TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w900,
              color: _secondsLeft <= 20 ? AppTheme.danger : AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Sırayla birbirinize mekan hakkında sorular sorun.\nCasus mekanı tahmin ederse oyunu kazanır!',
            style: TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _toggleTimer,
                icon: Icon(
                  _timerRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(_timerRunning ? 'Duraklat' : 'Devam Et'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _showLocationsSheet,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Mekanlar'),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () {
              _timer?.cancel();
              setState(() => _phase = _SpyPhase.vote);
            },
            icon: const Icon(Icons.how_to_vote_rounded),
            label: const Text('Casusu Oyla / Sonucu Gör'),
          ),
        ],
      ),
    );
  }

  Widget _buildVote() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Grup Kimi Casus Seçti?',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Oylamada en çok şüphelenilen kişiyi seçin (veya doğrudan sonucu açın):',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _assignments.length,
              itemBuilder: (_, i) {
                final a = _assignments[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      a.player.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(Icons.person_search_rounded),
                    onTap: () {
                      setState(() {
                        _votedPlayer = a.player;
                        _phase = _SpyPhase.finished;
                      });
                    },
                  ),
                );
              },
            ),
          ),
          OutlinedButton(
            onPressed: () => setState(() {
              _votedPlayer = null;
              _phase = _SpyPhase.finished;
            }),
            child: const Text('Oylamadan Sonucu Göster'),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished() {
    final spies = _assignments.where((a) => a.isSpy).map((a) => a.player);
    final caughtSpy = _votedPlayer != null &&
        spies.any((s) => s.id == _votedPlayer!.id);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    caughtSpy
                        ? Icons.verified_rounded
                        : Icons.visibility_off_rounded,
                    size: 52,
                    color: caughtSpy ? AppTheme.primary : AppTheme.danger,
                  ),
                  const SizedBox(height: 10),
                  if (_votedPlayer != null) ...[
                    Text(
                      caughtSpy
                          ? 'Doğru Tahmin! Casus Yakalandı!'
                          : '${_votedPlayer!.name} Casus Değildi!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: caughtSpy ? AppTheme.primary : AppTheme.danger,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    'Casus: ${spies.map((s) => s.name).join(', ')}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gizli Mekan: ${_currentLocation.name}',
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.info,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_spyGuessedLocation != null) ...[
                    const SizedBox(height: 6),
                    Text('Casus Tahmini: $_spyGuessedLocation'),
                  ],
                ],
              ),
            ),
          ),
          const Spacer(),
          GameEndActions(
            onPlayAgain: _startRound,
            onSwitchGame: widget.onSwitchGame,
          ),
        ],
      ),
    );
  }
}
