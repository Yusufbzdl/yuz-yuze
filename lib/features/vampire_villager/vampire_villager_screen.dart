import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';
import 'vv_models.dart';

enum _VvPhase {
  setup,
  revealRoles,
  nightSleep,
  nightVampire,
  nightDoctor,
  nightSeer,
  daySummary,
  hunterShot,
  dayDiscussion,
  dayVote,
  finished,
}

class VampireVillagerScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const VampireVillagerScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<VampireVillagerScreen> createState() => _VampireVillagerScreenState();
}

class _VampireVillagerScreenState extends State<VampireVillagerScreen> {
  _VvPhase _phase = _VvPhase.setup;
  bool _manualRoles = false;
  late Map<VvRole, int> _roleCounts;
  int _discussionSecondsSetting = 120;

  late List<VvPlayerState> _states;
  int _revealIndex = 0;
  bool _revealedCurrent = false;
  int _round = 1;

  // Gece seçimleri
  VvPlayerState? _vampireTarget;
  VvPlayerState? _doctorTarget;
  VvPlayerState? _seerChecked;
  String _nightSummaryMessage = '';
  bool _hunterFromNight = false;

  // Gündüz sayacı
  Timer? _timer;
  int _secondsLeft = 120;
  bool _timerRunning = false;

  VvWinner? _winner;

