import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';

enum OnwRole {
  werewolf('Kurt Adam', 'Gündüz yakalanmamaya çalış!', Icons.pets_rounded, AppTheme.danger),
  seer('Kâhin', 'Gece bir oyuncunun veya ortadaki 2 kartın rolüne bak.', Icons.visibility_rounded, AppTheme.purple),
  robber('Hırsız', 'Gece birinin kartını çalıp kendi kartınla değiştir.', Icons.swap_horiz_rounded, AppTheme.secondary),
  troublemaker('Baş Belası', 'Gece iki başka oyuncunun kartını gizlice yer değiştir.', Icons.shuffle_rounded, AppTheme.info),
  villager('Köylü', 'Özel gücün yok; gündüz tartışmada kurtları bul!', Icons.person_rounded, AppTheme.primary);

  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  const OnwRole(this.title, this.desc, this.icon, this.color);
}

enum _OnwPhase {
  revealInitial,
  nightWerewolf,
  nightSeer,
  nightRobber,
  nightTroublemaker,
  discussion,
  vote,
  finished,
}

/// Bir Gece Kurt Adam (One Night Ultimate Werewolf) - Elenmesiz Hızlı Türev.
class OneNightScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const OneNightScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<OneNightScreen> createState() => _OneNightScreenState();
}

class _OneNightScreenState extends State<OneNightScreen> {
  _OnwPhase _phase = _OnwPhase.revealInitial;
  late List<OnwRole> _initialRoles;
  late List<OnwRole> _currentRoles;
  late List<OnwRole> _centerCards;

  int _revealIdx = 0;
  bool _revealed = false;
  String? _nightInfo;
  final Set<int> _troublemakerPicks = {};

  Timer? _timer;
  int _secondsLeft = 180;
  int? _votedIndex;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _setupRound();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setupRound() {
    _timer?.cancel();
    final n = widget.group.players.length;
    final pool = <OnwRole>[
      OnwRole.werewolf,
      OnwRole.werewolf,
      OnwRole.seer,
      OnwRole.robber,
      OnwRole.troublemaker,
      for (var i = 5; i < n + 3; i++) OnwRole.villager,
    ]..shuffle(_rng);

    _initialRoles = pool.take(n).toList();
    _currentRoles = List<OnwRole>.from(_initialRoles);
    _centerCards = pool.skip(n).take(3).toList();
    _revealIdx = 0;
    _revealed = false;
    _nightInfo = null;
    _troublemakerPicks.clear();
    _votedIndex = null;
    _secondsLeft = 180;
    _phase = _OnwPhase.revealInitial;
  }

  void _startDiscussion() {
    _timer?.cancel();
    setState(() {
      _secondsLeft = 180;
      _phase = _OnwPhase.discussion;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bir Gece Kurt Adam',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: switch (_phase) {
        _OnwPhase.revealInitial => _buildRevealInitial(),
        _OnwPhase.nightWerewolf => _buildNightWerewolf(),
        _OnwPhase.nightSeer => _buildNightSeer(),
        _OnwPhase.nightRobber => _buildNightRobber(),
        _OnwPhase.nightTroublemaker => _buildNightTroublemaker(),
        _OnwPhase.discussion => _buildDiscussion(),
        _OnwPhase.vote => _buildVote(),
        _OnwPhase.finished => _buildFinished(),
      },
    );
  }

