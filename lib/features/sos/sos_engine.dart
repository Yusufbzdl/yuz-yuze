import 'dart:math';

/// Klasik SOS oyun motoru (5x5, 6x6 veya 7x7).
/// Her tur S veya O konulur; yeni S-O-S yapan +1 puan alır ve tekrar oynar.
class SosEngine {
  final int size;
  late List<String> board; // '', 'S', 'O'
  int turnIndex = 0; // 0 veya 1
  int score0 = 0;
  int score1 = 0;
  bool finished = false;

  SosEngine({this.size = 5}) {
    board = List<String>.filled(size * size, '');
  }

  void reset({int? newSize}) {
    final s = newSize ?? size;
    board = List<String>.filled(s * s, '');
    turnIndex = 0;
    score0 = 0;
    score1 = 0;
    finished = false;
  }

  /// Hücreye 'S' veya 'O' koyar. Oluşan yeni SOS sayısını döndürür (-1 geçersiz hamle).
  int playAt(int index, String letter, {int? expectedTurn}) {
    if (finished || index < 0 || index >= board.length) return -1;
    if (expectedTurn != null && expectedTurn != turnIndex) return -1;
    if (letter != 'S' && letter != 'O') return -1;
    if (board[index].isNotEmpty) return -1;

    board[index] = letter;
    final gained = _countNewSos(index, letter);
    if (gained > 0) {
      if (turnIndex == 0) {
        score0 += gained;
      } else {
        score1 += gained;
      }
    } else {
      turnIndex = 1 - turnIndex;
    }

    if (!board.contains('')) {
      finished = true;
    }
    return gained;
  }

  int _countNewSos(int index, String letter) {
    final r = index ~/ size;
    final c = index % size;
    const dirs = [
      (0, 1),
      (1, 0),
      (1, 1),
      (1, -1),
    ];
    var count = 0;

    String at(int rr, int cc) {
      if (rr < 0 || rr >= size || cc < 0 || cc >= size) return '';
      return board[rr * size + cc];
    }

    for (final (dr, dc) in dirs) {
      if (letter == 'O') {
        if (at(r - dr, c - dc) == 'S' && at(r + dr, c + dc) == 'S') {
          count++;
        }
      } else {
        // S başta: S - O - S
        if (at(r + dr, c + dc) == 'O' && at(r + 2 * dr, c + 2 * dc) == 'S') {
          count++;
        }
        // S sonda: S - O - S
        if (at(r - dr, c - dc) == 'O' && at(r - 2 * dr, c - 2 * dc) == 'S') {
          count++;
        }
      }
    }
    return count;
  }

  /// Solo Bot için SOS oluşturan hamleyi veya rastgele boş hücreyi seçer.
  (int index, String letter)? pickBotMove() {
    final empty = [
      for (var i = 0; i < board.length; i++)
        if (board[i].isEmpty) i,
    ];
    if (empty.isEmpty) return null;

    for (final idx in empty) {
      for (final l in ['S', 'O']) {
        board[idx] = l;
        final gained = _countNewSos(idx, l);
        board[idx] = '';
        if (gained > 0) return (idx, l);
      }
    }
    final pick = empty[Random().nextInt(empty.length)];
    return (pick, Random().nextBool() ? 'S' : 'O');
  }

  Map<String, dynamic> toJson({
    required String p0Id,
    required String p1Id,
    required String p0Name,
    required String p1Name,
  }) =>
      {
        'size': size,
        'board': board,
        'turnIndex': turnIndex,
        'score0': score0,
        'score1': score1,
        'finished': finished,
        'p0Id': p0Id,
        'p1Id': p1Id,
        'p0Name': p0Name,
        'p1Name': p1Name,
      };
}
