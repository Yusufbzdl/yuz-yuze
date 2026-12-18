import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';

const List<String> _drawWords = [
  'Kedi',
  'Güneş',
  'Uçak',
  'Kahve',
  'Çadır',
  'Bisiklet',
  'Deniz Feneri',
  'Pizza',
  'Kardan Adam',
  'Gitar',
  'Roket',
  'Gözlük',
  'Saat',
  'Köprü',
  'Balık',
];

class DrawGuessScreen extends StatefulWidget {
  final LanSession session;

  const DrawGuessScreen({super.key, required this.session});

  @override
  State<DrawGuessScreen> createState() => _DrawGuessScreenState();
}

class _DrawGuessScreenState extends State<DrawGuessScreen> {
  final TextEditingController _guessCtrl = TextEditingController();
  Map<String, dynamic>? _state;

  // Host durumu
  int _drawerIndex = 0;
  String _currentWord = '';
  final List<List<Map<String, double>>> _strokes = [];
  final Map<String, int> _scores = {};
  final List<String> _feed = [];
  final Random _rng = Random();

  StreamSubscription<({String playerId, Map<String, dynamic> action})>?
      _actionSub;
  StreamSubscription<Map<String, dynamic>>? _stateSub;

  @override
  void initState() {
    super.initState();
    _stateSub = widget.session.onGameState.listen((s) {
      if (mounted) setState(() => _state = s);
    });

    if (widget.session.isHost) {
      for (final p in widget.session.players) {
        _scores[p.id] = 0;
      }
      _currentWord = _drawWords[_rng.nextInt(_drawWords.length)];
      _actionSub = widget.session.onClientAction.listen(_handleHostAction);
      WidgetsBinding.instance.addPostFrameCallback((_) => _broadcast());
    }
  }

  @override
  void dispose() {
    _guessCtrl.dispose();
    _actionSub?.cancel();
    _stateSub?.cancel();
    super.dispose();
  }

  void _broadcast() {
    final players = widget.session.players;
    widget.session.broadcastGameState({
      'players': players.map((p) => p.toJson()).toList(),
      'drawerId': players[_drawerIndex].id,
      'word': _currentWord,
      'strokes': _strokes,
      'scores': _scores,
      'feed': _feed,
    });
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    final op = ev.action['op'] as String?;
    final players = widget.session.players;
    final drawerId = players[_drawerIndex].id;

    if (op == 'addStroke' && ev.playerId == drawerId) {
      final pts = (ev.action['points'] as List<dynamic>)
          .map((e) => Map<String, double>.from(
                (e as Map).map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
              ))
          .toList();
      _strokes.add(pts);
      _broadcast();
    } else if (op == 'clear' && ev.playerId == drawerId) {
      _strokes.clear();
      _broadcast();
    } else if (op == 'guess' && ev.playerId != drawerId) {
      final text = (ev.action['text'] as String? ?? '').trim();
      if (text.isEmpty) return;
      final guesser = players.firstWhere((p) => p.id == ev.playerId);
      if (text.toLowerCase() == _currentWord.toLowerCase()) {
        _scores[guesser.id] = (_scores[guesser.id] ?? 0) + 10;
        _scores[drawerId] = (_scores[drawerId] ?? 0) + 5;
        _feed.insert(0, '${guesser.name} DOĞRU BİLDİ! ($_currentWord)');
        _drawerIndex = (_drawerIndex + 1) % players.length;
        _currentWord = _drawWords[_rng.nextInt(_drawWords.length)];
        _strokes.clear();
      } else {
        _feed.insert(0, '${guesser.name}: $text');
        if (_feed.length > 15) _feed.removeLast();
      }
      _broadcast();
    } else if (op == 'skip' && ev.playerId == drawerId) {
      _feed.insert(0, 'Pas geçildi (Kelime: $_currentWord)');
      _drawerIndex = (_drawerIndex + 1) % players.length;
      _currentWord = _drawWords[_rng.nextInt(_drawWords.length)];
      _strokes.clear();
      _broadcast();
    }
  }

