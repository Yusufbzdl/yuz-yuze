import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/player.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/game_end_actions.dart';
import '../../core/widgets/hold_to_reveal.dart';

enum _AgentColor { red, blue, neutral, assassin }

const List<String> _codenamesWords = [
  'KAHVE', 'KAMP', 'DENİZ', 'AY', 'KALE', 'GÜNEŞ', 'KÖPRÜ', 'TREN', 'ORMAN', 'PİANO',
  'ALTIN', 'GÖLGE', 'ROBOT', 'KORSAN', 'ŞATO', 'YILDIZ', 'KUTUP', 'PUSULA', 'SAAT', 'KRAL',
  'BULUT', 'ATEŞ', 'SU', 'RÜZGAR', 'ELMAS', 'KİTAP', 'HARİTA', 'FENER', 'BİSİKLET', 'SİNEMA',
  'ADA', 'MAĞARA', 'VOLKAN', 'UZAY', 'GALAKSİ', 'DERYA', 'KARTAL', 'ASLAN', 'ZAMAN', 'MASKE',
];

/// Kod Adları (Codenames Tarzı) - 5x5 Takımlı Kelime Çağrışım Oyunu.
class CodenamesScreen extends StatefulWidget {
  final PlayerGroup group;
  final VoidCallback onSwitchGame;

  const CodenamesScreen({
    super.key,
    required this.group,
    required this.onSwitchGame,
  });

  @override
  State<CodenamesScreen> createState() => _CodenamesScreenState();
}

class _CodenamesScreenState extends State<CodenamesScreen> {
  final Random _rng = Random();
  late List<String> _words;
  late List<_AgentColor> _keyMap;
  late List<bool> _revealed;
  bool _redTurn = true;
  String? _winnerText;

  @override
  void initState() {
    super.initState();
    _setupBoard();
  }

  void _setupBoard() {
    final pool = List<String>.from(_codenamesWords)..shuffle(_rng);
    _words = pool.take(25).toList();
    _keyMap = [
      for (var i = 0; i < 9; i++) _AgentColor.red,
      for (var i = 0; i < 8; i++) _AgentColor.blue,
      for (var i = 0; i < 7; i++) _AgentColor.neutral,
      _AgentColor.assassin,
    ]..shuffle(_rng);
    _revealed = List<bool>.filled(25, false);
    _redTurn = true;
    _winnerText = null;
  }

  int _remaining(_AgentColor c) {
    var cnt = 0;
    for (var i = 0; i < 25; i++) {
      if (!_revealed[i] && _keyMap[i] == c) cnt++;
    }
    return cnt;
  }

  void _tapWord(int i) {
    if (_winnerText != null || _revealed[i]) return;
    setState(() {
      _revealed[i] = true;
      final role = _keyMap[i];
      if (role == _AgentColor.assassin) {
        _winnerText = _redTurn
            ? 'SUİKASTÇI! Mavi Takım Kazandı!'
            : 'SUİKASTÇI! Kırmızı Takım Kazandı!';
      } else if (_remaining(_AgentColor.red) == 0) {
        _winnerText = 'Kırmızı Takım Tüm Ajanları Buldu!';
      } else if (_remaining(_AgentColor.blue) == 0) {
        _winnerText = 'Mavi Takım Tüm Ajanları Buldu!';
      } else if ((_redTurn && role != _AgentColor.red) ||
          (!_redTurn && role != _AgentColor.blue)) {
        _redTurn = !_redTurn;
      }
    });
  }

  Color _colorFor(_AgentColor c) => switch (c) {
        _AgentColor.red => AppTheme.danger,
        _AgentColor.blue => AppTheme.info,
        _AgentColor.neutral => const Color(0xFF6B7280),
        _AgentColor.assassin => Colors.black,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kod Adları (5×5)', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton(
            onPressed: () => setState(() => _redTurn = !_redTurn),
            child: const Text('Sırayı Geç'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Chip(
                  side: BorderSide(color: _redTurn ? AppTheme.danger : AppTheme.borderDark),
                  label: Text('Kırmızı: ${_remaining(_AgentColor.red)}'),
                ),
                Text(
                  _winnerText ?? (_redTurn ? 'Kırmızı Tur' : 'Mavi Tur'),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _winnerText != null
                        ? AppTheme.primary
                        : (_redTurn ? AppTheme.danger : AppTheme.info),
                  ),
                ),
                Chip(
                  side: BorderSide(color: !_redTurn ? AppTheme.info : AppTheme.borderDark),
                  label: Text('Mavi: ${_remaining(_AgentColor.blue)}'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Kaptanlar için gizli renk haritası
            HoldToReveal(
              playerName: 'Takım Kaptanları (Spymaster)',
              promptText: 'Renk haritasını görmek için basılı tut',
              revealedContent: SizedBox(
                width: 170,
                height: 170,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: 25,
                  itemBuilder: (_, i) => Container(
                    decoration: BoxDecoration(
                      color: _colorFor(_keyMap[i]),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: 1.25,
                ),
                itemCount: 25,
                itemBuilder: (_, i) {
                  final rev = _revealed[i];
                  final bg = rev ? _colorFor(_keyMap[i]) : AppTheme.cardDark;
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _tapWord(i),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderDark),
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(2),
                      child: Text(
                        _words[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: rev ? Colors.white : AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_winnerText != null)
              GameEndActions(
                onPlayAgain: () => setState(_setupBoard),
                onSwitchGame: widget.onSwitchGame,
              ),
          ],
        ),
      ),
    );
  }
}