  Widget _buildRevealInitial() {
    final player = widget.group.players[_revealIdx];
    final role = _initialRoles[_revealIdx];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Başlangıç Kartı (${_revealIdx + 1}/${widget.group.players.length})',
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
                Icon(role.icon, size: 52, color: role.color),
                const SizedBox(height: 10),
                Text(
                  role.title,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: role.color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(role.desc, textAlign: TextAlign.center),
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
                      HapticFeedback.heavyImpact();
                      setState(() {
                        _nightInfo = null;
                        _phase = _OnwPhase.nightWerewolf;
                      });
                    }
                  }
                : null,
            child: Text(
              _revealIdx + 1 < widget.group.players.length
                  ? 'Sıradaki Oyuncu'
                  : 'Geceyi Başlat (Herkes Gözünü Kapatsın)',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNightWerewolf() {
    final wolves = [
      for (var i = 0; i < _initialRoles.length; i++)
        if (_initialRoles[i] == OnwRole.werewolf) widget.group.players[i].name,
    ];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Icon(Icons.pets_rounded, size: 56, color: AppTheme.danger),
          const SizedBox(height: 12),
          const Text(
            'Kurt Adamlar Uyansın',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.danger),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                wolves.isEmpty
                    ? 'Masada hiç Kurt Adam yok (hepsi ortadaki 3 kartta!).'
                    : wolves.length == 1
                        ? 'Tek Kurt: ${wolves.first}\nOrtadaki 1. Kart: ${_centerCards[0].title}'
                        : 'Kurt Adamlar: ${wolves.join(' & ')}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _nightInfo = null;
                _phase = _OnwPhase.nightSeer;
              });
            },
            child: const Text('Kurtlar Uyusun · Kâhin Uyansın'),
          ),
        ],
      ),
    );
  }

  Widget _buildNightSeer() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Kâhin Uyansın',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.purple),
          ),
          const SizedBox(height: 4),
          const Text(
            'Bir oyuncunun kartına veya ortadaki 2 karta bak:',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          if (_nightInfo != null) ...[
            Card(
              color: AppTheme.purple.withValues(alpha: 0.16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _nightInfo!,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const Spacer(),
          ] else
            Expanded(
              child: ListView(
                children: [
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.style_rounded, color: AppTheme.purple),
                      title: const Text('Ortadaki 2 Karta Bak'),
                      onTap: () => setState(() {
                        _nightInfo =
                            'Orta Kart 1: ${_centerCards[0].title}\nOrta Kart 2: ${_centerCards[1].title}';
                      }),
                    ),
                  ),
                  ...List.generate(widget.group.players.length, (i) {
                    if (_initialRoles[i] == OnwRole.seer) return const SizedBox.shrink();
                    return Card(
                      child: ListTile(
                        title: Text(widget.group.players[i].name),
                        trailing: const Icon(Icons.visibility_rounded),
                        onTap: () => setState(() {
                          _nightInfo =
                              '${widget.group.players[i].name}: ${_currentRoles[i].title}';
                        }),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _nightInfo = null;
                _phase = _OnwPhase.nightRobber;
              });
            },
            child: const Text('Kâhin Uyusun · Hırsız Uyansın'),
          ),
        ],
      ),
    );
  }

  Widget _buildNightRobber() {
    final robberIdx = _initialRoles.indexOf(OnwRole.robber);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Hırsız Uyansın',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.secondary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kartını değiştirmek istediğin kişiyi seç:',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          if (_nightInfo != null) ...[
            Card(
              color: AppTheme.secondary.withValues(alpha: 0.16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _nightInfo!,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const Spacer(),
          ] else
            Expanded(
              child: ListView(
                children: List.generate(widget.group.players.length, (i) {
                  if (i == robberIdx) return const SizedBox.shrink();
                  return Card(
                    child: ListTile(
                      title: Text(widget.group.players[i].name),
                      trailing: const Icon(Icons.swap_horiz_rounded),
                      onTap: () {
                        if (robberIdx >= 0) {
                          final tmp = _currentRoles[robberIdx];
                          _currentRoles[robberIdx] = _currentRoles[i];
                          _currentRoles[i] = tmp;
                          setState(() {
                            _nightInfo =
                                '${widget.group.players[i].name} ile değiştin! Yeni rolün: ${_currentRoles[robberIdx].title}';
                          });
                        }
                      },
                    ),
                  );
                }),
              ),
            ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _nightInfo = null;
                _troublemakerPicks.clear();
                _phase = _OnwPhase.nightTroublemaker;
              });
            },
            child: const Text('Hırsız Uyusun · Baş Belası Uyansın'),
          ),
        ],
      ),
    );
  }

  Widget _buildNightTroublemaker() {
    final tmIdx = _initialRoles.indexOf(OnwRole.troublemaker);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Baş Belası Uyansın',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.info),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kartlarını yer değiştireceğin 2 oyuncuyu seç:',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          if (_nightInfo != null) ...[
            Card(
              color: AppTheme.info.withValues(alpha: 0.16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _nightInfo!,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const Spacer(),
          ] else
            Expanded(
              child: ListView(
                children: List.generate(widget.group.players.length, (i) {
                  if (i == tmIdx) return const SizedBox.shrink();
                  final picked = _troublemakerPicks.contains(i);
                  return Card(
                    child: ListTile(
                      title: Text(widget.group.players[i].name),
                      trailing: Icon(
                        picked ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: picked ? AppTheme.info : AppTheme.textSecondary,
                      ),
                      onTap: () {
                        setState(() {
                          if (picked) {
                            _troublemakerPicks.remove(i);
                          } else {
                            _troublemakerPicks.add(i);
                            if (_troublemakerPicks.length == 2) {
                              final list = _troublemakerPicks.toList();
                              final tmp = _currentRoles[list[0]];
                              _currentRoles[list[0]] = _currentRoles[list[1]];
                              _currentRoles[list[1]] = tmp;
                              _nightInfo =
                                  '${widget.group.players[list[0]].name} ve ${widget.group.players[list[1]].name} kartları değiştirildi!';
                            }
                          }
                        });
                      },
                    ),
                  );
                }),
              ),
            ),
          ElevatedButton(
            onPressed: _startDiscussion,
            child: const Text('Herkes Uyansın · Tartışmayı Başlat'),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscussion() {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
            'Gece kartlar değişmiş olabilir!\nTartışın ve tek oylama ile Kurt Adamı bulun.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () {
              _timer?.cancel();
              setState(() => _phase = _OnwPhase.vote);
            },
            icon: const Icon(Icons.how_to_vote_rounded),
            label: const Text('Oylamaya Geç'),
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
            'Tek Oylama: Kimi Asıyorsunuz?',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: widget.group.players.length,
              itemBuilder: (_, i) {
                return Card(
                  child: ListTile(
                    title: Text(widget.group.players[i].name),
                    trailing: const Icon(Icons.gavel_rounded, color: AppTheme.danger),
                    onTap: () => setState(() {
                      _votedIndex = i;
                      _phase = _OnwPhase.finished;
                    }),
                  ),
                );
              },
            ),
          ),
          OutlinedButton(
            onPressed: () => setState(() {
              _votedIndex = null;
              _phase = _OnwPhase.finished;
            }),
            child: const Text('Kimseyi Asma (Kurt Yoksa Kazanırsınız)'),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished() {
    final hasAnyWolf = _currentRoles.contains(OnwRole.werewolf);
    final villagersWon = _votedIndex == null
        ? !hasAnyWolf
        : _currentRoles[_votedIndex!] == OnwRole.werewolf;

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
                    color: villagersWon ? AppTheme.primary : AppTheme.danger,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    villagersWon ? 'Köylüler Kazandı!' : 'Kurt Adamlar Kazandı!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: villagersWon ? AppTheme.primary : AppTheme.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Son Roller (Değişimler Dahil):', style: TextStyle(fontWeight: FontWeight.w800)),
          Expanded(
            child: ListView.builder(
              itemCount: widget.group.players.length,
              itemBuilder: (_, i) {
                final r = _currentRoles[i];
                return ListTile(
                  dense: true,
                  leading: Icon(r.icon, color: r.color),
                  title: Text(widget.group.players[i].name),
                  trailing: Text(
                    r.title,
                    style: TextStyle(color: r.color, fontWeight: FontWeight.w700),
                  ),
                );
              },
            ),
          ),
          GameEndActions(
            onPlayAgain: () => setState(_setupRound),
            onSwitchGame: widget.onSwitchGame,
          ),
        ],
      ),
    );
  }
}
