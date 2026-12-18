import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';

class _CharadeItem {
  final String title;
  final String category;
  const _CharadeItem(this.title, this.category);
}

const List<_CharadeItem> _charadeItems = [
  _CharadeItem('Hababam Sınıfı', 'Film'),
  _CharadeItem('Yüzüklerin Efendisi', 'Film'),
  _CharadeItem('G.O.R.A.', 'Film'),
  _CharadeItem('Matrix', 'Film'),
  _CharadeItem('Titanik', 'Film'),
  _CharadeItem('Başlangıç (Inception)', 'Film'),
  _CharadeItem('Ezel', 'Dizi'),
  _CharadeItem('Avrupa Yakası', 'Dizi'),
  _CharadeItem('Leyla ile Mecnun', 'Dizi'),
  _CharadeItem('Breaking Bad', 'Dizi'),
  _CharadeItem('Damlaya damlaya göl olur', 'Atasözü'),
  _CharadeItem('Sakla samanı gelir zamanı', 'Atasözü'),
  _CharadeItem('Ayağını yorganına göre uzat', 'Atasözü'),
  _CharadeItem('Balık tutmak', 'Eylem'),
  _CharadeItem('Paraşütle atlamak', 'Eylem'),
  _CharadeItem('Diş fırçalamak', 'Eylem'),
];

enum _CharadesPhase { ready, playing, roundEnd, finished }

/// Sessiz Sinema (Mimikle Anlat) - Takımlı Tek Telefon Oyunu.
class CharadesScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const CharadesScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<CharadesScreen> createState() => _CharadesScreenState();
}

class _CharadesScreenState extends State<CharadesScreen> {
  _CharadesPhase _phase = _CharadesPhase.ready;
  int _scoreA = 0;
  int _scoreB = 0;
  final int _targetScore = 10;
  bool _isTeamATurn = true;

  late List<_CharadeItem> _deck;
  int _index = 0;
  Timer? _timer;
  int _secondsLeft = 60;
  int _roundPoints = 0;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _deck = List<_CharadeItem>.from(_charadeItems)..shuffle(_rng);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRound() {
    _timer?.cancel();
    setState(() {
      _secondsLeft = 60;
      _roundPoints = 0;
      _phase = _CharadesPhase.playing;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        _endRound();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _nextItem() {
    _index++;
    if (_index >= _deck.length) {
      _deck.shuffle(_rng);
      _index = 0;
    }
  }

  void _onCorrect() {
    HapticFeedback.lightImpact();
    setState(() {
      _roundPoints++;
      if (_isTeamATurn) {
        _scoreA++;
      } else {
        _scoreB++;
      }
      _nextItem();
    });
    if (_scoreA >= _targetScore || _scoreB >= _targetScore) {
      _timer?.cancel();
      setState(() => _phase = _CharadesPhase.finished);
    }
  }

  void _onPass() {
    HapticFeedback.selectionClick();
    setState(_nextItem);
  }

  void _endRound() {
    _timer?.cancel();
    setState(() => _phase = _CharadesPhase.roundEnd);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sessiz Sinema',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: switch (_phase) {
        _CharadesPhase.ready => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Chip(label: Text('A Takımı: $_scoreA / $_targetScore')),
                    Chip(label: Text('B Takımı: $_scoreB / $_targetScore')),
                  ],
                ),
                const Spacer(),
                Text(
                  _isTeamATurn ? 'Sıra: A Takımı' : 'Sıra: B Takımı',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: _isTeamATurn ? AppTheme.primary : AppTheme.info,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Konuşmak yok! Sadece vücut dili ve mimiklerle takımına anlat.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _startRound,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('60 Saniyeyi Başlat'),
                ),
              ],
            ),
          ),
        _CharadesPhase.playing => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Chip(label: Text(_deck[_index].category)),
                    Text(
                      '$_secondsLeft sn',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: _secondsLeft <= 10
                            ? AppTheme.danger
                            : AppTheme.primary,
                      ),
                    ),
                    Chip(label: Text('Tur: +$_roundPoints')),
                  ],
                ),
                const Spacer(),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: AppTheme.secondary, width: 2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      _deck[_index].title,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _onPass,
                        child: const Text('Pas Geç'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _onCorrect,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Bildik!'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        _CharadesPhase.roundEnd => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Text(
                  'Süre Doldu!',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Bu tur +$_roundPoints puan kazandınız.',
                  style: const TextStyle(color: AppTheme.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isTeamATurn = !_isTeamATurn;
                      _phase = _CharadesPhase.ready;
                    });
                  },
                  child: Text(
                    'Sıra ${_isTeamATurn ? 'B Takımına' : 'A Takımına'} Geçsin',
                  ),
                ),
              ],
            ),
          ),
        _CharadesPhase.finished => Padding(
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
                          _scoreA >= _scoreB
                              ? 'A Takımı Kazandı!'
                              : 'B Takımı Kazandı!',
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
                    _scoreA = 0;
                    _scoreB = 0;
                    _isTeamATurn = true;
                    _deck.shuffle(_rng);
                    _index = 0;
                    _phase = _CharadesPhase.ready;
                  }),
                  onSwitchGame: widget.onSwitchGame,
                ),
              ],
            ),
          ),
      },
    );
  }
}