  List<Map<String, double>> _activeStroke = [];

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Çiz & Tahmin Et')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final players = (s['players'] as List<dynamic>)
        .map((e) => LanPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final drawerId = s['drawerId'] as String;
    final isDrawer = drawerId == widget.session.self.id;
    final word = s['word'] as String;
    final scores = Map<String, dynamic>.from(s['scores'] as Map);
    final feed = (s['feed'] as List<dynamic>).cast<String>();
    final strokesRaw = (s['strokes'] as List<dynamic>)
        .map((st) => (st as List<dynamic>)
            .map((pt) => Offset(
                  ((pt as Map)['x'] as num).toDouble(),
                  (pt['y'] as num).toDouble(),
                ))
            .toList())
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Çiz & Tahmin Et',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (isDrawer) ...[
            IconButton(
              tooltip: 'Temizle',
              onPressed: () => widget.session.sendAction({'op': 'clear'}),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
            TextButton(
              onPressed: () => widget.session.sendAction({'op': 'skip'}),
              child: const Text('Pas'),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Puan çubuğu
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: players.map((p) {
                final sc = scores[p.id] ?? 0;
                final drawing = p.id == drawerId;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    label: Text('${drawing ? "✏️ " : ""}${p.name}: $sc'),
                  ),
                );
              }).toList(),
            ),
          ),

          // Kelime / Durum
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            child: Text(
              isDrawer
                  ? 'Çizeceğin Kelime: $word'
                  : 'Çizen: ${players.firstWhere((p) => p.id == drawerId).name}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: isDrawer ? AppTheme.primary : AppTheme.info,
              ),
            ),
          ),

          // Tuval
          Expanded(
            flex: 3,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: LayoutBuilder(
                builder: (ctx, constraints) {
                  return GestureDetector(
                    onPanStart: isDrawer
                        ? (d) {
                            _activeStroke = [
                              {
                                'x': d.localPosition.dx / constraints.maxWidth,
                                'y': d.localPosition.dy / constraints.maxHeight,
                              }
                            ];
                          }
                        : null,
                    onPanUpdate: isDrawer
                        ? (d) {
                            setState(() {
                              _activeStroke.add({
                                'x': (d.localPosition.dx / constraints.maxWidth)
                                    .clamp(0.0, 1.0),
                                'y': (d.localPosition.dy / constraints.maxHeight)
                                    .clamp(0.0, 1.0),
                              });
                            });
                          }
                        : null,
                    onPanEnd: isDrawer
                        ? (_) {
                            if (_activeStroke.isNotEmpty) {
                              widget.session.sendAction({
                                'op': 'addStroke',
                                'points': _activeStroke,
                              });
                              _activeStroke = [];
                            }
                          }
                        : null,
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _CanvasPainter(
                        strokes: [
                          ...strokesRaw,
                          if (_activeStroke.isNotEmpty)
                            _activeStroke
                                .map((pt) => Offset(pt['x']!, pt['y']!))
                                .toList(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Tahmin akışı + Giriş
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      itemCount: feed.length,
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          feed[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: feed[i].contains('DOĞRU BİLDİ')
                                ? FontWeight.w800
                                : FontWeight.normal,
                            color: feed[i].contains('DOĞRU BİLDİ')
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!isDrawer)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _guessCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Tahminini yaz...',
                              isDense: true,
                            ),
                            onSubmitted: (_) => _sendGuess(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _sendGuess,
                          child: const Text('Gönder'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _sendGuess() {
    final text = _guessCtrl.text.trim();
    if (text.isEmpty) return;
    widget.session.sendAction({'op': 'guess', 'text': text});
    _guessCtrl.clear();
  }
}

class _CanvasPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  const _CanvasPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()
        ..moveTo(stroke.first.dx * size.width, stroke.first.dy * size.height);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx * size.width, stroke[i].dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasPainter oldDelegate) => true;
}
