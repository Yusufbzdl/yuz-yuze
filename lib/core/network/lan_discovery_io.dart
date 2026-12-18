import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DiscoveredRoom {
  final String hostIp;
  final int port;
  final String roomCode;
  final String hostName;
  final int playerCount;
  final DateTime lastSeen;

  const DiscoveredRoom({
    required this.hostIp,
    required this.port,
    required this.roomCode,
    required this.hostName,
    required this.playerCount,
    required this.lastSeen,
  });

  String get uniqueKey => '$hostIp:$port:$roomCode';
}

/// Host cihazının açık odayı aynı Wi-Fi ağında UDP broadcast ile duyurmasını sağlar.
class LanRoomAnnouncer {
  static const int discoveryPort = 4546;

  RawDatagramSocket? _socket;
  Timer? _timer;
  int _playerCount = 1;

  void updatePlayerCount(int count) {
    _playerCount = count;
  }

  Future<void> start({
    required String roomCode,
    required String hostName,
    required int serverPort,
  }) async {
    try {
      _socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      _socket!.broadcastEnabled = true;

      void sendBeacon() {
        final payload = jsonEncode({
          'type': 'yuzyuze_room',
          'roomCode': roomCode,
          'hostName': hostName,
          'port': serverPort,
          'playerCount': _playerCount,
        });
        _socket?.send(
          utf8.encode(payload),
          InternetAddress('255.255.255.255'),
          discoveryPort,
        );
      }

      sendBeacon();
      _timer = Timer.periodic(
        const Duration(milliseconds: 1500),
        (_) => sendBeacon(),
      );
    } catch (_) {
      // Broadcast izni/ağ kısıtı varsa sessizce manuel IP ile devam edilir.
    }
  }

  Future<void> dispose() async {
    _timer?.cancel();
    _socket?.close();
    _socket = null;
  }
}

/// Aynı Wi-Fi ağındaki açık Yüz Yüze odalarını otomatik tarar.
class LanRoomScanner {
  RawDatagramSocket? _socket;
  Timer? _cleanupTimer;
  final Map<String, DiscoveredRoom> _rooms = {};
  final _roomsController = StreamController<List<DiscoveredRoom>>.broadcast();

  Stream<List<DiscoveredRoom>> get onRoomsChanged => _roomsController.stream;

  Future<void> start() async {
    try {
      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanRoomAnnouncer.discoveryPort,
        reuseAddress: true,
      );
      _socket!.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = _socket?.receive();
          if (dg == null) return;
          try {
            final map =
                jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
            if (map['type'] != 'yuzyuze_room') return;
            final room = DiscoveredRoom(
              hostIp: dg.address.address,
              port: map['port'] as int,
              roomCode: map['roomCode'] as String,
              hostName: map['hostName'] as String,
              playerCount: map['playerCount'] as int? ?? 1,
              lastSeen: DateTime.now(),
            );
            _rooms[room.uniqueKey] = room;
            _emit();
          } catch (_) {}
        }
      });

      _cleanupTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        final now = DateTime.now();
        _rooms.removeWhere(
          (_, r) => now.difference(r.lastSeen).inSeconds > 5,
        );
        _emit();
      });
    } catch (_) {
      // Port başka bir işlemce tutuluyorsa manuel IP girişi kullanılabilir.
    }
  }

  void _emit() {
    if (!_roomsController.isClosed) {
      _roomsController.add(_rooms.values.toList());
    }
  }

  Future<void> dispose() async {
    _cleanupTimer?.cancel();
    _socket?.close();
    _socket = null;
    await _roomsController.close();
  }
}
