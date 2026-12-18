import 'dart:convert';

/// Çoklu telefon yerel oda (LAN) mesaj tipleri.
class LanMessageType {
  static const join = 'join';
  static const roomState = 'room_state';
  static const startGame = 'start_game';
  static const gameAction = 'game_action';
  static const gameState = 'game_state';
  static const leave = 'leave';
  static const error = 'error';
}

class LanPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool connected;

  const LanPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.connected = true,
  });

  LanPlayer copyWith({bool? connected, bool? isHost}) => LanPlayer(
        id: id,
        name: name,
        isHost: isHost ?? this.isHost,
        connected: connected ?? this.connected,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'connected': connected,
      };

  factory LanPlayer.fromJson(Map<String, dynamic> json) => LanPlayer(
        id: json['id'] as String,
        name: json['name'] as String,
        isHost: json['isHost'] as bool? ?? false,
        connected: json['connected'] as bool? ?? true,
      );
}

class LanMessage {
  final String type;
  final Map<String, dynamic> payload;

  const LanMessage({required this.type, this.payload = const {}});

  String encode() => jsonEncode({'type': type, 'payload': payload});

  factory LanMessage.decode(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return LanMessage(
      type: map['type'] as String,
      payload: Map<String, dynamic>.from(
        (map['payload'] as Map?) ?? const {},
      ),
    );
  }
}
