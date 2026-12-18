import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';

enum AvalonRole {
  merlin('Merlin (İyi)', 'Kötülerin kim olduğunu biliyorsun. Ama Suikastçı seni bulursa kaybedersiniz!', AppTheme.info),
  loyal('Sadık Şövalye (İyi)', 'Görevleri başarıyla tamamla, hainleri tahmin et.', AppTheme.primary),
  assassin('Suikastçı (Kötü)', 'Görevleri sabote et. İyiler kazansa bile Merlin’i bulursan oyunu alırsın!', AppTheme.danger),
  minion('Mordred’in Haini (Kötü)', 'Diğer kötüleri tanıyorsun. Görevleri başarısız yap!', AppTheme.purple);

  final String title;
  final String desc;
  final Color color;
  const AvalonRole(this.title, this.desc, this.color);

  bool get isEvil => this == assassin || this == minion;
}

enum _AvalonPhase { reveal, selectTeam, missionVote, assassinShot, finished }

/// Avalon: Şövalyeler & Hainler - Elenmesiz Görev Tabanlı Sosyal Çıkarım.
class AvalonScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const AvalonScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<AvalonScreen> createState() => _AvalonScreenState();
}

class _AvalonScreenState extends State<AvalonScreen> {
  _AvalonPhase _phase = _AvalonPhase.reveal;
  late List<AvalonRole> _roles;
  int _revealIdx = 0;
  bool _revealed = false;

