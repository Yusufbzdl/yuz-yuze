import 'dart:math';

/// 3x3 ve 4x4 XOX (Tic-Tac-Toe) oyun motoru.
/// Hem Tek Telefon (2 kişi veya Bot'a karşı) hem Çoklu Telefon (Online) destekler.
class XoxEngine {
  final int size; // 3 veya 4
  late List<String> board; // '', 'X', 'O'
  String currentTurn = 'X';
  String? winner; // 'X', 'O', 'DRAW'
  List<int> winningLine = const [];

  XoxEngine({this.size = 3}) {
    board = List<String>.filled(size * size, '');
  }

  void reset({int? newSize}) {
    final s = newSize ?? size;
    board = List<String>.filled(s * s, '');
    currentTurn = 'X';
    winner = null;
    winningLine = const [];
  }

  bool playAt(int index, {String? expectedSymbol}) {
    if (winner != null || index < 0 || index >= board.length) return false;
    if (expectedSymbol != null && expectedSymbol != currentTurn) return false;
    if (board[index].isNotEmpty) return false;

    board[index] = currentTurn;
    _evaluate();
    if (winner == null) {
      currentTurn = currentTurn == 'X' ? 'O' : 'X';
    }
    return true;
  }

  void _evaluate() {
    final lines = <List<int>>[];
    // Satırlar
    for (var r = 0; r < size; r++) {
      lines.add([for (var c = 0; c < size; c++) r * size + c]);
    }
    // Sütunlar
    for (var c = 0; c < size; c++) {
      lines.add([for (var r = 0; r < size; r++) r * size + c]);
    }
    // Çaprazlar
    lines.add([for (var i = 0; i < size; i++) i * size + i]);
    lines.add([for (var i = 0; i < size; i++) i * size + (size - 1 - i)]);

    for (final line in lines) {
      final first = board[line.first];
      if (first.isNotEmpty && line.every((idx) => board[idx] == first)) {
        winner = first;
        winningLine = line;
        return;
      }
    }
    if (!board.contains('')) {
      winner = 'DRAW';
    }
  }

  /// Tek telefon Bot modu için kazanma/engelleme öncelikli hamle seçer.
  int pickBotMove() {
    final empty = [
      for (var i = 0; i < board.length; i++)
        if (board[i].isEmpty) i,
    ];
    if (empty.isEmpty) return -1;

    // 1) Kazanabilecek hamle var mı?
    for (final idx in empty) {
      board[idx] = currentTurn;
      _evaluate();
      final won = winner == currentTurn;
      board[idx] = '';
      winner = null;
      winningLine = const [];
      if (won) return idx;
    }

    // 2) Rakibin kazanmasını engelle
    final opp = currentTurn == 'X' ? 'O' : 'X';
    for (final idx in empty) {
      board[idx] = opp;
      _evaluate();
      final oppWon = winner == opp;
      board[idx] = '';
      winner = null;
      winningLine = const [];
      if (oppWon) return idx;
    }

    // 3) Merkez veya rastgele
    final center = (size * size) ~/ 2;
    if (board[center].isEmpty) return center;
    return empty[Random().nextInt(empty.length)];
  }

  Map<String, dynamic> toJson({
    required String playerXId,
    required String playerOId,
    required String playerXName,
    required String playerOName,
  }) =>
      {
        'size': size,
        'board': board,
        'currentTurn': currentTurn,
        'winner': winner,
        'winningLine': winningLine,
        'playerXId': playerXId,
        'playerOId': playerOId,
        'playerXName': playerXName,
        'playerOName': playerOName,
      };
}
