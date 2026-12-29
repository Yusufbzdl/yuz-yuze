import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/game_info.dart';
import '../../core/network/lan_discovery.dart';
import '../../core/network/lan_protocol.dart';
import '../../core/network/lan_session.dart';
import '../../core/theme/app_theme.dart';
import '../battleship/battleship_screen.dart';
import '../bluff/bluff_screen.dart';
import '../connect4/connect4_screen.dart';
import '../draw_guess/draw_guess_screen.dart';
import '../hangman/hangman_screen.dart';
import '../last_card/last_card_screen.dart';
import '../okey/okey_screen.dart';
import '../pisti/pisti_screen.dart';
import '../quiz_arena/quiz_arena_screen.dart';
import '../sos/sos_screen.dart';
import '../xox/xox_screen.dart';

/// Aynı Wi-Fi / Hotspot ağında Oda Kurma ve Odaya Katılma ekranı.
class LanLobbyScreen extends StatefulWidget {
  const LanLobbyScreen({super.key});

  @override
  State<LanLobbyScreen> createState() => _LanLobbyScreenState();
}

class _LanLobbyScreenState extends State<LanLobbyScreen> {
  final _nameCtrl = TextEditingController();
  final _ipCtrl = TextEditingController(text: '192.168.1.');
  final _portCtrl = TextEditingController(text: '4545');
  final _codeCtrl = TextEditingController();

  LanSession? _session;
  List<LanPlayer> _players = [];
  List<DiscoveredRoom> _discoveredRooms = [];
  final LanRoomScanner _scanner = LanRoomScanner();
  bool _busy = false;

  StreamSubscription<List<LanPlayer>>? _playersSub;
  StreamSubscription<List<DiscoveredRoom>>? _scanSub;
  StreamSubscription<String>? _startSub;
  StreamSubscription<String>? _errorSub;

  @override
  void initState() {
    super.initState();
    _scanSub = _scanner.onRoomsChanged.listen((rooms) {
      if (mounted) setState(() => _discoveredRooms = rooms);
    });
    _scanner.start();
  }

  @override
  void dispose() {
    _playersSub?.cancel();
    _scanSub?.cancel();
    _startSub?.cancel();
    _errorSub?.cancel();
    _scanner.dispose();
    _session?.dispose();
    _nameCtrl.dispose();
    _ipCtrl.dispose();
    _portCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _bindSession(LanSession session) {
    _session = session;
    _players = session.players;
    _playersSub = session.onPlayersChanged.listen((list) {
      if (mounted) setState(() => _players = list);
    });
    _startSub = session.onGameStarted.listen(_openLanGame);
    _errorSub = session.onError.listen((msg) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    });
  }

  void _openLanGame(String gameKey) {
    final session = _session;
    if (session == null || !mounted) return;
    final Widget screen = switch (gameKey) {
      'okey' => OkeyScreen(session: session),
      'pisti' => PistiScreen(session: session),
      'last_card' => LastCardScreen(session: session),
      'bluff' => BluffScreen(session: session),
      'xox' => XoxScreen(session: session),
      'sos' => SosScreen(session: session),
      'connect4' => Connect4Screen(session: session),
      'hangman' => HangmanScreen(session: session),
      'battleship' => BattleshipScreen(session: session),
      'draw_guess' => DrawGuessScreen(session: session),
      'quiz_arena' => QuizArenaScreen(session: session),
      _ => LastCardScreen(session: session),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _hostRoom() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showMsg('Önce kendi adını yazmalısın.');
      return;
    }
    setState(() => _busy = true);
    try {
      final session = await LanSession.hostRoom(playerName: name);
      setState(() {
        _bindSession(session);
      });
    } catch (e) {
      _showMsg('Oda kurulamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinRoom() async {
    final name = _nameCtrl.text.trim();
    final ip = _ipCtrl.text.trim();
    final port = int.tryParse(_portCtrl.text.trim()) ?? 4545;
    final code = _codeCtrl.text.trim();
    if (name.isEmpty || ip.isEmpty || code.isEmpty) {
      _showMsg('Adın, Host IP adresi ve 4 haneli oda kodunu doldur.');
      return;
    }
    setState(() => _busy = true);
    try {
      final session = await LanSession.joinRoom(
        hostIp: ip,
        port: port,
        roomCode: code,
        playerName: name,
      );
      setState(() {
        _bindSession(session);
      });
    } catch (e) {
      _showMsg('Odaya bağlanılamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Çoklu Telefon · Wi-Fi Oda',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: session == null ? _buildEntry() : _buildRoomLobby(session),
    );
  }

  Widget _buildEntry() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Senin İsmin',
            hintText: 'Örn: Yusuf',
            prefixIcon: Icon(Icons.person_rounded),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Oda Kur (Aynı Wi-Fi / Hotspot)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Telefonun yerel Wi-Fi odasını açar. Arkadaşların IP ve 4 haneli kodla katılır.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _hostRoom,
                  icon: const Icon(Icons.wifi_tethering_rounded),
                  label: const Text('Oda Kur'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Odaya Katıl',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _ipCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Host IP Adresi',
                          hintText: '192.168.1.42',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _portCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Port'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '4 Haneli Oda Kodu',
                    hintText: 'Örn: 4821',
                    prefixIcon: Icon(Icons.pin_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _joinRoom,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Odaya Katıl'),
                ),
              ],
            ),
          ),
        ),
        if (_discoveredRooms.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Aynı Wi-Fi’daki Açık Odalar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ..._discoveredRooms.map((r) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.wifi_rounded, color: AppTheme.primary),
                title: Text('${r.hostName}’ın Odası (${r.playerCount} kişi)'),
                subtitle: Text('${r.hostIp}:${r.port} · Kod: ${r.roomCode}'),
                trailing: ElevatedButton(
                  onPressed: _busy
                      ? null
                      : () {
                          _ipCtrl.text = r.hostIp;
                          _portCtrl.text = '${r.port}';
                          _codeCtrl.text = r.roomCode;
                          _joinRoom();
                        },
                  child: const Text('Katıl'),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildRoomLobby(LanSession session) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          color: AppTheme.info.withValues(alpha: 0.14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.info),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Oda Kodu: ${session.roomCode}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.info,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Bilgileri Kopyala',
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                '${session.hostIp}:${session.port} Kod: ${session.roomCode}',
                          ),
                        );
                        _showMsg('Oda bilgisi kopyalandı.');
                      },
                      icon: const Icon(Icons.copy_rounded),
                    ),
                  ],
                ),
                Text('Wi-Fi IP: ${session.hostIp}  ·  Port: ${session.port}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Odadaki Oyuncular (${_players.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _players.map((p) {
            return Chip(
              avatar: Icon(
                p.isHost ? Icons.star_rounded : Icons.person_rounded,
                size: 18,
                color: p.isHost ? AppTheme.secondary : AppTheme.primary,
              ),
              label: Text(p.name),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        if (session.isHost) ...[
          const Text(
            'Çoklu Telefon Oyununu Başlat',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...lanGames.map((game) {
            final enough = _players.length >= game.minPlayers &&
                _players.length <= game.maxPlayers;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(game.icon, color: game.accentColor, size: 30),
                title: Text(
                  game.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${game.subtitle} · ${game.minPlayers}–${game.maxPlayers} kişi',
                ),
                trailing: ElevatedButton(
                  onPressed: enough
                      ? () => session.broadcastStartGame(game.key)
                      : null,
                  child: const Text('Başlat'),
                ),
              ),
            );
          }),
        ] else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: const Text(
                'Oda sahibinin oyunu başlatması bekleniyor...',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ),
      ],
    );
  }
}
