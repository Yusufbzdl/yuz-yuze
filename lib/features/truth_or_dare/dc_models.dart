import 'dart:math';
import '../../core/models/player.dart';

enum DcCategory {
  classic('Klasik'),
  funny('Komik'),
  deep('Derin Sohbet'),
  couples('Çiftler'),
  party('Parti'),
  custom('Özel Deste');

  final String label;
  const DcCategory(this.label);
}

enum DcType {
  truth('Doğruluk'),
  dare('Cesaret');

  final String label;
  const DcType(this.label);
}

class DcCard {
  final String id;
  final DcCategory category;
  final DcType type;
  final String text;
  final bool isCustom;

  const DcCard({
    required this.id,
    required this.category,
    required this.type,
    required this.text,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'type': type.name,
        'text': text,
        'isCustom': isCustom,
      };

  factory DcCard.fromJson(Map<String, dynamic> json) => DcCard(
        id: json['id'] as String,
        category: DcCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => DcCategory.custom,
        ),
        type: DcType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => DcType.truth,
        ),
        text: json['text'] as String,
        isCustom: json['isCustom'] as bool? ?? true,
      );
}

/// "Son turda seçilmeyenlere öncelik" algoritması ve rastgele çark seçicisi.
class FairTurnSelector {
  final List<Player> players;
  final Map<String, int> _turnCounts = {};
  String? _lastPlayerId;
  final Random _rng;

  FairTurnSelector(this.players, {Random? rng}) : _rng = rng ?? Random() {
    for (final p in players) {
      _turnCounts[p.id] = 0;
    }
  }

  /// Son turda seçilmeyen ve toplamda en az tur alan oyunculara öncelik verir.
  Player nextFairPlayer() {
    final candidates = players.length > 1
        ? players.where((p) => p.id != _lastPlayerId).toList()
        : players;
    final minCount = candidates
        .map((p) => _turnCounts[p.id] ?? 0)
        .reduce((a, b) => a < b ? a : b);
    final leastPlayed =
        candidates.where((p) => (_turnCounts[p.id] ?? 0) == minCount).toList();
    final chosen = leastPlayed[_rng.nextInt(leastPlayed.length)];
    _turnCounts[chosen.id] = (_turnCounts[chosen.id] ?? 0) + 1;
    _lastPlayerId = chosen.id;
    return chosen;
  }

  /// Tamamen rastgele çark seçimi.
  Player spinWheel() {
    final chosen = players[_rng.nextInt(players.length)];
    _turnCounts[chosen.id] = (_turnCounts[chosen.id] ?? 0) + 1;
    _lastPlayerId = chosen.id;
    return chosen;
  }

  int countFor(String playerId) => _turnCounts[playerId] ?? 0;
}

const List<String> dcMiniPenalties = [
  '10 saniye boyunca tek ayak üzerinde dur ve herkese göz kırp.',
  'Bir sonraki turuna kadar konuşurken her cümlenin sonuna "patron" ekle.',
  'Masanın etrafında bir tur atıp en yakınındaki kişiye yüksek beşlik çak.',
  'Bir bardak suyu tek seferde bitir (veya 10 şınav çek).',
  'En sevdiğin şarkının nakaratını 10 saniye mırıldan.',
];

