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

enum GameCategory {
  socialDeduction('Sosyal Çıkarım'),
  classicBoard('Klasik & Masa'),
  partyWord('Parti & Kelime'),
  triviaGuess('Bilgi & Tahmin');

  final String label;
  const GameCategory(this.label);
}

enum GameType {
  truthOrDare,
  vampireVillager,
  oneNight,
  avalon,
  spyWho,
  codenames,
  wavelength,
  xox,
  sos,
  connect4,
  hangman,
  bombPass,
  twentyQuestions,
  taboo,
  foreheadGuess,
  mostLikely,
  charades,
  wordChain,
  closestGuess,
  celebrityGuess,
}

enum LanGameType {
  okey,
  pisti,
  lastCard,
  bluff,
  xox,
  sos,
  connect4,
  hangman,
  battleship,
  drawGuess,
  quizArena,
}

/// Tek telefon oyun seçici hub'ında gösterilen oyun kartı bilgisi.
class GameInfo {
  final GameType type;
  final String title;
  final String subtitle;
  final String description;
  final GameCategory category;
  final int minPlayers;
  final int maxPlayers;
  final GameDuration duration;
  final GameEnergy energy;
  final IconData icon;
  final Color accentColor;
  final String modeTag;
  final String coverImageUrl;
  final bool supportsSolo;

  const GameInfo({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.category,
    required this.minPlayers,
    required this.maxPlayers,
    required this.duration,
    required this.energy,
    required this.icon,
    required this.accentColor,
    required this.modeTag,
    required this.coverImageUrl,
    this.supportsSolo = false,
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
  final String coverImageUrl;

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
    required this.coverImageUrl,
  });
}

