import 'dart:async';
import 'dart:io';
import 'lan_protocol.dart';

/// Aynı Wi-Fi / Hotspot ağındaki cihazları birleştiren yerel WebSocket oda sunucusu.
class LanRoomServer {
  HttpServer? _server;
  final Map<String, WebSocket> _sockets = {};
  final List<LanPlayer> _players = [];
  final String roomCode;

  final _roomUpdatesController = StreamController<List<LanPlayer>>.broadcast();
  final _incomingController =
      StreamController<({String playerId, LanMessage message})>.broadcast();

  Stream<List<LanPlayer>> get onPlayersChanged => _roomUpdatesController.stream;
  Stream<({String playerId, LanMessage message})> get onMessage =>
      _incomingController.stream;

  List<LanPlayer> get players => List.unmodifiable(_players);
  int get port => _server?.port ?? 0;
  bool get isRunning => _server != null;

  LanRoomServer({required this.roomCode});

  /// Sunucuyu başlatır; host oyuncuyu otomatik olarak odaya ekler.
  Future<int> start({
    required LanPlayer hostPlayer,
    int preferredPort = 4545,
  }) async {
    _players.clear();
    _players.add(hostPlayer.copyWith(isHost: true, connected: true));

    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, preferredPort);
    } catch (_) {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }

    _server!.listen((HttpRequest request) async {
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        final ws = await WebSocketTransformer.upgrade(request);
        _handleClient(ws);
      } else {
        request.response
          ..statusCode = HttpStatus.ok
          ..write('Yuz Yuze LAN Oda Sunucusu ($roomCode)')
          ..close();
      }
    });

    _roomUpdatesController.add(players);
    return _server!.port;
  }

  /// Cihazın yerel ağ IPv4 adreslerini döndürür.
  static Future<List<String>> getLocalIpAddresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final ips = <String>[];
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            ips.add(addr.address);
          }
        }
      }
      return ips;
    } catch (_) {
      return [];
    }
  }

  void _handleClient(WebSocket ws) {
    String? boundPlayerId;

    ws.listen(
      (data) {
        if (data is! String) return;
        try {
          final msg = LanMessage.decode(data);
          if (msg.type == LanMessageType.join) {
            final code = (msg.payload['roomCode'] as String? ?? '').trim();
            if (code != roomCode) {
              ws.add(
                const LanMessage(
                  type: LanMessageType.error,
                  payload: {'message': 'Oda kodu hatalı.'},
                ).encode(),
              );
              return;
            }
            final playerId = msg.payload['playerId'] as String;
            final playerName = (msg.payload['name'] as String).trim();
            boundPlayerId = playerId;
            _sockets[playerId] = ws;

            final idx = _players.indexWhere((p) => p.id == playerId);
            if (idx >= 0) {
              _players[idx] = _players[idx].copyWith(connected: true);
            } else {
              _players.add(LanPlayer(id: playerId, name: playerName));
            }
            _broadcastRoomState();
            return;
          }

          if (boundPlayerId != null) {
            _incomingController.add((playerId: boundPlayerId!, message: msg));
          }
        } catch (_) {}
      },
      onDone: () {
        if (boundPlayerId != null) {
          _sockets.remove(boundPlayerId);
          final idx = _players.indexWhere((p) => p.id == boundPlayerId);
          if (idx >= 0) {
            _players[idx] = _players[idx].copyWith(connected: false);
            _broadcastRoomState();
          }
        }
      },
      onError: (_) {},
    );
  }

  void _broadcastRoomState() {
    _roomUpdatesController.add(players);
    broadcast(
      LanMessage(
        type: LanMessageType.roomState,
        payload: {
          'roomCode': roomCode,
          'players': _players.map((p) => p.toJson()).toList(),
        },
      ),
    );
  }

  void broadcast(LanMessage message) {
    final encoded = message.encode();
    for (final ws in _sockets.values) {
      if (ws.readyState == WebSocket.open) {
        ws.add(encoded);
      }
    }
  }

  void sendTo(String playerId, LanMessage message) {
    final ws = _sockets[playerId];
    if (ws != null && ws.readyState == WebSocket.open) {
      ws.add(message.encode());
    }
  }

  Future<void> stop() async {
    final sockets = _sockets.values.toList();
    _sockets.clear();
    for (final ws in sockets) {
      await ws.close();
    }
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> dispose() async {
    await stop();
    await _roomUpdatesController.close();
    await _incomingController.close();
  }
}
