import 'package:flutter/material.dart';

enum GameDuration {
  short('5 dk'),
  medium('15 dk'),
  long('Uzun');

  final String label;
  const GameDuration(this.label);
}

enum GameEnergy {
  calm('Sakin'),
  lively('Hareketli'),
  chaos('Kaos');

  final String label;
  const GameEnergy(this.label);
}

enum GameType {
  truthOrDare,
  vampireVillager,
  spyWho,
  taboo,
  foreheadGuess,
  mostLikely,
  charades,
  wordChain,
  closestGuess,
}

enum LanGameType {
  okey,
  lastCard,
  bluff,
  drawGuess,
  quizArena,
}

/// Tek telefon oyun seçici hub'ında gösterilen oyun kartı bilgisi.
class GameInfo {
  final GameType type;
  final String title;
  final String subtitle;
  final String description;
  final int minPlayers;
  final int maxPlayers;
  final GameDuration duration;
  final GameEnergy energy;
  final IconData icon;
  final Color accentColor;
  final String modeTag;

  const GameInfo({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.minPlayers,
    required this.maxPlayers,
    required this.duration,
    required this.energy,
    required this.icon,
    required this.accentColor,
    required this.modeTag,
  });

  bool supportsPlayerCount(int count) =>
      count >= minPlayers && count <= maxPlayers;
}

/// Çoklu telefon (Yerel Wi-Fi / LAN) oyun bilgisi.
class LanGameInfo {
  final LanGameType type;
  final String key;
  final String title;
  final String subtitle;
  final String description;
  final int minPlayers;
  final int maxPlayers;
  final IconData icon;
  final Color accentColor;

  const LanGameInfo({
    required this.type,
    required this.key,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.minPlayers,
    required this.maxPlayers,
    required this.icon,
    required this.accentColor,
  });
}

/// Tek telefon (Pass & Play) tüm yüz yüze oyunlar.
const List<GameInfo> mvpGames = [
  GameInfo(
    type: GameType.truthOrDare,
    title: 'Doğruluk mu Cesaretlik mi',
    subtitle: 'Klasik parti & sohbet oyunu',
    description:
        'Adil sıra algoritması, 5 farklı kategori, kendi kartını ekleme ve pas cezası ile masayı hareketlendir.',
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.lively,
    icon: Icons.local_fire_department_rounded,
    accentColor: Color(0xFFF59E0B),
    modeTag: 'Tek Telefon · 2+ kişi',
  ),
  GameInfo(
    type: GameType.vampireVillager,
    title: 'Vampir Köylü',
    subtitle: 'Anlatıcısız / Moderatörsüz Mod',
    description:
        'Hakem gerekmez! Otomatik gece/gündüz döngüsü, dengeli rol havuzu ve gizli rol kartlarıyla sosyal çıkarım.',
    minPlayers: 4,
    maxPlayers: 16,
    duration: GameDuration.long,
    energy: GameEnergy.chaos,
    icon: Icons.nights_stay_rounded,
    accentColor: Color(0xFF8B5CF6),
    modeTag: 'Tek Telefon · 4–16 kişi',
  ),
  GameInfo(
    type: GameType.spyWho,
    title: 'Casus Kim?',
    subtitle: 'Spyfall tarzı gizli mekan oyunu',
    description:
        'Herkese aynı mekan ve rol verilir, yalnızca casusa verilmez. Sorularla casusu yakala!',
    minPlayers: 3,
    maxPlayers: 12,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.search_rounded,
    accentColor: Color(0xFF3B82F6),
    modeTag: 'Tek Telefon · 3–12 kişi',
  ),
  GameInfo(
    type: GameType.taboo,
    title: 'Yasaklı Kelime (Tabu)',
    subtitle: 'Takımlı hızlı anlatım',
    description:
        'Ana kelimeyi yasaklı kelimeleri kullanmadan süre bitmeden takımına anlat!',
    minPlayers: 4,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.chaos,
    icon: Icons.block_rounded,
    accentColor: Color(0xFFEF4444),
    modeTag: 'Tek Telefon · 4+ kişi (Takımlı)',
  ),
  GameInfo(
    type: GameType.foreheadGuess,
    title: 'Ben Kimim? (Alına Koyma)',
    subtitle: 'Alına tutup tahmin etme',
    description:
        'Telefonu alnına koy, arkadaşlarının ipuçlarıyla süre dolmadan olabildiğince çok kelime bil.',
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.lively,
    icon: Icons.face_retouching_natural_rounded,
    accentColor: Color(0xFF10B981),
    modeTag: 'Tek Telefon · 2+ kişi',
  ),
  GameInfo(
    type: GameType.mostLikely,
    title: 'En Çok Kim?',
    subtitle: 'Gizli grup oylaması',
    description:
        '"Bu grupta en çok kim..." sorularında herkes gizlice oy verir, sonuçlar masada açılır.',
    minPlayers: 3,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.how_to_vote_rounded,
    accentColor: Color(0xFFEC4899),
    modeTag: 'Tek Telefon · 3+ kişi',
  ),
  GameInfo(
    type: GameType.charades,
    title: 'Sessiz Sinema',
    subtitle: 'Takımlı mimik & vücut dili',
    description:
        'Konuşmadan sadece mimiklerle film, dizi veya atasözünü takımına 60 saniyede anlat!',
    minPlayers: 4,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.chaos,
    icon: Icons.movie_filter_rounded,
    accentColor: Color(0xFFF97316),
    modeTag: 'Tek Telefon · 4+ kişi (Takımlı)',
  ),
  GameInfo(
    type: GameType.wordChain,
    title: 'Kelime Zinciri',
    subtitle: 'Son harften türet · 10 sn refleks',
    description:
        'Önceki kelimenin son harfiyle 10 saniye içinde yeni kelime bul; süreyi kaçıran elenir!',
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.lively,
    icon: Icons.link_rounded,
    accentColor: Color(0xFF14B8A6),
    modeTag: 'Tek Telefon · 2+ kişi',
  ),
  GameInfo(
    type: GameType.closestGuess,
    title: 'Kim Daha Yakın?',
    subtitle: 'Sayısal tahmin yarışması',
    description:
        'İlginç sayısal sorulara gizlice tahmin gir, gerçek cevaba en yakın olan puanları toplasın.',
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.straighten_rounded,
    accentColor: Color(0xFF06B6D4),
    modeTag: 'Tek Telefon · 2+ kişi',
  ),
];

