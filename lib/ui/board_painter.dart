import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'board_geometry.dart';
import 'colors.dart';

/// Desenha o tabuleiro vazio (casas, bases, estrelas e centro).
/// As peças são widgets por cima, para poderem receber toques e animar.
class BoardPainter extends CustomPainter {
  const BoardPainter(this.palette);

  final LudoPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / BoardGeometry.gridSize;
    Rect cellRect(int r, int c) =>
        Rect.fromLTWH(c * cell, r * cell, cell, cell);

    canvas.drawRect(Offset.zero & size, Paint()..color = palette.boardBase);

    final fill = Paint();
    final line = Paint()
      ..color = palette.gridLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Percurso comum.
    for (final (r, c) in BoardGeometry.track) {
      canvas.drawRect(cellRect(r, c), line);
    }
    // Retas finais e casas de saída.
    for (final color in PlayerColor.values) {
      fill.color = palette.tintOf(color);
      for (var i = 0; i < 5; i++) {
        final (r, c) = BoardGeometry.homeColumnCell(color, i);
        canvas.drawRect(cellRect(r, c), fill);
        canvas.drawRect(cellRect(r, c), line);
      }
      final (sr, sc) = BoardGeometry.track[color.startSquare];
      fill.color = color.color;
      canvas.drawRect(cellRect(sr, sc), fill);
    }
    // Estrelas.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      _drawStar(canvas, cellRect(r, c).center, cell * 0.32);
    }
    // Bases.
    for (final color in PlayerColor.values) {
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(c0 * cell, r0 * cell, cell * 6, cell * 6);
      fill.color = color.color;
      canvas.drawRect(outer, fill);
      fill.color = palette.boardBase;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          outer.deflate(cell),
          Radius.circular(cell * 0.5),
        ),
        fill,
      );
      fill.color = palette.baseSlot;
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        canvas.drawCircle(center, cell * 0.55, fill);
      }
    }
    // Centro: quatro triângulos apontando para cada reta final.
    final c = Offset(7.5 * cell, 7.5 * cell);
    final tl = Offset(6 * cell, 6 * cell);
    final tr = Offset(9 * cell, 6 * cell);
    final br = Offset(9 * cell, 9 * cell);
    final bl = Offset(6 * cell, 9 * cell);
    for (final (color, a, b) in [
      (PlayerColor.red, bl, tl),
      (PlayerColor.green, tl, tr),
      (PlayerColor.yellow, tr, br),
      (PlayerColor.blue, br, bl),
    ]) {
      fill.color = color.color;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(c.dx, c.dy)
          ..close(),
        fill,
      );
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final p = center + Offset(math.cos(angle), math.sin(angle)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.star
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) =>
      palette != oldDelegate.palette;
}
