import 'dart:async';
import 'dart:math';
import 'lan_client.dart';
import 'lan_discovery_io.dart';
import 'lan_protocol.dart';
import 'lan_server.dart';

/// Host ve Client farkını soyutlayan yerel ağ oyun oturumu.
class LanSession {
  final bool isHost;
  final LanPlayer self;
  final LanRoomServer? server;
  final LanRoomClient? client;
  final LanRoomAnnouncer? announcer;
  final String hostIp;
  final int port;
  final String roomCode;

  List<LanPlayer> _players = [];
  List<LanPlayer> get players => List.unmodifiable(_players);

  final _playersController = StreamController<List<LanPlayer>>.broadcast();
  final _startGameController = StreamController<String>.broadcast();
  final _actionController =
      StreamController<({String playerId, Map<String, dynamic> action})>.broadcast();
  final _stateController = StreamController<Map<String, dynamic>>.broadcast();
  final _errorController = StreamController<String>.broadcast();

  Stream<List<LanPlayer>> get onPlayersChanged => _playersController.stream;
  Stream<String> get onGameStarted => _startGameController.stream;
  Stream<({String playerId, Map<String, dynamic> action})> get onClientAction =>
      _actionController.stream;
  Stream<Map<String, dynamic>> get onGameState => _stateController.stream;
  Stream<String> get onError => _errorController.stream;

  LanSession._({
    required this.isHost,
    required this.self,
    required this.hostIp,
    required this.port,
    required this.roomCode,
    this.server,
    this.client,
    this.announcer,
    List<LanPlayer>? initialPlayers,
  }) : _players = initialPlayers ?? [self] {
    if (server != null) {
      server!.onPlayersChanged.listen((list) {
        _players = list;
        announcer?.updatePlayerCount(list.length);
        _playersController.add(list);
      });
      server!.onMessage.listen((event) {
        if (event.message.type == LanMessageType.gameAction) {
          _actionController.add((
            playerId: event.playerId,
            action: event.message.payload,
          ));
        }
      });
    }
    if (client != null) {
      client!.onMessage.listen((msg) {
        switch (msg.type) {
          case LanMessageType.roomState:
            final list = (msg.payload['players'] as List<dynamic>)
                .map((e) => LanPlayer.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList();
            _players = list;
            _playersController.add(list);
          case LanMessageType.startGame:
            _startGameController.add(msg.payload['gameKey'] as String);
          case LanMessageType.gameState:
            _stateController.add(msg.payload);
          case LanMessageType.error:
            _errorController.add(
              msg.payload['message'] as String? ?? 'Bağlantı hatası',
            );
        }
      });
    }
  }

  static Future<LanSession> hostRoom({required String playerName}) async {
    final code = (1000 + Random().nextInt(9000)).toString();
    final hostPlayer = LanPlayer(
      id: 'host_${DateTime.now().microsecondsSinceEpoch}',
      name: playerName.trim(),
      isHost: true,
    );
    final server = LanRoomServer(roomCode: code);
    final port = await server.start(hostPlayer: hostPlayer);
    final ips = await LanRoomServer.getLocalIpAddresses();
    final ip = ips.isNotEmpty ? ips.first : '127.0.0.1';
    final announcer = LanRoomAnnouncer();
    await announcer.start(
      roomCode: code,
      hostName: hostPlayer.name,
      serverPort: port,
    );
    return LanSession._(
      isHost: true,
      self: hostPlayer,
      hostIp: ip,
      port: port,
      roomCode: code,
      server: server,
      announcer: announcer,
      initialPlayers: server.players,
    );
  }

  static Future<LanSession> joinRoom({
    required String hostIp,
    required int port,
    required String roomCode,
    required String playerName,
  }) async {
    final self = LanPlayer(
      id: 'cli_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999)}',
      name: playerName.trim(),
    );
    final client = LanRoomClient();
    await client.connect(
      hostIp: hostIp.trim(),
      port: port,
      roomCode: roomCode.trim(),
      playerId: self.id,
      playerName: self.name,
    );
    return LanSession._(
      isHost: false,
      self: self,
      hostIp: hostIp.trim(),
      port: port,
      roomCode: roomCode.trim(),
      client: client,
    );
  }

  /// Host oyunu başlatır ve tüm oyunculara bildirir.
  void broadcastStartGame(String gameKey) {
    if (!isHost) return;
    server?.broadcast(
      LanMessage(
        type: LanMessageType.startGame,
        payload: {'gameKey': gameKey},
      ),
    );
    _startGameController.add(gameKey);
  }

  /// Host güncel oyun durumunu tüm oyunculara yayınlar (kendisi dahil).
  void broadcastGameState(Map<String, dynamic> state) {
    if (!isHost) return;
    server?.broadcast(
      LanMessage(type: LanMessageType.gameState, payload: state),
    );
    _stateController.add(state);
  }

  /// Oyuncu (host veya client) bir oyun aksiyonu gönderir.
  void sendAction(Map<String, dynamic> action) {
    if (isHost) {
      _actionController.add((playerId: self.id, action: action));
    } else {
      client?.send(
        LanMessage(type: LanMessageType.gameAction, payload: action),
      );
    }
  }

  Future<void> dispose() async {
    await announcer?.dispose();
    await server?.dispose();
    await client?.dispose();
    await _playersController.close();
    await _startGameController.close();
    await _actionController.close();
    await _stateController.close();
    await _errorController.close();
  }
}