/// Çoklu telefon (Aynı Wi-Fi / Yerel Oda) oyunları.
const List<LanGameInfo> lanGames = [
  LanGameInfo(
    type: LanGameType.okey,
    key: 'okey',
    title: 'Okey (4 Kişilik)',
    subtitle: '106 taş · Gerçek zamanlı ıstaka',
    description:
        'Aynı Wi-Fi odasında 4 kişi gerçek zamanlı taş çeker, ıstakasını dizer, taş atar ve elini açar.',
    minPlayers: 2,
    maxPlayers: 4,
    icon: Icons.grid_on_rounded,
    accentColor: Color(0xFF10B981),
  ),
  LanGameInfo(
    type: LanGameType.lastCard,
    key: 'last_card',
    title: 'Son Kart (Renk Çarpışması)',
    subtitle: 'UNO benzeri çoklu telefon kart oyunu',
    description:
        'Herkesin eli kendi telefonunda! Renk/sayı eşleştir, +2 / +4 / Yön Değiştir ile rakipleri zorla.',
    minPlayers: 2,
    maxPlayers: 8,
    icon: Icons.style_rounded,
    accentColor: Color(0xFFF59E0B),
  ),
  LanGameInfo(
    type: LanGameType.bluff,
    key: 'bluff',
    title: 'Bluff (Yalan Söyle)',
    subtitle: '52’lik deste · İtiraz ve blöf oyunu',
    description:
        'Kapalı kart at, sayı iddia et! Rakiplerin blöfünü yakala veya kendi elini ilk sen bitir.',
    minPlayers: 2,
    maxPlayers: 8,
    icon: Icons.theater_comedy_rounded,
    accentColor: Color(0xFF8B5CF6),
  ),
  LanGameInfo(
    type: LanGameType.drawGuess,
    key: 'draw_guess',
    title: 'Çiz & Tahmin Et',
    subtitle: 'Eşzamanlı çizim ve tahmin',
    description:
        'Çizen kendi telefonunda çizer, masadaki herkes kendi ekranından anlık tahmin gönderir.',
    minPlayers: 2,
    maxPlayers: 10,
    icon: Icons.brush_rounded,
    accentColor: Color(0xFF3B82F6),
  ),
  LanGameInfo(
    type: LanGameType.quizArena,
    key: 'quiz_arena',
    title: 'Quiz Arena',
    subtitle: 'Eşzamanlı hızlı bilgi yarışması',
    description:
        'Tüm telefonlara aynı anda soru gelir; en hızlı ve doğru bilen en yüksek puanı kapar!',
    minPlayers: 2,
    maxPlayers: 12,
    icon: Icons.bolt_rounded,
    accentColor: Color(0xFFEC4899),
  ),
];
