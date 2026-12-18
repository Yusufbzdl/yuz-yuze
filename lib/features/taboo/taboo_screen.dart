import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

class TabooCard {
  final String word;
  final List<String> forbidden;
  const TabooCard({required this.word, required this.forbidden});
}

const List<TabooCard> defaultTabooCards = [
  TabooCard(word: 'Kahve', forbidden: ['Kafein', 'Fincan', 'Sabah', 'Türk', 'İçmek']),
  TabooCard(word: 'Kamplamak', forbidden: ['Çadır', 'Orman', 'Ateş', 'Doğa', 'Uyku Tulumu']),
  TabooCard(word: 'Havalimanı', forbidden: ['Uçak', 'Bilet', 'Valiz', 'Pilot', 'Yolcu']),
  TabooCard(word: 'Düğün', forbidden: ['Gelin', 'Damat', 'Halay', 'Takı', 'Nikah']),
  TabooCard(word: 'Telefon', forbidden: ['Aramak', 'Ekran', 'Şarj', 'Mesaj', 'Uygulama']),
  TabooCard(word: 'Okey', forbidden: ['Taş', 'Istaka', 'Dört', 'Gösterge', 'Kahvehane']),
  TabooCard(word: 'Sinema', forbidden: ['Film', 'Mısır', 'Bilet', 'Perde', 'Koltuk']),
  TabooCard(word: 'Deniz', forbidden: ['Su', 'Tuzlu', 'Yüzmek', 'Dalga', 'Plaj']),
  TabooCard(word: 'Futbol', forbidden: ['Top', 'Gol', 'Kaleci', 'Hakem', 'Saha']),
  TabooCard(word: 'Kış', forbidden: ['Kar', 'Soğuk', 'Mont', 'Üşümek', 'Kayak']),
  TabooCard(word: 'Kütüphane', forbidden: ['Kitap', 'Sessiz', 'Okumak', 'Raf', 'Ders']),
  TabooCard(word: 'Pizza', forbidden: ['Hamur', 'Peynir', 'İtalyan', 'Dilim', 'Fırın']),
  TabooCard(word: 'Güneş', forbidden: ['Sıcak', 'Yaz', 'Sarı', 'Gökyüzü', 'Işık']),
  TabooCard(word: 'Bisiklet', forbidden: ['Tekerlek', 'Pedal', 'Sürmek', 'Kask', 'Zincir']),
  TabooCard(word: 'Doğum Günü', forbidden: ['Pasta', 'Mum', 'Hediye', 'Kutlama', 'Yaş']),
];

enum _TabooPhase { setup, ready, playing, roundEnd, finished }

/// Yasaklı Kelime (Tabu Tarzı) - Takımlı Tek Telefon Oyunu.
class TabooScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const TabooScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<TabooScreen> createState() => _TabooScreenState();
}

class _TabooScreenState extends State<TabooScreen> {
  _TabooPhase _phase = _TabooPhase.setup;
  int _roundSeconds = 60;
  int _targetScore = 15;
  final int _passLimit = 3;

  late List<Player> _teamA;
  late List<Player> _teamB;
  int _scoreA = 0;
  int _scoreB = 0;
  bool _isTeamATurn = true;

  late List<TabooCard> _deck;
  int _cardIndex = 0;
  int _passesUsed = 0;
  int _roundDelta = 0;

  Timer? _timer;
  int _secondsLeft = 60;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _splitTeams();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _splitTeams() {
    final shuffled = List<Player>.from(widget.group.players)..shuffle(_rng);
    _teamA = [];
    _teamB = [];
    for (var i = 0; i < shuffled.length; i++) {
      if (i.isEven) {
        _teamA.add(shuffled[i]);
      } else {
        _teamB.add(shuffled[i]);
      }
    }
    _deck = List<TabooCard>.from(defaultTabooCards)..shuffle(_rng);
    _cardIndex = 0;
    _scoreA = 0;
    _scoreB = 0;
    _isTeamATurn = true;
  }