/// Tek telefon (Pass & Play) — 12 Yüz Yüze Oyun.
const List<GameInfo> mvpGames = [
  GameInfo(
    type: GameType.vampireVillager,
    title: 'Vampir Köylü',
    subtitle: 'Anlatıcısız / Moderatörsüz Mod',
    description:
        'Hakem gerekmez! Otomatik gece/gündüz döngüsü, dengeli rol havuzu ve gizli rol kartlarıyla sosyal çıkarım.',
    category: GameCategory.socialDeduction,
    minPlayers: 4,
    maxPlayers: 16,
    duration: GameDuration.long,
    energy: GameEnergy.chaos,
    icon: Icons.nights_stay_rounded,
    accentColor: Color(0xFF8B5CF6),
    modeTag: 'Tek Telefon · 4–16 kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1509248961158-e54f6934749c?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.oneNight,
    title: 'Bir Gece Kurt Adam',
    subtitle: 'Elenmesiz 5 dakikalık Vampir türevi',
    description:
        'Tek gece, tek oylama! Kâhin, Hırsız ve Baş Belası gece kartları değiştirir; kimse oyundan elenip beklemez.',
    category: GameCategory.socialDeduction,
    minPlayers: 4,
    maxPlayers: 12,
    duration: GameDuration.short,
    energy: GameEnergy.chaos,
    icon: Icons.pets_rounded,
    accentColor: Color(0xFFEF4444),
    modeTag: 'Tek Telefon · 4–12 kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.avalon,
    title: 'Avalon: Şövalyeler & Hainler',
    subtitle: 'Görev & sadakat tabanlı sosyal blöf',
    description:
        'Elenme yok! Takımlar gizli görevlere çıkar, hainler sabote eder. Son anda Suikastçı Merlin’i bulabilir!',
    category: GameCategory.socialDeduction,
    minPlayers: 5,
    maxPlayers: 10,
    duration: GameDuration.long,
    energy: GameEnergy.lively,
    icon: Icons.shield_rounded,
    accentColor: Color(0xFF3B82F6),
    modeTag: 'Tek Telefon · 5–10 kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1519074069444-1ba4fff66d16?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.spyWho,
    title: 'Casus Kim?',
    subtitle: 'Spyfall tarzı gizli mekan oyunu',
    description:
        'Herkese aynı mekan ve rol verilir, yalnızca casusa verilmez. Sorularla casusu yakala!',
    category: GameCategory.socialDeduction,
    minPlayers: 3,
    maxPlayers: 12,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.search_rounded,
    accentColor: Color(0xFF06B6D4),
    modeTag: 'Tek Telefon · 3–12 kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.truthOrDare,
    title: 'Doğruluk mu Cesaretlik mi',
    subtitle: 'Klasik parti & sohbet oyunu',
    description:
        'Adil sıra algoritması, 5 farklı kategori, kendi kartını ekleme ve pas cezası ile masayı hareketlendir.',
    category: GameCategory.partyWord,
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.lively,
    icon: Icons.local_fire_department_rounded,
    accentColor: Color(0xFFF59E0B),
    modeTag: 'Tek Telefon · 2+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1511632765486-a01980e01a18?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.celebrityGuess,
    title: 'Ünlü Kim?',
    subtitle: 'Fotoğraflı ünlü & karakter tahmini',
    description:
        'Gerçek ünlü ve tarihi kişiliklerin fotoğrafları ve Wikipedia ipuçlarıyla kim olduğunu ilk sen bil!',
    category: GameCategory.triviaGuess,
    minPlayers: 1,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.lively,
    icon: Icons.auto_awesome_rounded,
    accentColor: Color(0xFFEC4899),
    modeTag: 'Tek Kişi / Grup · 1+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?auto=format&fit=crop&w=800&q=70',
    supportsSolo: true,
  ),
  GameInfo(
    type: GameType.taboo,
    title: 'Yasaklı Kelime (Tabu)',
    subtitle: 'Takımlı hızlı anlatım',
    description:
        'Ana kelimeyi yasaklı kelimeleri kullanmadan süre bitmeden takımına anlat!',
    category: GameCategory.partyWord,
    minPlayers: 4,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.chaos,
    icon: Icons.block_rounded,
    accentColor: Color(0xFFEF4444),
    modeTag: 'Tek Telefon · 4+ kişi (Takımlı)',
    coverImageUrl:
        'https://images.unsplash.com/photo-1543269865-cbf427effbad?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.charades,
    title: 'Sessiz Sinema',
    subtitle: 'Takımlı mimik & vücut dili',
    description:
        'Konuşmadan sadece mimiklerle film, dizi veya atasözünü takımına 60 saniyede anlat!',
    category: GameCategory.partyWord,
    minPlayers: 4,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.chaos,
    icon: Icons.movie_filter_rounded,
    accentColor: Color(0xFFF97316),
    modeTag: 'Tek Telefon · 4+ kişi (Takımlı)',
    coverImageUrl:
        'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.foreheadGuess,
    title: 'Ben Kimim? (Alına Koyma)',
    subtitle: 'Alına tutup tahmin etme',
    description:
        'Telefonu alnına koy, arkadaşlarının ipuçlarıyla süre dolmadan olabildiğince çok kelime bil.',
    category: GameCategory.partyWord,
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.lively,
    icon: Icons.face_retouching_natural_rounded,
    accentColor: Color(0xFF10B981),
    modeTag: 'Tek Telefon · 2+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.mostLikely,
    title: 'En Çok Kim?',
    subtitle: 'Gizli grup oylaması',
    description:
        '"Bu grupta en çok kim..." sorularında herkes gizlice oy verir, sonuçlar masada açılır.',
    category: GameCategory.partyWord,
    minPlayers: 3,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.how_to_vote_rounded,
    accentColor: Color(0xFFEC4899),
    modeTag: 'Tek Telefon · 3+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1528605248644-14dd04022da1?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.wordChain,
    title: 'Kelime Zinciri',
    subtitle: 'Son harften türet · 10 sn refleks',
    description:
        'Önceki kelimenin son harfiyle 10 saniye içinde yeni kelime bul; süreyi kaçıran elenir!',
    category: GameCategory.partyWord,
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.lively,
    icon: Icons.link_rounded,
    accentColor: Color(0xFF14B8A6),
    modeTag: 'Tek Telefon · 2+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1456513080510-7bf3a84b82f8?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.closestGuess,
    title: 'Kim Daha Yakın?',
    subtitle: 'Sayısal tahmin yarışması',
    description:
        'İlginç sayısal sorulara gizlice tahmin gir, gerçek cevaba en yakın olan puanları toplasın.',
    category: GameCategory.triviaGuess,
    minPlayers: 1,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.straighten_rounded,
    accentColor: Color(0xFF06B6D4),
    modeTag: 'Tek Kişi / Grup · 1+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1509228468518-180dd4864904?auto=format&fit=crop&w=800&q=70',
    supportsSolo: true,
  ),
  GameInfo(
    type: GameType.xox,
    title: 'XOX (Tic-Tac-Toe)',
    subtitle: '3×3 & 4×4 · Bot veya 2 Kişi',
    description:
        'Klasik XOX! İster yanındaki arkadaşınla, ister akıllı Bot’a karşı tek başına oyna.',
    category: GameCategory.classicBoard,
    minPlayers: 1,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.close_rounded,
    accentColor: Color(0xFF10B981),
    modeTag: 'Solo (Bot) / 2 Kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1611996575749-79a3a250f948?auto=format&fit=crop&w=800&q=70',
    supportsSolo: true,
  ),
  GameInfo(
    type: GameType.sos,
    title: 'SOS',
    subtitle: '5×5, 6×6, 7×7 strateji tahtası',
    description:
        'Her tur S veya O koy; S-O-S üçlüsü yapan +1 puan alır ve tekrar oynama hakkı kazanır!',
    category: GameCategory.classicBoard,
    minPlayers: 1,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.lively,
    icon: Icons.grid_3x3_rounded,
    accentColor: Color(0xFFF59E0B),
    modeTag: 'Solo (Bot) / 2 Kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1522069213448-443a614da9b6?auto=format&fit=crop&w=800&q=70',
    supportsSolo: true,
  ),
  GameInfo(
    type: GameType.bombPass,
    title: 'Bom! (Sıcak Patates)',
    subtitle: 'Rastgele patlayan kelime bombası',
    description:
        'Verilen harf ve kategoriden kelime söyleyip telefonu pasla. Bomba elinde patlayan kaybeder!',
    category: GameCategory.partyWord,
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.chaos,
    icon: Icons.bolt_rounded,
    accentColor: Color(0xFFEF4444),
    modeTag: 'Tek Telefon · 2+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1513151233558-d860c5398176?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.twentyQuestions,
    title: '20 Soru (Evet / Hayır)',
    subtitle: '20 soruda gizli kelimeyi bul',
    description:
        'Bir kişi gizli kelimeyi tutar, grup yalnızca Evet/Hayır soruları sorarak 20 hakta tahmin eder.',
    category: GameCategory.triviaGuess,
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.help_outline_rounded,
    accentColor: Color(0xFF8B5CF6),
    modeTag: 'Tek Telefon · 2+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.codenames,
    title: 'Kod Adları (5×5)',
    subtitle: 'Takımlı ajan & çağrışım oyunu',
    description:
        'Kaptanlar gizli renk haritasına bakıp tek kelimelik ipucu verir; suikastçıya basan kaybeder!',
    category: GameCategory.socialDeduction,
    minPlayers: 4,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.lively,
    icon: Icons.grid_view_rounded,
    accentColor: Color(0xFFEF4444),
    modeTag: 'Tek Telefon · 4+ kişi (Takımlı)',
    coverImageUrl:
        'https://images.unsplash.com/photo-1506784983877-45594efa4cbe?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.wavelength,
    title: 'Dalga Boyu (Wavelength)',
    subtitle: 'Telepati & spektrum tahmini',
    description:
        'Medyum gizli hedef noktayı görür ve ipucu verir; grup iki uç arasında doğru noktayı bulur!',
    category: GameCategory.partyWord,
    minPlayers: 2,
    maxPlayers: 20,
    duration: GameDuration.medium,
    energy: GameEnergy.calm,
    icon: Icons.graphic_eq_rounded,
    accentColor: Color(0xFF8B5CF6),
    modeTag: 'Tek Telefon · 2+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=70',
  ),
  GameInfo(
    type: GameType.connect4,
    title: '4’lü Sıra (Connect 4)',
    subtitle: '7×6 dikey strateji · Bot / 2 Kişi',
    description:
        'Taşları sütunlara bırak, yatay, dikey veya çapraz 4’lü sırayı ilk sen tamamla!',
    category: GameCategory.classicBoard,
    minPlayers: 1,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.view_column_rounded,
    accentColor: Color(0xFF3B82F6),
    modeTag: 'Solo (Bot) / 2 Kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1553481187-be93c21490a9?auto=format&fit=crop&w=800&q=70',
    supportsSolo: true,
  ),
  GameInfo(
    type: GameType.hangman,
    title: 'Adam Asmaca',
    subtitle: 'Türkçe harf tahmin klasiği',
    description:
        '6 hata hakkı dolmadan gizli Türkçe kelimeyi harf harf tahmin et!',
    category: GameCategory.partyWord,
    minPlayers: 1,
    maxPlayers: 20,
    duration: GameDuration.short,
    energy: GameEnergy.calm,
    icon: Icons.spellcheck_rounded,
    accentColor: Color(0xFF14B8A6),
    modeTag: 'Tek Kişi / Grup · 1+ kişi',
    coverImageUrl:
        'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=800&q=70',
    supportsSolo: true,
  ),
];

