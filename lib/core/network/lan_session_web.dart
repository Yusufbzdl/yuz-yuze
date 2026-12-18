import 'dart:async';
import 'lan_protocol.dart';

class LanSession {
  final bool isHost = false;
  final LanPlayer self = const LanPlayer(id: 'web', name: 'Web');
  final String hostIp = '0.0.0.0';
  final int port = 0;
  final String roomCode = '0000';

  List<LanPlayer> get players => const [];
  Stream<List<LanPlayer>> get onPlayersChanged => const Stream.empty();
  Stream<String> get onGameStarted => const Stream.empty();
  Stream<({String playerId, Map<String, dynamic> action})> get onClientAction =>
      const Stream.empty();
  Stream<Map<String, dynamic>> get onGameState => const Stream.empty();
  Stream<String> get onError => const Stream.empty();

  static Future<LanSession> hostRoom({required String playerName}) {
    throw UnsupportedError(
      'Yerel Wi-Fi oda sunucusu Android/iOS veya masaüstü uygulamasında çalışır.',
    );
  }

  static Future<LanSession> joinRoom({
    required String hostIp,
    required int port,
    required String roomCode,
    required String playerName,
  }) {
    throw UnsupportedError(
      'Yerel Wi-Fi odaya katılma Android/iOS veya masaüstü uygulamasında çalışır.',
    );
  }

  void broadcastStartGame(String gameKey) {}
  void broadcastGameState(Map<String, dynamic> state) {}
  void sendAction(Map<String, dynamic> action) {}
  Future<void> dispose() async {}
}