  @override
  void initState() {
    super.initState();
    _roleCounts = buildBalancedRoleCounts(widget.group.players.length);
    _states = [];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _totalAssignedRoles =>
      _roleCounts.values.fold(0, (sum, v) => sum + v);

  void _startRoleDistribution() {
    final playerCount = widget.group.players.length;
    if (_manualRoles && _totalAssignedRoles != playerCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Toplam rol sayısı ($playerCount) oyuncu sayısına eşit olmalı.',
          ),
        ),
      );
      return;
    }

    final counts = _manualRoles
        ? _roleCounts
        : buildBalancedRoleCounts(playerCount);

    setState(() {
      _states = assignRoles(widget.group.players, counts);
      _revealIndex = 0;
      _revealedCurrent = false;
      _round = 1;
      _winner = null;
      _phase = _VvPhase.revealRoles;
    });
  }

  void _nextRevealOrStartNight() {
    if (_revealIndex + 1 < _states.length) {
      setState(() {
        _revealIndex++;
        _revealedCurrent = false;
      });
    } else {
      _enterNight();
    }
  }

  void _enterNight() {
    _timer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _vampireTarget = null;
      _doctorTarget = null;
      _seerChecked = null;
      _phase = _VvPhase.nightSleep;
    });
  }

  bool _hasAliveRole(VvRole role) =>
      _states.any((s) => s.isAlive && s.role == role);

  void _advanceFromVampire() {
    HapticFeedback.mediumImpact();
    if (_hasAliveRole(VvRole.doctor)) {
      setState(() => _phase = _VvPhase.nightDoctor);
    } else if (_hasAliveRole(VvRole.seer)) {
      setState(() => _phase = _VvPhase.nightSeer);
    } else {
      _resolveNight();
    }
  }

  void _advanceFromDoctor() {
    HapticFeedback.mediumImpact();
    if (_hasAliveRole(VvRole.seer)) {
      setState(() => _phase = _VvPhase.nightSeer);
    } else {
      _resolveNight();
    }
  }

  void _resolveNight() {
    HapticFeedback.heavyImpact();
    final target = _vampireTarget;
    final saved = _doctorTarget;

    if (target == null) {
      _nightSummaryMessage = 'Bu gece köy sakindi, kimse saldırıya uğramadı.';
      setState(() => _phase = _VvPhase.daySummary);
      return;
    }

    if (saved != null && saved.player.id == target.player.id) {
      _nightSummaryMessage =
          'Vampirler saldırdı ama Doktor ${target.player.name} adlı oyuncuyu son anda kurtardı!';
      setState(() => _phase = _VvPhase.daySummary);
      return;
    }

    target.isAlive = false;
    _nightSummaryMessage =
        'Acı haber! ${target.player.name} (${target.role.title}) gece saldırısında hayatını kaybetti.';

    if (target.role == VvRole.hunter) {
      _hunterFromNight = true;
      setState(() => _phase = _VvPhase.hunterShot);
      return;
    }

    final win = checkVvWinner(_states);
    if (win != null) {
      setState(() {
        _winner = win;
        _phase = _VvPhase.finished;
      });
    } else {
      setState(() => _phase = _VvPhase.daySummary);
    }
  }

  void _startDiscussion() {
    final win = checkVvWinner(_states);
    if (win != null) {
      setState(() {
        _winner = win;
        _phase = _VvPhase.finished;
      });
      return;
    }
    _timer?.cancel();
    setState(() {
      _secondsLeft = _discussionSecondsSetting;
      _timerRunning = true;
      _phase = _VvPhase.dayDiscussion;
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

  void _lynchPlayer(VvPlayerState? target) {
    _timer?.cancel();
    if (target == null) {
      setState(() {
        _round++;
      });
      _enterNight();
      return;
    }

    target.isAlive = false;
    if (target.role == VvRole.jester) {
      setState(() {
        _winner = VvWinner.jester;
        _phase = _VvPhase.finished;
      });
      return;
    }

    if (target.role == VvRole.hunter) {
      _hunterFromNight = false;
      setState(() => _phase = _VvPhase.hunterShot);
      return;
    }

    final win = checkVvWinner(_states, lynchedRole: target.role);
    if (win != null) {
      setState(() {
        _winner = win;
        _phase = _VvPhase.finished;
      });
    } else {
      setState(() => _round++);
      _enterNight();
    }
  }

  void _resolveHunterShot(VvPlayerState target) {
    target.isAlive = false;
    final win = checkVvWinner(_states);
    if (win != null) {
      setState(() {
        _winner = win;
        _phase = _VvPhase.finished;
      });
      return;
    }
    if (_hunterFromNight) {
      _nightSummaryMessage +=
          '\nAvcı giderken ${target.player.name} (${target.role.title}) adlı oyuncuyu da vurdu!';
      setState(() => _phase = _VvPhase.daySummary);
    } else {
      setState(() => _round++);
      _enterNight();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _phase == _VvPhase.setup || _phase == _VvPhase.finished
              ? 'Vampir Köylü'
              : 'Vampir Köylü · Tur $_round',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (_phase != _VvPhase.setup && _phase != _VvPhase.finished)
            TextButton(
              onPressed: () {
                _timer?.cancel();
                setState(() => _phase = _VvPhase.setup);
              },
              child: const Text('Sıfırla'),
            ),
        ],
      ),
      body: switch (_phase) {
        _VvPhase.setup => _buildSetup(),
        _VvPhase.revealRoles => _buildRevealRoles(),
        _VvPhase.nightSleep => _buildNightSleep(),
        _VvPhase.nightVampire => _buildNightSelect(
            title: 'Vampirler Uyansın',
            subtitle: 'Kurbanınızı seçin ve onaylayın:',
            accent: AppTheme.danger,
            candidates: _states
                .where((s) => s.isAlive && s.role != VvRole.vampire)
                .toList(),
            selected: _vampireTarget,
            onSelect: (s) => setState(() => _vampireTarget = s),
            onConfirm: _advanceFromVampire,
          ),
        _VvPhase.nightDoctor => _buildNightSelect(
            title: 'Doktor Uyansın',
            subtitle: 'Bu gece kimi koruyacaksın?',
            accent: AppTheme.info,
            candidates: _states.where((s) => s.isAlive).toList(),
            selected: _doctorTarget,
            onSelect: (s) => setState(() => _doctorTarget = s),
            onConfirm: _advanceFromDoctor,
          ),
        _VvPhase.nightSeer => _buildNightSeer(),
        _VvPhase.daySummary => _buildDaySummary(),
        _VvPhase.hunterShot => _buildHunterShot(),
        _VvPhase.dayDiscussion => _buildDayDiscussion(),
        _VvPhase.dayVote => _buildDayVote(),
        _VvPhase.finished => _buildFinished(),
      },
    );
  }

  Widget _buildSetup() {
    final playerCount = widget.group.players.length;
    final balanced = buildBalancedRoleCounts(playerCount);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.auto_fix_high_rounded, color: AppTheme.purple),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Moderatörsüz Otomatik Yönetici',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$playerCount oyuncu için hakem gerekmeden gece/gündüz döngüsü yönetilir.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          value: _manualRoles,
          onChanged: (v) => setState(() {
            _manualRoles = v;
            if (!v) _roleCounts = balanced;
          }),
          title: const Text(
            'Manuel Rol Seçimi (İleri Seviye)',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            _manualRoles
                ? 'Toplam: $_totalAssignedRoles / $playerCount'
                : 'Otomatik dengelenmiş rol dağılımı aktif',
          ),
        ),
        const SizedBox(height: 8),
        ...VvRole.values.map((role) {
          final count = (_manualRoles ? _roleCounts : balanced)[role] ?? 0;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(role.icon, color: role.color),
              title: Text(
                role.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                role.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: _manualRoles
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: count > 0
                              ? () => setState(
                                    () => _roleCounts[role] = count - 1,
                                  )
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(
                            () => _roleCounts[role] = count + 1,
                          ),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    )
                  : Chip(label: Text('$count')),
            ),
          );
        }),
        const SizedBox(height: 16),
        const Text(
          'Gündüz Tartışma Süresi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 60, label: Text('1 dk')),
            ButtonSegment(value: 120, label: Text('2 dk')),
            ButtonSegment(value: 180, label: Text('3 dk')),
          ],
          selected: {_discussionSecondsSetting},
          onSelectionChanged: (s) =>
              setState(() => _discussionSecondsSetting = s.first),
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: _startRoleDistribution,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Rolleri Dağıt'),
        ),
      ],
    );
  }

  Widget _buildRevealRoles() {
    final current = _states[_revealIndex];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Oyuncu ${_revealIndex + 1} / ${_states.length}',
            style: const TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          HoldToReveal(
            key: ValueKey(current.player.id),
            playerName: current.player.name,
            accentColor: current.role.color,
            onRevealedOnce: () => setState(() => _revealedCurrent = true),
            revealedContent: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(current.role.icon, size: 52, color: current.role.color),
                const SizedBox(height: 12),
                Text(
                  current.role.title,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: current.role.color,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  current.role.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, height: 1.35),
                ),
              ],
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _revealedCurrent ? _nextRevealOrStartNight : null,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              _revealIndex + 1 < _states.length
                  ? 'Telefonu Sonraki Oyuncuya Ver'
                  : 'Geceyi Başlat',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNightSleep() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Icon(
            Icons.bedtime_rounded,
            size: 72,
            color: AppTheme.purple,
          ),
          const SizedBox(height: 18),
          const Text(
            'Gece Oldu!',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Herkes gözlerini kapatsın.\nTelefonu masanın ortasına veya sıradaki role yakın tutun.\n\nHazır olunca yalnızca Vampirler gözlerini açsın.',
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              setState(() => _phase = _VvPhase.nightVampire);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.purple),
            icon: const Icon(Icons.visibility_rounded),
            label: const Text('Vampirler Uyandı · Devam'),
          ),
        ],
      ),
    );
  }

  Widget _buildNightSelect({
    required String title,
    required String subtitle,
    required Color accent,
    required List<VvPlayerState> candidates,
    required VvPlayerState? selected,
    required ValueChanged<VvPlayerState> onSelect,
    required VoidCallback onConfirm,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.builder(
              itemCount: candidates.length,
              itemBuilder: (_, i) {
                final c = candidates[i];
                final isSelected = selected?.player.id == c.player.id;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: isSelected ? accent : AppTheme.borderDark,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => onSelect(c),
                    title: Text(
                      c.player.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: isSelected ? accent : AppTheme.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: selected != null ? onConfirm : null,
            style: ElevatedButton.styleFrom(backgroundColor: accent),
            child: const Text('Seçimi Onayla ve Gözleri Kapat'),
          ),
        ],
      ),
    );
  }

  Widget _buildNightSeer() {
    final candidates = _states
        .where((s) => s.isAlive && s.role != VvRole.seer)
        .toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Gözcü (Dedektif) Uyansın',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.purple,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kimliğini kontrol etmek istediğin oyuncuya dokun:',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),
          if (_seerChecked != null) ...[
            Card(
              color: (_seerChecked!.role == VvRole.vampire
                      ? AppTheme.danger
                      : AppTheme.primary)
                  .withValues(alpha: 0.16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      _seerChecked!.player.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _seerChecked!.role == VvRole.vampire
                          ? 'BU KİŞİ BİR VAMPİR!'
                          : 'Bu kişi Vampir DEĞİL.',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: _seerChecked!.role == VvRole.vampire
                            ? AppTheme.danger
                            : AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _resolveNight,
              child: const Text('Bilgiyi Gizle ve Sabahı Başlat'),
            ),
          ] else
            Expanded(
              child: ListView.builder(
                itemCount: candidates.length,
                itemBuilder: (_, i) {
                  final c = candidates[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        setState(() => _seerChecked = c);
                      },
                      title: Text(
                        c.player.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: const Icon(Icons.search_rounded),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDaySummary() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Icon(
            Icons.wb_sunny_rounded,
            size: 68,
            color: AppTheme.secondary,
          ),
          const SizedBox(height: 16),
          const Text(
            'Gündüz Oldu!',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _nightSummaryMessage,
                style: const TextStyle(fontSize: 16, height: 1.4),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _startDiscussion,
            icon: const Icon(Icons.forum_rounded),
            label: const Text('Tartışmayı Başlat'),
          ),
        ],
      ),
    );
  }

  Widget _buildHunterShot() {
    final alive = _states.where((s) => s.isAlive).toList();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Avcı Elendi · Son Atış!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.secondary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Avcı giderken yanında götüreceği kişiyi seçsin:',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: alive.length,
              itemBuilder: (_, i) {
                final c = alive[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      c.player.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(
                      Icons.gps_fixed_rounded,
                      color: AppTheme.secondary,
                    ),
                    onTap: () => _resolveHunterShot(c),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayDiscussion() {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    final aliveCount = _states.where((s) => s.isAlive).length;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hayatta kalan: $aliveCount kişi',
            style: const TextStyle(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          Text(
            '$mins:$secs',
            style: TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w900,
              color: _secondsLeft <= 15 ? AppTheme.danger : AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Masada yüz yüze tartışın!\nŞüphelendiklerinizi sorgulayın.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton.icon(
              onPressed: _toggleTimer,
              icon: Icon(
                _timerRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(_timerRunning ? 'Duraklat' : 'Devam Et'),
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () {
              _timer?.cancel();
              setState(() => _phase = _VvPhase.dayVote);
            },
            icon: const Icon(Icons.how_to_vote_rounded),
            label: const Text('Oylamaya Geç'),
          ),
        ],
      ),
    );
  }

  Widget _buildDayVote() {
    final alive = _states.where((s) => s.isAlive).toList();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Gündüz Oylaması',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          const Text(
            'En çok oyu alan kişiyi seçin veya kimseyi elemeyin:',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: alive.length,
              itemBuilder: (_, i) {
                final c = alive[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      c.player.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(
                      Icons.gavel_rounded,
                      color: AppTheme.danger,
                    ),
                    onTap: () => _lynchPlayer(c),
                  ),
                );
              },
            ),
          ),
          OutlinedButton(
            onPressed: () => _lynchPlayer(null),
            child: const Text('Kimse Elenmedi (Geceye Geç)'),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished() {
    final (title, color) = switch (_winner) {
      VvWinner.villagers => ('Köylüler Kazandı!', AppTheme.primary),
      VvWinner.vampires => ('Vampirler Kazandı!', AppTheme.danger),
      VvWinner.jester => ('Soytarı Kazandı!', const Color(0xFFEC4899)),
      null => ('Oyun Bitti', AppTheme.textPrimary),
    };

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
                  Icon(Icons.emoji_events_rounded, size: 48, color: color),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Tüm Roller',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: _states.length,
              itemBuilder: (_, i) {
                final s = _states[i];
                return ListTile(
                  dense: true,
                  leading: Icon(s.role.icon, color: s.role.color),
                  title: Text(
                    s.player.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration:
                          s.isAlive ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  trailing: Text(
                    s.role.title,
                    style: TextStyle(
                      color: s.role.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          GameEndActions(
            onPlayAgain: _startRoleDistribution,
            onSwitchGame: widget.onSwitchGame,
          ),
        ],
      ),
    );
  }
}
