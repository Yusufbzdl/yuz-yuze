import 'dart:async';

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
}

class LanRoomScanner {
  Stream<List<DiscoveredRoom>> get onRoomsChanged => const Stream.empty();
  Future<void> start() async {}
  Future<void> dispose() async {}
}