const List<DcCard> defaultDcCards = [
  // Klasik
  DcCard(id: 'dc_c_t1', category: DcCategory.classic, type: DcType.truth, text: 'Çocukken yaptığın ve hâlâ kimsenin bilmediği en komik yaramazlık neydi?'),
  DcCard(id: 'dc_c_t2', category: DcCategory.classic, type: DcType.truth, text: 'Bu grupta ilk tanıştığında yanlış anladığın biri oldu mu? Kim ve neden?'),
  DcCard(id: 'dc_c_t3', category: DcCategory.classic, type: DcType.truth, text: 'Hayatında verdiğin en spontane karar neydi?'),
  DcCard(id: 'dc_c_t4', category: DcCategory.classic, type: DcType.truth, text: 'Son bir haftada Google’da arattığın en garip şey neydi?'),
  DcCard(id: 'dc_c_d1', category: DcCategory.classic, type: DcType.dare, text: 'Telefonundaki son çektiğin fotoğrafı (özel değilse) gruba göster ve hikayesini anlat.'),
  DcCard(id: 'dc_c_d2', category: DcCategory.classic, type: DcType.dare, text: 'Solundaki kişinin taklidini 15 saniye boyunca yap.'),
  DcCard(id: 'dc_c_d3', category: DcCategory.classic, type: DcType.dare, text: 'Gözlerin kapalıyken masadaki bir nesneyi dokunarak tahmin et.'),

  // Komik
  DcCard(id: 'dc_f_t1', category: DcCategory.funny, type: DcType.truth, text: 'Bir zombi salgınında bu masadan ilk kimi feda ederdin ve neden?'),
  DcCard(id: 'dc_f_t2', category: DcCategory.funny, type: DcType.truth, text: 'En saçma batıl inancın veya alışkanlığın nedir?'),
  DcCard(id: 'dc_f_t3', category: DcCategory.funny, type: DcType.truth, text: 'Yanlış kişiye gönderdiğin en utanç verici mesaj neydi?'),
  DcCard(id: 'dc_f_d1', category: DcCategory.funny, type: DcType.dare, text: 'Bir haber spikeri gibi masadaki son olayı canlı yayında sun.'),
  DcCard(id: 'dc_f_d2', category: DcCategory.funny, type: DcType.dare, text: '15 saniye boyunca ses çıkarmadan sadece mimiklerle bir film anlat.'),
  DcCard(id: 'dc_f_d3', category: DcCategory.funny, type: DcType.dare, text: 'Sağındaki kişinin telefon rehberindeki rastgele bir ismi seçip nasıl kaydettiğini tahmin et.'),

  // Derin Sohbet
  DcCard(id: 'dc_d_t1', category: DcCategory.deep, type: DcType.truth, text: 'Son bir yılda seni en çok değiştiren olay ne oldu?'),
  DcCard(id: 'dc_d_t2', category: DcCategory.deep, type: DcType.truth, text: 'İnsanların senin hakkında en sık yanlış bildiği şey nedir?'),
  DcCard(id: 'dc_d_t3', category: DcCategory.deep, type: DcType.truth, text: 'Şu an hayatında en çok neye minnettarsın?'),
  DcCard(id: 'dc_d_d1', category: DcCategory.deep, type: DcType.dare, text: 'Masadaki her bir kişiye tek cümlelik samimi bir iltifat et.'),
  DcCard(id: 'dc_d_d2', category: DcCategory.deep, type: DcType.dare, text: 'Telefonunu 10 dakika masanın ortasına bırak ve kimse bakmasın; bunu yaparken en sevdiğin bir anıyı anlat.'),

  // Çiftler
  DcCard(id: 'dc_cp_t1', category: DcCategory.couples, type: DcType.truth, text: 'İlk buluşmada karşındakinde dikkat ettiğin ilk detay nedir?'),
  DcCard(id: 'dc_cp_t2', category: DcCategory.couples, type: DcType.truth, text: 'Bir ilişkide senin için asla vazgeçilmez olan özellik hangisi?'),
  DcCard(id: 'dc_cp_t3', category: DcCategory.couples, type: DcType.truth, text: 'Hayalindeki mükemmel hafta sonu kaçamağı nasıl olurdu?'),
  DcCard(id: 'dc_cp_d1', category: DcCategory.couples, type: DcType.dare, text: 'Karşındaki kişinin gözlerinin içine 15 saniye gülmeden bak.'),
  DcCard(id: 'dc_cp_d2', category: DcCategory.couples, type: DcType.dare, text: 'Eşine veya yanındaki kişiye en yaratıcı 3 kelimelik iltifatı kur.'),

  // Parti
  DcCard(id: 'dc_p_t1', category: DcCategory.party, type: DcType.truth, text: 'Bu gece bu masadaki en rekabetçi kişi sence kim?'),
  DcCard(id: 'dc_p_t2', category: DcCategory.party, type: DcType.truth, text: 'Şimdiye kadar katıldığın en çılgın veya unutulmaz parti hangisiydi?'),
  DcCard(id: 'dc_p_d1', category: DcCategory.party, type: DcType.dare, text: 'Ayağa kalk ve 10 saniye boyunca en iyi dans figürünü sergile.'),
  DcCard(id: 'dc_p_d2', category: DcCategory.party, type: DcType.dare, text: 'Bir sonraki turun başına kadar her soruya sadece "Kesinlikle!" veya "Asla!" diye cevap ver.'),
  DcCard(id: 'dc_p_d3', category: DcCategory.party, type: DcType.dare, text: 'Grupça seçilen bir kelimeyi heceleyerek tersten söyle.'),
];
