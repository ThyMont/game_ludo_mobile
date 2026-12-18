import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';

/// Clássico: cores chapadas e limpas, peças com relevo leve e borda clara.
class ClassicStyle extends BoardStyle {
  const ClassicStyle();

  @override
  BoardStyleId get id => BoardStyleId.classic;

  @override
  double get boardRadius => 16;

  @override
  List<BoxShadow> boardShadow(LudoPalette palette) => [
    BoxShadow(
      color: palette.shadow.withValues(alpha: palette.isDark ? 0.5 : 0.16),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  @override
  Color effectColor(PlayerColor color, LudoPalette palette) => color.color;

  @override
  void paintBoard(
    Canvas canvas,
    Size size,
    LudoPalette palette, {
    PlayerColor? turn,
  }) {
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
    // Estrelas, preenchidas para não parecerem casas vazias.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      _drawStar(canvas, cellRect(r, c).center, cell * 0.34, palette);
    }
    // Bases. A da vez ganha um brilho suave em volta do miolo.
    for (final color in PlayerColor.values) {
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(c0 * cell, r0 * cell, cell * 6, cell * 6);
      fill.color = color.color;
      canvas.drawRect(outer, fill);
      final inner = RRect.fromRectAndRadius(
        outer.deflate(cell),
        Radius.circular(cell * 0.6),
      );
      if (color == turn) {
        canvas.drawRRect(
          inner.inflate(cell * 0.18),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.55)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.35),
        );
      }
      fill.color = palette.boardBase;
      canvas.drawRRect(inner, fill);
      fill.color = palette.baseSlot;
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        canvas.drawCircle(center, cell * 0.55, fill);
      }
    }
    // Centro: quatro triângulos apontando para cada reta final.
    final c = Offset(7.5 * cell, 7.5 * cell);
    for (final color in PlayerColor.values) {
      final (a, b) = centerTriangle(color);
      fill.color = color.color;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx * cell, a.dy * cell)
          ..lineTo(b.dx * cell, b.dy * cell)
          ..lineTo(c.dx, c.dy)
          ..close(),
        fill,
      );
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, LudoPalette p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final pt = center + Offset(math.cos(angle), math.sin(angle)) * r;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = p.starFill);
    canvas.drawPath(
      path,
      Paint()
        ..color = p.star
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  Widget piece({
    required PlayerColor color,
    required double diameter,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  }) {
    final base = color.color;
    final hsl = HSLColor.fromColor(base);
    final light = hsl
        .withLightness((hsl.lightness + 0.22).clamp(0.0, 1.0))
        .toColor();
    final dark = hsl
        .withLightness((hsl.lightness - 0.1).clamp(0.0, 1.0))
        .toColor();
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Relevo leve: mais claro em cima à esquerda, como uma ficha.
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 0.95,
          colors: [light, base, dark],
          stops: const [0, 0.55, 1],
        ),
        border: Border.all(color: palette.pieceBorder, width: 2.5),
        boxShadow: [
          if (selectable) BoxShadow(color: base, spreadRadius: 2.5),
          BoxShadow(
            color: palette.shadow,
            blurRadius: lifted ? 9 : diameter * 0.1,
            offset: Offset(0, lifted ? 5 : diameter * 0.06),
          ),
        ],
      ),
    );
  }
}

/// Os dois cantos externos (em casas) do triângulo de cada cor no centro.
(Offset, Offset) centerTriangle(PlayerColor color) => switch (color) {
  PlayerColor.red => (const Offset(6, 9), const Offset(6, 6)),
  PlayerColor.green => (const Offset(6, 6), const Offset(9, 6)),
  PlayerColor.yellow => (const Offset(9, 6), const Offset(9, 9)),
  PlayerColor.blue => (const Offset(9, 9), const Offset(6, 9)),
};