  void _startRound() {
    _timer?.cancel();
    setState(() {
      _secondsLeft = _roundSeconds;
      _passesUsed = 0;
      _roundDelta = 0;
      _phase = _TabooPhase.playing;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        _finishRound();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _nextCard() {
    _cardIndex++;
    if (_cardIndex >= _deck.length) {
      _deck.shuffle(_rng);
      _cardIndex = 0;
    }
  }

  void _onCorrect() {
    HapticFeedback.lightImpact();
    setState(() {
      _roundDelta++;
      if (_isTeamATurn) {
        _scoreA++;
      } else {
        _scoreB++;
      }
      _nextCard();
    });
  }

  void _onTaboo() {
    HapticFeedback.heavyImpact();
    setState(() {
      _roundDelta--;
      if (_isTeamATurn) {
        _scoreA = max(0, _scoreA - 1);
      } else {
        _scoreB = max(0, _scoreB - 1);
      }
      _nextCard();
    });
  }

  void _onPass() {
    if (_passesUsed >= _passLimit) return;
    HapticFeedback.selectionClick();
    setState(() {
      _passesUsed++;
      _nextCard();
    });
  }

  void _finishRound() {
    _timer?.cancel();
    if (_scoreA >= _targetScore || _scoreB >= _targetScore) {
      setState(() => _phase = _TabooPhase.finished);
    } else {
      setState(() => _phase = _TabooPhase.roundEnd);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Yasaklı Kelime (Tabu)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: switch (_phase) {
        _TabooPhase.setup => _buildSetup(),
        _TabooPhase.ready => _buildReady(),
        _TabooPhase.playing => _buildPlaying(),
        _TabooPhase.roundEnd => _buildRoundEnd(),
        _TabooPhase.finished => _buildFinished(),
      },
    );
  }

  Widget _buildSetup() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Takımlar',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text('A Takımı: ${_teamA.map((p) => p.name).join(', ')}'),
                const SizedBox(height: 4),
                Text('B Takımı: ${_teamB.map((p) => p.name).join(', ')}'),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(_splitTeams),
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: const Text('Takımları Karıştır'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Tur Süresi', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 45, label: Text('45 sn')),
            ButtonSegment(value: 60, label: Text('60 sn')),
            ButtonSegment(value: 90, label: Text('90 sn')),
          ],
          selected: {_roundSeconds},
          onSelectionChanged: (s) => setState(() => _roundSeconds = s.first),
        ),
        const SizedBox(height: 16),
        const Text('Hedef Skor', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 10, label: Text('10')),
            ButtonSegment(value: 15, label: Text('15')),
            ButtonSegment(value: 25, label: Text('25')),
          ],
          selected: {_targetScore},
          onSelectionChanged: (s) => setState(() => _targetScore = s.first),
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: () => setState(() => _phase = _TabooPhase.ready),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Oyunu Başlat'),
        ),
      ],
    );
  }

  Widget _buildReady() {
    final teamName = _isTeamATurn ? 'A Takımı' : 'B Takımı';
    final color = _isTeamATurn ? AppTheme.primary : AppTheme.info;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ScoreBar(scoreA: _scoreA, scoreB: _scoreB, target: _targetScore),
          const Spacer(),
          Text(
            'Sıra: $teamName',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Anlatıcı telefonu alsın, rakip takımdan biri yasaklı kelimeleri kontrol etsin!',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _startRound,
            style: ElevatedButton.styleFrom(backgroundColor: color),
            icon: const Icon(Icons.timer_rounded),
            label: Text('Süreyi Başlat ($_roundSeconds sn)'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaying() {
    final card = _deck[_cardIndex];
    final passesLeft = _passLimit - _passesUsed;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Chip(label: Text(_isTeamATurn ? 'A Takımı' : 'B Takımı')),
              Text(
                '$_secondsLeft sn',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color:
                      _secondsLeft <= 10 ? AppTheme.danger : AppTheme.primary,
                ),
              ),
              Chip(label: Text('Tur: ${_roundDelta >= 0 ? '+$_roundDelta' : _roundDelta}')),
            ],
          ),
          const Spacer(),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: AppTheme.primary, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    card.word.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Divider(height: 28),
                  ...card.forbidden.map(
                    (f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        f,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.danger,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _onTaboo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.danger,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Tabu (-1)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: passesLeft > 0 ? _onPass : null,
                  child: Text('Pas ($passesLeft)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _onCorrect,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Doğru'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundEnd() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ScoreBar(scoreA: _scoreA, scoreB: _scoreB, target: _targetScore),
          const Spacer(),
          const Icon(Icons.alarm_on_rounded, size: 64, color: AppTheme.secondary),
          const SizedBox(height: 12),
          const Text(
            'Süre Doldu!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Bu turda ${_roundDelta >= 0 ? '+$_roundDelta' : _roundDelta} puan.',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isTeamATurn = !_isTeamATurn;
                _phase = _TabooPhase.ready;
              });
            },
            child: Text(
              'Sıra ${_isTeamATurn ? 'B Takımına' : 'A Takımına'} Geçsin',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished() {
    final winner = _scoreA >= _scoreB ? 'A Takımı Kazandı!' : 'B Takımı Kazandı!';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 52,
                    color: AppTheme.secondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    winner,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('A: $_scoreA  ·  B: $_scoreB'),
                ],
              ),
            ),
          ),
          const Spacer(),
          GameEndActions(
            onPlayAgain: () => setState(() {
              _splitTeams();
              _phase = _TabooPhase.setup;
            }),
            onSwitchGame: widget.onSwitchGame,
          ),
        ],
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  final int scoreA;
  final int scoreB;
  final int target;
  const _ScoreBar({
    required this.scoreA,
    required this.scoreB,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Chip(label: Text('A Takımı: $scoreA / $target')),
        Chip(label: Text('B Takımı: $scoreB / $target')),
      ],
    );
  }
}
