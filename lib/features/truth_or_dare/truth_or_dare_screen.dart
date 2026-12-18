import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/player.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import 'dc_models.dart';

enum _DcPhase { setup, chooseType, showCard, finished }

class TruthOrDareScreen extends StatefulWidget {
  final StorageService storage;
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const TruthOrDareScreen({
    super.key,
    required this.storage,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<TruthOrDareScreen> createState() => _TruthOrDareScreenState();
}

class _TruthOrDareScreenState extends State<TruthOrDareScreen> {
  _DcPhase _phase = _DcPhase.setup;

  final Set<DcCategory> _selectedCategories = {
    DcCategory.classic,
    DcCategory.funny,
    DcCategory.party,
  };
  bool _useFairAlgorithm = true;
  int _passesPerPlayer = 2;

  late FairTurnSelector _turnSelector;
  late Map<String, int> _remainingPasses;
  late List<DcCard> _customCards;
  final Random _rng = Random();

  Player? _currentPlayer;
  DcCard? _currentCard;
  String? _activePenalty;
  int _completedTurns = 0;

  @override
  void initState() {
    super.initState();
    _loadCustomCards();
    _initSession();
  }

  void _loadCustomCards() {
    _customCards = widget.storage
        .getCustomDcCardsRaw()
        .map(DcCard.fromJson)
        .toList();
  }

  void _initSession() {
    _turnSelector = FairTurnSelector(widget.group.players, rng: _rng);
    _remainingPasses = {
      for (final p in widget.group.players) p.id: _passesPerPlayer,
    };
    _currentPlayer = null;
    _currentCard = null;
    _activePenalty = null;
    _completedTurns = 0;
  }

  void _startGame() {
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az bir kategori seçmelisiniz.')),
      );
      return;
    }
    _initSession();
    _pickNextPlayer();
  }

  void _pickNextPlayer() {
    HapticFeedback.selectionClick();
    setState(() {
      _currentPlayer = _useFairAlgorithm
          ? _turnSelector.nextFairPlayer()
          : _turnSelector.spinWheel();
      _currentCard = null;
      _activePenalty = null;
      _phase = _DcPhase.chooseType;
    });
  }

