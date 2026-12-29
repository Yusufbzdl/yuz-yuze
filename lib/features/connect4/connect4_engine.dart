import 'dart:math';

/// 7 sütun x 6 satır 4'lü Sıra (Connect 4) motoru.
class Connect4Engine {
  static const int cols = 7;
  static const int rows = 6;

  // 0: boş, 1: Oyuncu 1 (Kırmızı), 2: Oyuncu 2 (Sarı)
  late List<int> board;
  int currentPlayer = 1;
  int? winner; // 1, 2, veya 0 (Berabere)

  Connect4Engine() {
    board = List<int>.filled(rows * cols, 0);
  }

  void reset() {
    board = List<int>.filled(rows * cols, 0);
    currentPlayer = 1;
    winner = null;
  }

  /// Sütuna taş bırakır; düşülen hücre indeksini döndürür (-1 geçersiz).
  int dropInColumn(int col, {int? expectedPlayer}) {
    if (winner != null || col < 0 || col >= cols) return -1;
    if (expectedPlayer != null && expectedPlayer != currentPlayer) return -1;

    for (var r = rows - 1; r >= 0; r--) {
      final idx = r * cols + col;
      if (board[idx] == 0) {
        board[idx] = currentPlayer;
        if (_checkWin(r, col, currentPlayer)) {
          winner = currentPlayer;
        } else if (!board.contains(0)) {
          winner = 0;
        } else {
          currentPlayer = 3 - currentPlayer;
        }
        return idx;
      }
    }
    return -1;
  }

  int pickBotColumn() {
    final validCols = [
      for (var c = 0; c < cols; c++)
        if (board[c] == 0) c,
    ];
    if (validCols.isEmpty) return -1;

    // Kazanma veya engelleme kontrolü
    for (final p in [currentPlayer, 3 - currentPlayer]) {
      for (final c in validCols) {
        for (var r = rows - 1; r >= 0; r--) {
          final idx = r * cols + c;
          if (board[idx] == 0) {
            board[idx] = p;
            final win = _checkWin(r, c, p);
            board[idx] = 0;
            if (win) return c;
            break;
          }
        }
      }
    }
    if (validCols.contains(3)) return 3;
    return validCols[Random().nextInt(validCols.length)];
  }

  bool _checkWin(int r, int c, int p) {
    const dirs = [(0, 1), (1, 0), (1, 1), (1, -1)];
    for (final (dr, dc) in dirs) {
      var count = 1;
      for (final sign in [1, -1]) {
        var nr = r + dr * sign;
        var nc = c + dc * sign;
        while (nr >= 0 &&
            nr < rows &&
            nc >= 0 &&
            nc < cols &&
            board[nr * cols + nc] == p) {
          count++;
          nr += dr * sign;
          nc += dc * sign;
        }
      }
      if (count >= 4) return true;
    }
    return false;
  }

  Map<String, dynamic> toJson({
    required String p1Id,
    required String p2Id,
    required String p1Name,
    required String p2Name,
  }) =>
      {
        'board': board,
        'currentPlayer': currentPlayer,
        'winner': winner,
        'p1Id': p1Id,
        'p2Id': p2Id,
        'p1Name': p1Name,
        'p2Name': p2Name,
      };
}
