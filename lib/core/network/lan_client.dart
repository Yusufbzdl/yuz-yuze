import 'dart:async';
import 'dart:io';
import 'lan_protocol.dart';

/// Yerel Wi-Fi oda sunucusuna bağlanan istemci.
class LanRoomClient {
  WebSocket? _socket;
  bool _disposed = false;
  final _messageController = StreamController<LanMessage>.broadcast();
  final _disconnectController = StreamController<void>.broadcast();

  Stream<LanMessage> get onMessage => _messageController.stream;
  Stream<void> get onDisconnected => _disconnectController.stream;
  bool get isConnected => _socket?.readyState == WebSocket.open;

  Future<void> connect({
    required String hostIp,
    required int port,
    required String roomCode,
    required String playerId,
    required String playerName,
  }) async {
    final ws = await WebSocket.connect('ws://$hostIp:$port')
        .timeout(const Duration(seconds: 5));
    _socket = ws;

    ws.listen(
      (data) {
        if (data is String) {
          try {
            _messageController.add(LanMessage.decode(data));
          } catch (_) {}
        }
      },
      onDone: () {
        _socket = null;
        if (!_disposed && !_disconnectController.isClosed) {
          _disconnectController.add(null);
        }
      },
      onError: (_) {
        _socket = null;
        if (!_disposed && !_disconnectController.isClosed) {
          _disconnectController.add(null);
        }
      },
    );

    send(
      LanMessage(
        type: LanMessageType.join,
        payload: {
          'roomCode': roomCode,
          'playerId': playerId,
          'name': playerName,
        },
      ),
    );
  }

  void send(LanMessage message) {
    if (_socket != null && _socket!.readyState == WebSocket.open) {
      _socket!.add(message.encode());
    }
  }

  Future<void> disconnect() async {
    await _socket?.close();
    _socket = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _messageController.close();
    await _disconnectController.close();
  }
}
