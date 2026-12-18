import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';

class _QuizQ {
  final String question;
  final List<String> options;
  final int correctIndex;
  const _QuizQ(this.question, this.options, this.correctIndex);
}

const List<_QuizQ> _quizQuestions = [
  _QuizQ('Güneş sistemindeki en büyük gezegen hangisidir?', ['Mars', 'Jüpiter', 'Satürn', 'Venüs'], 1),
  _QuizQ('Türkiye’nin yüzölçümü bakımından en büyük ili hangisidir?', ['Ankara', 'Erzurum', 'Konya', 'Sivas'], 2),
  _QuizQ('İstiklal Marşı’nın bestecisi kimdir?', ['Osman Zeki Üngör', 'Mehmet Akif Ersoy', 'Cemal Reşit Rey', 'Ahmet Adnan Saygun'], 0),
  _QuizQ('Bir satranç tahtasında toplam kaç kare vardır?', ['32', '48', '64', '81'], 2),
  _QuizQ('Hangi elementin kimyasal sembolü "Au" dur?', ['Gümüş', 'Altın', 'Alüminyum', 'Bakır'], 1),
  _QuizQ('Dünyanın en derin okyanus çukuru hangisidir?', ['Mariana Çukuru', 'Tonga Çukuru', 'Java Çukuru', 'Puerto Rico'], 0),
];

/// Çoklu Telefon (Wi-Fi Oda) Hızlı Bilgi Yarışması (Quiz Arena).
class QuizArenaScreen extends StatefulWidget {
  final LanSession session;

  const QuizArenaScreen({super.key, required this.session});

  @override
  State<QuizArenaScreen> createState() => _QuizArenaScreenState();
}

class _QuizArenaScreenState extends State<QuizArenaScreen> {
  Map<String, dynamic>? _state;
  int _qIndex = 0;
  final Map<String, int> _scores = {};
  final Set<String> _answeredThisQ = {};
  bool _finished = false;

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
      _actionSub = widget.session.onClientAction.listen(_handleHostAction);
      WidgetsBinding.instance.addPostFrameCallback((_) => _broadcast());
    }
  }

  @override
  void dispose() {
    _actionSub?.cancel();
    _stateSub?.cancel();
    super.dispose();
  }

  void _broadcast() {
    widget.session.broadcastGameState({
      'players': widget.session.players.map((p) => p.toJson()).toList(),
      'qIndex': _qIndex,
      'scores': _scores,
      'answered': _answeredThisQ.toList(),
      'finished': _finished,
    });
  }

  void _handleHostAction(({String playerId, Map<String, dynamic> action}) ev) {
    if (_finished) return;
    final op = ev.action['op'] as String?;
    if (op == 'answer') {
      if (_answeredThisQ.contains(ev.playerId)) return;
      final choice = ev.action['choice'] as int;
      _answeredThisQ.add(ev.playerId);
      if (choice == _quizQuestions[_qIndex].correctIndex) {
        // İlk doğru bilen daha çok puan alır!
        final bonus = (15 - _answeredThisQ.length * 2).clamp(5, 15);
        _scores[ev.playerId] = (_scores[ev.playerId] ?? 0) + bonus;
      }
      if (_answeredThisQ.length >= widget.session.players.length) {
        if (_qIndex + 1 >= _quizQuestions.length) {
          _finished = true;
        } else {
          _qIndex++;
          _answeredThisQ.clear();
        }
      }
      _broadcast();
    } else if (op == 'restart' && ev.playerId == widget.session.self.id) {
      _qIndex = 0;
      _answeredThisQ.clear();
      _finished = false;
      for (final p in widget.session.players) {
        _scores[p.id] = 0;
      }
      _broadcast();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz Arena')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final players = (s['players'] as List<dynamic>)
        .map((e) => LanPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final qIndex = s['qIndex'] as int;
    final scores = Map<String, dynamic>.from(s['scores'] as Map);
    final answered = (s['answered'] as List<dynamic>).cast<String>().toSet();
    final finished = s['finished'] as bool? ?? false;
    final alreadyAnswered = answered.contains(widget.session.self.id);

    if (finished) {
      final sorted = List<LanPlayer>.from(players)
        ..sort((a, b) => ((scores[b.id] as int?) ?? 0)
            .compareTo((scores[a.id] as int?) ?? 0));
      return Scaffold(
        appBar: AppBar(
          title: const Text('Quiz Arena · Sonuç'),
          actions: [
            if (widget.session.isHost)
              TextButton(
                onPressed: () => widget.session.sendAction({'op': 'restart'}),
                child: const Text('Tekrar Oyna'),
              ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: sorted.length,
          itemBuilder: (_, i) {
            final p = sorted[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(child: Text('#${i + 1}')),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: Chip(label: Text('${scores[p.id] ?? 0} puan')),
              ),
            );
          },
        ),
      );
    }

    final q = _quizQuestions[qIndex];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Quiz Arena · Soru ${qIndex + 1}/${_quizQuestions.length}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: players.map((p) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Chip(label: Text('${p.name}: ${scores[p.id] ?? 0}')),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Text(
                  q.question,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ElevatedButton(
                  onPressed: alreadyAnswered
                      ? null
                      : () => widget.session.sendAction({
                            'op': 'answer',
                            'choice': i,
                          }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cardDark,
                    foregroundColor: AppTheme.textPrimary,
                    side: const BorderSide(color: AppTheme.borderDark),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(q.options[i], style: const TextStyle(fontSize: 16)),
                ),
              ),
            const Spacer(),
            Text(
              alreadyAnswered
                  ? 'Cevabın alındı! Diğer oyuncular bekleniyor (${answered.length}/${players.length})...'
                  : 'Hızlı ve doğru cevapla!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
