/// Tek bir oyuncuyu temsil eder.
class Player {
  final String id;
  final String name;

  const Player({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        name: json['name'] as String,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Player && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Cihazda saklanan kayıtlı arkadaş grubu.
class PlayerGroup {
  final String id;
  final String name;
  final List<Player> players;
  final DateTime updatedAt;

  const PlayerGroup({
    required this.id,
    required this.name,
    required this.players,
    required this.updatedAt,
  });

  PlayerGroup copyWith({
    String? name,
    List<Player>? players,
    DateTime? updatedAt,
  }) =>
      PlayerGroup(
        id: id,
        name: name ?? this.name,
        players: players ?? this.players,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'players': players.map((p) => p.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PlayerGroup.fromJson(Map<String, dynamic> json) => PlayerGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        players: (json['players'] as List<dynamic>)
            .map((e) => Player.fromJson(e as Map<String, dynamic>))
            .toList(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