/// Çoklu telefon (Aynı Wi-Fi / Yerel Oda) — 5 Oyun.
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
    coverImageUrl:
        'https://images.unsplash.com/photo-1610890716171-6b1bb98ffd09?auto=format&fit=crop&w=800&q=70',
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
    coverImageUrl:
        'https://images.unsplash.com/photo-1511193311914-0346f16efe90?auto=format&fit=crop&w=800&q=70',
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
    coverImageUrl:
        'https://images.unsplash.com/photo-1541278107931-e006523892df?auto=format&fit=crop&w=800&q=70',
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
    coverImageUrl:
        'https://images.unsplash.com/photo-1513364776144-60967b0f800f?auto=format&fit=crop&w=800&q=70',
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
    coverImageUrl:
        'https://images.unsplash.com/photo-1606326608606-aa0b62935f2b?auto=format&fit=crop&w=800&q=70',
  ),
  LanGameInfo(
    type: LanGameType.xox,
    key: 'xox',
    title: 'XOX (Online)',
    subtitle: '3×3 & 4×4 · Karşılıklı Wi-Fi düellosu',
    description:
        'İki farklı telefondan gerçek zamanlı XOX kapışması!',
    minPlayers: 2,
    maxPlayers: 2,
    icon: Icons.close_rounded,
    accentColor: Color(0xFF10B981),
    coverImageUrl:
        'https://images.unsplash.com/photo-1611996575749-79a3a250f948?auto=format&fit=crop&w=800&q=70',
  ),
  LanGameInfo(
    type: LanGameType.sos,
    key: 'sos',
    title: 'SOS (Online)',
    subtitle: '5×5 strateji · Gerçek zamanlı',
    description:
        'Kendi telefonundan S veya O koy, rakibinden fazla SOS yaparak kazan!',
    minPlayers: 2,
    maxPlayers: 2,
    icon: Icons.grid_3x3_rounded,
    accentColor: Color(0xFFF59E0B),
    coverImageUrl:
        'https://images.unsplash.com/photo-1522069213448-443a614da9b6?auto=format&fit=crop&w=800&q=70',
  ),
  LanGameInfo(
    type: LanGameType.battleship,
    key: 'battleship',
    title: 'Amiral Battı (Online)',
    subtitle: '6×6 gizli filo savaşı',
    description:
        'Gemiler iki telefonda da gizli! Sırayla atış yap ve rakibin filosunu ilk sen batır.',
    minPlayers: 2,
    maxPlayers: 2,
    icon: Icons.directions_boat_rounded,
    accentColor: Color(0xFF06B6D4),
    coverImageUrl:
        'https://images.unsplash.com/photo-1500514966906-fe245eea9344?auto=format&fit=crop&w=800&q=70',
  ),
  LanGameInfo(
    type: LanGameType.pisti,
    key: 'pisti',
    title: 'Pişti (Online)',
    subtitle: '52’lik deste · Klasik Türk kart oyunu',
    description:
        'Aynı Wi-Fi odasında 2 veya 4 kişi! Vale ve eşleşen kartlarla topla, Pişti ile +10 puan kap!',
    minPlayers: 2,
    maxPlayers: 4,
    icon: Icons.style_outlined,
    accentColor: Color(0xFFEF4444),
    coverImageUrl:
        'https://images.unsplash.com/photo-1529480780361-c8cb81eb5735?auto=format&fit=crop&w=800&q=70',
  ),
  LanGameInfo(
    type: LanGameType.connect4,
    key: 'connect4',
    title: '4’lü Sıra (Online)',
    subtitle: '7×6 dikey strateji düellosu',
    description:
        'İki farklı telefondan taş bırak, yatay/dikey/çapraz 4’lü yapan kazanır!',
    minPlayers: 2,
    maxPlayers: 2,
    icon: Icons.view_column_rounded,
    accentColor: Color(0xFF3B82F6),
    coverImageUrl:
        'https://images.unsplash.com/photo-1553481187-be93c21490a9?auto=format&fit=crop&w=800&q=70',
  ),
  LanGameInfo(
    type: LanGameType.hangman,
    key: 'hangman',
    title: 'Adam Asmaca (Online)',
    subtitle: 'Ortak harf tahmin oyunu',
    description:
        'Masadaki herkes aynı kelimeye kendi telefonundan harf tahmin ederek ortaklaşa çözer!',
    minPlayers: 2,
    maxPlayers: 8,
    icon: Icons.spellcheck_rounded,
    accentColor: Color(0xFF14B8A6),
    coverImageUrl:
        'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=800&q=70',
  ),
];
