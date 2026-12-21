import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'colors.dart';
import 'style/board_style.dart';

/// Desenha o tabuleiro vazio no estilo escolhido. As peças são widgets por
/// cima, para poderem receber toques e animar.
class BoardPainter extends CustomPainter {
  const BoardPainter(
    this.style,
    this.palette, {
    this.turn,
    this.quarterTurns = 0,
  });

  final BoardStyle style;
  final LudoPalette palette;

  /// Cor da vez (a base dela brilha).
  final PlayerColor? turn;

  /// Giro do tabuleiro na tela.
  final int quarterTurns;

  @override
  void paint(Canvas canvas, Size size) => style.paintBoard(
    canvas,
    size,
    palette,
    turn: turn,
    quarterTurns: quarterTurns,
  );

  @override
  bool shouldRepaint(BoardPainter old) =>
      style != old.style ||
      palette != old.palette ||
      turn != old.turn ||
      quarterTurns != old.quarterTurns;
}
