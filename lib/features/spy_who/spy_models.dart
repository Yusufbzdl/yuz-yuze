import 'dart:math';
import '../../core/models/player.dart';

class SpyLocation {
  final String id;
  final String name;
  final List<String> roles;

  const SpyLocation({
    required this.id,
    required this.name,
    required this.roles,
  });
}

class SpyAssignment {
  final Player player;
  final bool isSpy;
  final SpyLocation location;
  final String? role;

  const SpyAssignment({
    required this.player,
    required this.isSpy,
    required this.location,
    this.role,
  });
}

List<SpyAssignment> assignSpyRound({
  required List<Player> players,
  required SpyLocation location,
  required int spyCount,
  Random? rng,
}) {
  final random = rng ?? Random();
  final indices = List<int>.generate(players.length, (i) => i)..shuffle(random);
  final spyIndices = indices.take(spyCount.clamp(1, players.length - 1)).toSet();

  final roles = List<String>.from(location.roles)..shuffle(random);
  var roleCursor = 0;

  return [
    for (var i = 0; i < players.length; i++)
      SpyAssignment(
        player: players[i],
        isSpy: spyIndices.contains(i),
        location: location,
        role: spyIndices.contains(i)
            ? null
            : roles[(roleCursor++) % roles.length],
      ),
  ];
}

const List<SpyLocation> defaultSpyLocations = [
  SpyLocation(
    id: 'spy_loc_cafe',
    name: 'Kafe',
    roles: ['Barista', 'Kasiyer', 'Sürekli Müşteri', 'Öğrenci', 'Garson', 'Yazar'],
  ),
  SpyLocation(
    id: 'spy_loc_hospital',
    name: 'Hastane',
    roles: ['Doktor', 'Hemşire', 'Hasta', 'Cerrah', 'Stajyer', 'Ziyaretçi'],
  ),
  SpyLocation(
    id: 'spy_loc_airport',
    name: 'Havalimanı',
    roles: ['Pilot', 'Kabin Memuru', 'Güvenlik', 'Yolcu', 'Gümrük Memuru', 'Bagaj Görevlisi'],
  ),
  SpyLocation(
    id: 'spy_loc_camp',
    name: 'Kamp Alanı',
    roles: ['Doğa Rehberi', 'Aşçı', 'Fotoğrafçı', 'Acemi Kampçı', 'İzci', 'Müzisyen'],
  ),
  SpyLocation(
    id: 'spy_loc_cinema',
    name: 'Sinema Salonu',
    roles: ['Mısır Satıcısı', 'Biletçi', 'Yönetmen', 'Eleştirmen', 'Seyirci', 'Projeksiyoncu'],
  ),
  SpyLocation(
    id: 'spy_loc_school',
    name: 'Üniversite Kampüsü',
    roles: ['Profesör', 'Kütüphaneci', 'Öğrenci', 'Dekan', 'Kantin Görevlisi', 'Asistan'],
  ),
  SpyLocation(
    id: 'spy_loc_train',
    name: 'Tren İstasyonu',
    roles: ['Makinist', 'Kondüktör', 'Yolcu', 'Bilet Gişesi', 'Büfeci', 'Güvenlik'],
  ),
  SpyLocation(
    id: 'spy_loc_beach',
    name: 'Plaj',
    roles: ['Cankurtaran', 'Sörfçü', 'Dondurmacı', 'Turist', 'Güneşlenen', 'Voleybolcu'],
  ),
  SpyLocation(
    id: 'spy_loc_restaurant',
    name: 'Lüks Restoran',
    roles: ['Baş Şef', 'Garson', 'Gurme', 'Müşteri', 'Komi', 'Mekan Sahibi'],
  ),
  SpyLocation(
    id: 'spy_loc_bank',
    name: 'Banka Şubesi',
    roles: ['Müdür', 'Gişe Görevlisi', 'Güvenlik', 'Müşteri', 'Kredi Uzmanı', 'Müfettiş'],
  ),
  SpyLocation(
    id: 'spy_loc_ship',
    name: 'Yolcu Gemisi',
    roles: ['Kaptan', 'Miço', 'Turist', 'Barmen', 'Animatör', 'Doktor'],
  ),
  SpyLocation(
    id: 'spy_loc_space',
    name: 'Uzay İstasyonu',
    roles: ['Komutan', 'Mühendis', 'Bilim İnsanı', 'Pilot', 'Doktor', 'Uzay Turisti'],
  ),
];
