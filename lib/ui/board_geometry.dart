import 'dart:ui';

import '../engine.dart';

/// Converte posições do motor (cor + progresso) em coordenadas da grade
/// 15×15 do tabuleiro. Coordenadas em "casas": (coluna, linha), podendo ser
/// fracionárias para os lugares dentro da base.
class BoardGeometry {
  BoardGeometry._();

  static const int gridSize = 15;

  /// Percurso comum, começando na saída do vermelho e seguindo no sentido
  /// horário. Índice = casa absoluta do motor.
  static final List<(int row, int col)> track = _buildTrack();

  static List<(int, int)> _buildTrack() {
    final cells = <(int, int)>[];
    void line(int r0, int c0, int dr, int dc, int n) {
      for (var i = 0; i < n; i++) {
        cells.add((r0 + dr * i, c0 + dc * i));
      }
    }

    line(6, 1, 0, 1, 5); // vermelho → direita
    line(5, 6, -1, 0, 6); // sobe
    line(0, 7, 0, 1, 2); // topo
    line(1, 8, 1, 0, 5); // verde → desce
    line(6, 9, 0, 1, 6); // direita
    line(7, 14, 1, 0, 2); // lateral direita
    line(8, 13, 0, -1, 5); // amarelo → esquerda
    line(9, 8, 1, 0, 6); // desce
    line(14, 7, 0, -1, 2); // base
    line(13, 6, -1, 0, 5); // azul → sobe
    line(8, 5, 0, -1, 6); // esquerda
    line(7, 0, -1, 0, 2); // lateral esquerda
    assert(cells.length == trackLength);
    return cells;
  }

  /// Casas da reta final de cada cor (progresso 51 a 55).
  static (int, int) homeColumnCell(PlayerColor color, int step) =>
      switch (color) {
        PlayerColor.red => (7, 1 + step),
        PlayerColor.green => (1 + step, 7),
        PlayerColor.yellow => (7, 13 - step),
        PlayerColor.blue => (13 - step, 7),
      };

  /// Canto superior esquerdo (linha, coluna) da base de cada cor.
  static (int, int) baseOrigin(PlayerColor color) => switch (color) {
    PlayerColor.red => (0, 0),
    PlayerColor.green => (0, 9),
    PlayerColor.yellow => (9, 9),
    PlayerColor.blue => (9, 0),
  };

  /// Centro da casa onde a peça deve ser desenhada, em casas (x = coluna).
  static Offset pieceCenter(PlayerColor color, int pieceIndex, int progress) {
    if (progress == inBase) {
      final (r0, c0) = baseOrigin(color);
      final dx = pieceIndex.isEven ? 2.0 : 4.0;
      final dy = pieceIndex < 2 ? 2.0 : 4.0;
      return Offset(c0 + dx, r0 + dy);
    }
    if (progress == finishedProgress) {
      final (r, c) = switch (color) {
        PlayerColor.red => (7, 6),
        PlayerColor.green => (6, 7),
        PlayerColor.yellow => (7, 8),
        PlayerColor.blue => (8, 7),
      };
      return Offset(c + 0.5, r + 0.5);
    }
    final (r, c) = progress > lastTrackProgress
        ? homeColumnCell(color, progress - firstHomeProgress)
        : track[absoluteSquare(color, progress)!];
    return Offset(c + 0.5, r + 0.5);
  }
}