  int _leaderIdx = 0;
  final List<bool?> _questResults = [null, null, null, null, null];
  int _questIdx = 0;
  final Set<int> _selectedTeam = {};
  int _missionVoterCursor = 0;
  int _failVotes = 0;
  bool _goodWon = false;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _setup();
  }

  void _setup() {
    final n = widget.group.players.length;
    final evilCount = n <= 6 ? 2 : 3;
    _roles = [
      AvalonRole.merlin,
      AvalonRole.assassin,
      for (var i = 1; i < evilCount; i++) AvalonRole.minion,
      for (var i = evilCount + 1; i < n; i++) AvalonRole.loyal,
    ]..shuffle(_rng);
    _revealIdx = 0;
    _revealed = false;
    _leaderIdx = 0;
    for (var i = 0; i < 5; i++) {
      _questResults[i] = null;
    }
    _questIdx = 0;
    _selectedTeam.clear();
    _phase = _AvalonPhase.reveal;
  }

  int get _teamSize {
    final n = widget.group.players.length;
    if (n <= 5) return [2, 3, 2, 3, 3][_questIdx];
    return [2, 3, 4, 3, 4][_questIdx];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Avalon · Şövalyeler & Hainler',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: switch (_phase) {
        _AvalonPhase.reveal => _buildReveal(),
        _AvalonPhase.selectTeam => _buildSelectTeam(),
        _AvalonPhase.missionVote => _buildMissionVote(),
        _AvalonPhase.assassinShot => _buildAssassinShot(),
        _AvalonPhase.finished => _buildFinished(),
      },
    );
  }

  Widget _buildReveal() {
    final player = widget.group.players[_revealIdx];
    final role = _roles[_revealIdx];
    final evils = [
      for (var i = 0; i < _roles.length; i++)
        if (_roles[i].isEvil && i != _revealIdx) widget.group.players[i].name,
    ];
    final merlinSees = [
      for (var i = 0; i < _roles.length; i++)
        if (_roles[i].isEvil) widget.group.players[i].name,
    ];

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Oyuncu ${_revealIdx + 1}/${widget.group.players.length}',
            style: const TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          HoldToReveal(
            key: ValueKey(player.id),
            playerName: player.name,
            accentColor: role.color,
            onRevealedOnce: () => setState(() => _revealed = true),
            revealedContent: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  role.title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: role.color,
                  ),
                ),
                const SizedBox(height: 8),
                Text(role.desc, textAlign: TextAlign.center),
                if (role == AvalonRole.merlin) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Kötüler: ${merlinSees.join(', ')}',
                    style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700),
                  ),
                ] else if (role.isEvil) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Diğer Kötüler: ${evils.join(', ')}',
                    style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _revealed
                ? () {
                    if (_revealIdx + 1 < widget.group.players.length) {
                      setState(() {
                        _revealIdx++;
                        _revealed = false;
                      });
                    } else {
                      setState(() => _phase = _AvalonPhase.selectTeam);
                    }
                  }
                : null,
            child: Text(
              _revealIdx + 1 < widget.group.players.length
                  ? 'Sıradaki Oyuncu'
                  : '1. Göreve Başla',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectTeam() {
    final leader = widget.group.players[_leaderIdx];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final res = _questResults[i];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: res == null
                      ? (i == _questIdx ? AppTheme.secondary.withValues(alpha: 0.3) : AppTheme.cardDark)
                      : (res ? AppTheme.primary : AppTheme.danger),
                  border: Border.all(color: AppTheme.borderDark),
                ),
                alignment: Alignment.center,
                child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
              );
            }),
          ),
          const SizedBox(height: 14),
          Text(
            'Lider: ${leader.name}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.secondary),
            textAlign: TextAlign.center,
          ),
          Text(
            'Görev ${_questIdx + 1} için $_teamSize kişi seçin:',
            style: const TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: widget.group.players.length,
              itemBuilder: (_, i) {
                final picked = _selectedTeam.contains(i);
                return Card(
                  child: ListTile(
                    title: Text(widget.group.players[i].name),
                    trailing: Icon(
                      picked ? Icons.check_circle_rounded : Icons.circle_outlined,
                      color: picked ? AppTheme.primary : AppTheme.textSecondary,
                    ),
                    onTap: () => setState(() {
                      if (picked) {
                        _selectedTeam.remove(i);
                      } else if (_selectedTeam.length < _teamSize) {
                        _selectedTeam.add(i);
                      }
                    }),
                  ),
                );
              },
            ),
          ),
          ElevatedButton(
            onPressed: _selectedTeam.length == _teamSize
                ? () {
                    setState(() {
                      _missionVoterCursor = 0;
                      _failVotes = 0;
                      _phase = _AvalonPhase.missionVote;
                    });
                  }
                : null,
            child: const Text('Takımı Göreve Gönder'),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionVote() {
    final teamIndices = _selectedTeam.toList();
    final voterIdx = teamIndices[_missionVoterCursor];
    final voter = widget.group.players[voterIdx];
    final isEvil = _roles[voterIdx].isEvil;

    void submit(bool success) {
      if (!success) _failVotes++;
      if (_missionVoterCursor + 1 < teamIndices.length) {
        setState(() => _missionVoterCursor++);
      } else {
        final questSuccess = _failVotes == 0;
        _questResults[_questIdx] = questSuccess;
        final wins = _questResults.where((r) => r == true).length;
        final fails = _questResults.where((r) => r == false).length;

        if (wins >= 3) {
          setState(() => _phase = _AvalonPhase.assassinShot);
        } else if (fails >= 3) {
          setState(() {
            _goodWon = false;
            _phase = _AvalonPhase.finished;
          });
        } else {
          setState(() {
            _questIdx++;
            _leaderIdx = (_leaderIdx + 1) % widget.group.players.length;
            _selectedTeam.clear();
            _phase = _AvalonPhase.selectTeam;
          });
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Text(
            'Gizli Görev Oyu: ${voter.name}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Diğerleri ekrana bakmasın!',
            style: TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => submit(true),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Görevi BAŞARILI Yap'),
          ),
          const SizedBox(height: 12),
          if (isEvil)
            ElevatedButton.icon(
              onPressed: () => submit(false),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.danger,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded),
              label: const Text('Görevi SABOTE Et (Başarısız)'),
            ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildAssassinShot() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'İyiler 3 Görevi Kazandı! Ama...',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.danger),
          ),
          const SizedBox(height: 6),
          const Text(
            'Suikastçı şimdi Merlin’i tahmin etsin. Doğru bilirse Kötüler kazanır!',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: widget.group.players.length,
              itemBuilder: (_, i) {
                return Card(
                  child: ListTile(
                    title: Text(widget.group.players[i].name),
                    trailing: const Icon(Icons.gps_fixed_rounded, color: AppTheme.danger),
                    onTap: () => setState(() {
                      _goodWon = _roles[i] != AvalonRole.merlin;
                      _phase = _AvalonPhase.finished;
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    size: 48,
                    color: _goodWon ? AppTheme.primary : AppTheme.danger,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _goodWon ? 'İyiler Kazandı!' : 'Kötüler Kazandı!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: _goodWon ? AppTheme.primary : AppTheme.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: widget.group.players.length,
              itemBuilder: (_, i) => ListTile(
                dense: true,
                title: Text(widget.group.players[i].name),
                trailing: Text(
                  _roles[i].title,
                  style: TextStyle(
                    color: _roles[i].color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          GameEndActions(
            onPlayAgain: () => setState(_setup),
            onSwitchGame: widget.onSwitchGame,
          ),
        ],
      ),
    );
  }
}