  Future<void> _drawCard(DcType type) async {
    final allCards = [...defaultDcCards, ..._customCards]
        .where((c) => _selectedCategories.contains(c.category) && c.type == type)
        .toList();

    if (allCards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Seçili kategorilerde ${type.label} kartı bulunamadı. Başka kategori ekleyin.',
          ),
        ),
      );
      return;
    }

    final seen = widget.storage.getSeenPromptIds();
    var unseen = allCards.where((c) => !seen.contains(c.id)).toList();

    if (unseen.isEmpty) {
      await widget.storage.clearSeenPromptsByPrefix('dc_');
      unseen = allCards;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tüm kartlar görüldü! Deste yeniden karıştırıldı.'),
          ),
        );
      }
    }

    final picked = unseen[_rng.nextInt(unseen.length)];
    await widget.storage.markPromptSeen(picked.id);

    setState(() {
      _currentCard = picked;
      _activePenalty = null;
      _phase = _DcPhase.showCard;
    });
  }

  void _completeTurn() {
    setState(() => _completedTurns++);
    _pickNextPlayer();
  }

  void _passTurn() {
    final player = _currentPlayer;
    if (player == null) return;
    final left = _remainingPasses[player.id] ?? 0;
    if (left > 0) {
      setState(() {
        _remainingPasses[player.id] = left - 1;
      });
      _pickNextPlayer();
    } else {
      // Pas hakkı bitti -> Mini Ceza!
      HapticFeedback.heavyImpact();
      setState(() {
        _activePenalty =
            dcMiniPenalties[_rng.nextInt(dcMiniPenalties.length)];
      });
    }
  }

  Future<void> _showAddCustomCardDialog() async {
    final textCtrl = TextEditingController();
    DcType type = DcType.truth;

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          title: const Text('Kendi Kartını Ekle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<DcType>(
                segments: const [
                  ButtonSegment(value: DcType.truth, label: Text('Doğruluk')),
                  ButtonSegment(value: DcType.dare, label: Text('Cesaret')),
                ],
                selected: {type},
                onSelectionChanged: (s) => setDialogState(() => type = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Soru veya cesaret görevini yaz...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );

    if (added == true && textCtrl.text.trim().isNotEmpty) {
      final card = DcCard(
        id: 'dc_custom_${DateTime.now().microsecondsSinceEpoch}',
        category: DcCategory.custom,
        type: type,
        text: textCtrl.text.trim(),
        isCustom: true,
      );
      _customCards.add(card);
      await widget.storage.saveCustomDcCardsRaw(
        _customCards.map((c) => c.toJson()).toList(),
      );
      setState(() {
        _selectedCategories.add(DcCategory.custom);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Doğruluk mu Cesaretlik mi',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (_phase == _DcPhase.chooseType || _phase == _DcPhase.showCard)
            TextButton(
              onPressed: () => setState(() => _phase = _DcPhase.finished),
              child: const Text('Bitir'),
            ),
        ],
      ),
      body: switch (_phase) {
        _DcPhase.setup => _buildSetup(),
        _DcPhase.chooseType => _buildChooseType(),
        _DcPhase.showCard => _buildShowCard(),
        _DcPhase.finished => _buildFinished(),
      },
    );
  }

  Widget _buildSetup() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Kategoriler',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            TextButton.icon(
              onPressed: _showAddCustomCardDialog,
              icon: const Icon(Icons.add_card_rounded, size: 18),
              label: Text('Kart Ekle (${_customCards.length})'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: DcCategory.values.map((cat) {
            final selected = _selectedCategories.contains(cat);
            return FilterChip(
              label: Text(cat.label),
              selected: selected,
              onSelected: (v) {
                setState(() {
                  if (v) {
                    _selectedCategories.add(cat);
                  } else {
                    _selectedCategories.remove(cat);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        const Text(
          'Sıra Belirleme',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: true,
              icon: Icon(Icons.balance_rounded),
              label: Text('Adil Dağılım'),
            ),
            ButtonSegment(
              value: false,
              icon: Icon(Icons.casino_rounded),
              label: Text('Rastgele Çark'),
            ),
          ],
          selected: {_useFairAlgorithm},
          onSelectionChanged: (s) => setState(() => _useFairAlgorithm = s.first),
        ),
        const SizedBox(height: 6),
        Text(
          _useFairAlgorithm
              ? 'Son turda seçilmeyen ve en az tur alan oyunculara öncelik verir.'
              : 'Her tur tamamen rastgele bir oyuncu seçer.',
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 22),
        const Text(
          'Oyuncu Başına Pas Hakkı',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('0 (Direkt Ceza)')),
            ButtonSegment(value: 1, label: Text('1 Pas')),
            ButtonSegment(value: 2, label: Text('2 Pas')),
          ],
          selected: {_passesPerPlayer},
          onSelectionChanged: (s) => setState(() => _passesPerPlayer = s.first),
        ),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: _startGame,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Oyunu Başlat'),
        ),
      ],
    );
  }

  Widget _buildChooseType() {
    final player = _currentPlayer!;
    final passesLeft = _remainingPasses[player.id] ?? 0;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tur #${_completedTurns + 1}',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Text(
                    'Sıra Sende',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    player.name,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kalan pas hakkı: $passesLeft',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _drawCard(DcType.truth),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.info,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  icon: const Icon(Icons.psychology_alt_rounded),
                  label: const Text('Doğruluk'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _drawCard(DcType.dare),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('Cesaret'),
                ),
              ),
            ],
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: _pickNextPlayer,
            icon: const Icon(Icons.shuffle_rounded),
            label: const Text('Farklı oyuncu seç'),
          ),
        ],
      ),
    );
  }

  Widget _buildShowCard() {
    final player = _currentPlayer!;
    final card = _currentCard!;
    final isTruth = card.type == DcType.truth;
    final accent = isTruth ? AppTheme.info : AppTheme.secondary;
    final passesLeft = _remainingPasses[player.id] ?? 0;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Chip(
                label: Text('${player.name} · ${card.type.label}'),
                backgroundColor: accent.withValues(alpha: 0.16),
                side: BorderSide(color: accent),
              ),
              const SizedBox(width: 8),
              Chip(label: Text(card.category.label)),
            ],
          ),
          const Spacer(),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: accent, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                card.text,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          if (_activePenalty != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.danger.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.danger),
              ),
              child: Column(
                children: [
                  const Text(
                    'PAS HAKKIN BİTTİ · MİNİ CEZA!',
                    style: TextStyle(
                      color: AppTheme.danger,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _activePenalty!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _completeTurn,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              _activePenalty != null ? 'Cezayı Yaptım, Devam' : 'Tamamlandı',
            ),
          ),
          if (_activePenalty == null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _passTurn,
              icon: const Icon(Icons.skip_next_rounded),
              label: Text(
                passesLeft > 0
                    ? 'Pas Geç ($passesLeft hak kaldı)'
                    : 'Pas Geç (Mini Ceza Uygulanır)',
              ),
            ),
          ],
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
          const Spacer(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.celebration_rounded,
                    size: 48,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Oyun Tamamlandı!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toplam $_completedTurns tur oynandı.',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          GameEndActions(
            onPlayAgain: () => setState(() {
              _initSession();
              _phase = _DcPhase.setup;
            }),
            onSwitchGame: widget.onSwitchGame,
          ),
        ],
      ),
    );
  }
}
