import 'dart:convert';
import 'dart:io' show HttpClient;
import 'package:flutter/foundation.dart' show kIsWeb;

class CelebrityEntry {
  final String name;
  final String wikiTitle;
  final String category;
  final String hint;
  final String fallbackImageUrl;

  const CelebrityEntry({
    required this.name,
    required this.wikiTitle,
    required this.category,
    required this.hint,
    required this.fallbackImageUrl,
  });
}

const List<CelebrityEntry> defaultCelebrities = [
  CelebrityEntry(
    name: 'Mustafa Kemal Atatürk',
    wikiTitle: 'Mustafa_Kemal_Atat%C3%BCrk',
    category: 'Tarih & Lider',
    hint: 'Türkiye Cumhuriyeti’nin kurucusu',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a8/Ataturk1930s.jpg/440px-Ataturk1930s.jpg',
  ),
  CelebrityEntry(
    name: 'Barış Manço',
    wikiTitle: 'Bar%C4%B1%C5%9F_Man%C3%A7o',
    category: 'Müzik',
    hint: 'Anadolu rock efsanesi, "7’den 77’ye"',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/1/1d/Baris_Manco.jpg/440px-Baris_Manco.jpg',
  ),
  CelebrityEntry(
    name: 'Albert Einstein',
    wikiTitle: 'Albert_Einstein',
    category: 'Bilim',
    hint: 'Görelilik kuramı, E=mc²',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/d/d3/Albert_Einstein_Head.jpg/440px-Albert_Einstein_Head.jpg',
  ),
  CelebrityEntry(
    name: 'Nikola Tesla',
    wikiTitle: 'Nikola_Tesla',
    category: 'Bilim',
    hint: 'Alternatif akım ve elektrik mucidi',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/7/79/Tesla_circa_1890.jpeg/440px-Tesla_circa_1890.jpeg',
  ),
  CelebrityEntry(
    name: 'Marie Curie',
    wikiTitle: 'Marie_Curie',
    category: 'Bilim',
    hint: 'İki farklı alanda Nobel alan ilk bilim insanı',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c8/Marie_Curie_c._1920s.jpg/440px-Marie_Curie_c._1920s.jpg',
  ),
  CelebrityEntry(
    name: 'Lionel Messi',
    wikiTitle: 'Lionel_Messi',
    category: 'Spor',
    hint: 'Arjantinli efsane 10 numara futbolcu',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b4/Lionel-Messi-Argentina-2022-FIFA-World-Cup_%28cropped%29.jpg/440px-Lionel-Messi-Argentina-2022-FIFA-World-Cup_%28cropped%29.jpg',
  ),
  CelebrityEntry(
    name: 'Cristiano Ronaldo',
    wikiTitle: 'Cristiano_Ronaldo',
    category: 'Spor',
    hint: 'Portekizli yıldız forvet, "SIUUU"',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/8/8c/Cristiano_Ronaldo_2018.jpg/440px-Cristiano_Ronaldo_2018.jpg',
  ),
  CelebrityEntry(
    name: 'Frida Kahlo',
    wikiTitle: 'Frida_Kahlo',
    category: 'Sanat',
    hint: 'Otoportreleriyle ünlü Meksikalı ressam',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/0/06/Frida_Kahlo%2C_by_Guillermo_Kahlo.jpg/440px-Frida_Kahlo%2C_by_Guillermo_Kahlo.jpg',
  ),
  CelebrityEntry(
    name: 'Kemal Sunal',
    wikiTitle: 'Kemal_Sunal',
    category: 'Sinema',
    hint: 'Şaban karakteriyle Yeşilçam efsanesi',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0e/Kemal_Sunal_1970s.jpg/440px-Kemal_Sunal_1970s.jpg',
  ),
  CelebrityEntry(
    name: 'Aziz Sancar',
    wikiTitle: 'Aziz_Sancar',
    category: 'Bilim',
    hint: 'Nobel Kimya Ödüllü Türk bilim insanı',
    fallbackImageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f1/Aziz_Sancar_001.jpg/440px-Aziz_Sancar_001.jpg',
  ),
];

/// Wikipedia REST API üzerinden canlı ünlü özeti ve fotoğrafı getirir;
/// çevrimdışı veya web kısıtı varsa doğrudan yerleşik görsel URL'sini kullanır.
class CelebrityService {
  static final Map<String, ({String imageUrl, String summary})> _cache = {};

  static Future<({String imageUrl, String summary})> fetchDetails(
    CelebrityEntry entry,
  ) async {
    if (_cache.containsKey(entry.name)) {
      return _cache[entry.name]!;
    }
    if (!kIsWeb) {
      try {
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 3);
        final req = await client.getUrl(
          Uri.parse(
            'https://tr.wikipedia.org/api/rest_v1/page/summary/${entry.wikiTitle}',
          ),
        );
        req.headers.set('User-Agent', 'YuzYuzeApp/1.0');
        final res = await req.close().timeout(const Duration(seconds: 3));
        if (res.statusCode == 200) {
          final body = await res.transform(utf8.decoder).join();
          final json = jsonDecode(body) as Map<String, dynamic>;
          final thumb = (json['thumbnail'] as Map<String, dynamic>?)?['source']
              as String?;
          final extract = json['extract'] as String? ?? entry.hint;
          final result = (
            imageUrl: thumb ?? entry.fallbackImageUrl,
            summary: extract,
          );
          _cache[entry.name] = result;
          return result;
        }
      } catch (_) {}
    }
    return (imageUrl: entry.fallbackImageUrl, summary: entry.hint);
  }
}
