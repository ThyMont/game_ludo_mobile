import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';

/// Clássico: cores vivas e limpas, casas em bloquinhos com relevo, bases
/// com plataforma elevada e peças com brilho (fichas no tabuleiro reto,
/// peões em pé no inclinado).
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
    final bevel = cell * 0.07;
    final round = Radius.circular(cell * 0.16);

    canvas.drawRect(Offset.zero & size, Paint()..color = palette.boardBase);

    // Cada casa é um bloquinho: uma borda mais escura embaixo e o topo com
    // um degradê leve, como se estivesse um pouco acima do tabuleiro.
    void block(int r, int c, Color top, Color edge, {Color? topEnd}) {
      final rect = Rect.fromLTWH(
        c * cell,
        r * cell,
        cell,
        cell,
      ).deflate(cell * 0.045);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.shift(Offset(0, bevel)), round),
        Paint()..color = edge,
      );
      final topRect = RRect.fromRectAndRadius(rect, round);
      canvas.drawRRect(
        topRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, topEnd ?? _shade(top, -0.05)],
          ).createShader(rect),
      );
    }

    final cellTop = palette.isDark ? palette.surface : Colors.white;
    for (final (r, c) in BoardGeometry.track) {
      block(r, c, cellTop, palette.gridLine);
    }
    // Retas finais e casas de saída na cor cheia do jogador.
    for (final color in PlayerColor.values) {
      final light = _shade(color.color, 0.1);
      final dark = _shade(color.color, -0.16);
      for (var i = 0; i < 5; i++) {
        final (r, c) = BoardGeometry.homeColumnCell(color, i);
        block(r, c, light, dark, topEnd: color.color);
      }
      final (sr, sc) = BoardGeometry.track[color.startSquare];
      block(sr, sc, light, dark, topEnd: color.color);
    }
    // Estrelas em relevo.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
      _drawStar(canvas, center, cell * 0.32, palette, depth: bevel * 0.8);
    }
    // Bases: bloco na cor do jogador, com uma plataforma clara elevada e
    // quatro furinhos para as peças. A da vez ganha um brilho em volta.
    for (final color in PlayerColor.values) {
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(
        c0 * cell,
        r0 * cell,
        cell * 6,
        cell * 6,
      ).deflate(cell * 0.06);
      final outerRadius = Radius.circular(cell * 0.6);
      final dark = _shade(color.color, -0.16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(outer.shift(Offset(0, bevel)), outerRadius),
        Paint()..color = dark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(outer, outerRadius),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_shade(color.color, 0.08), _shade(color.color, -0.08)],
          ).createShader(outer),
      );
      final inner = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.94),
        Radius.circular(cell * 0.7),
      );
      if (color == turn) {
        canvas.drawRRect(
          inner.inflate(cell * 0.25),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.6)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.4),
        );
      }
      // Sombra da plataforma, depois o topo.
      canvas.drawRRect(
        inner.shift(Offset(0, cell * 0.12)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.14),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cellTop, _shade(cellTop, -0.05)],
          ).createShader(inner.outerRect),
      );
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        final hole = Rect.fromCircle(center: center, radius: cell * 0.56);
        canvas.drawCircle(
          center,
          cell * 0.56,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, -0.35),
              radius: 0.75,
              colors: [
                _shade(palette.baseSlot, -0.12),
                palette.baseSlot,
                _shade(palette.baseSlot, 0.03),
              ],
              stops: const [0, 0.7, 1],
            ).createShader(hole),
        );
      }
    }
    // Centro em pirâmide: as faces de cima e da esquerda pegam luz, as
    // outras ficam na sombra.
    final c = Offset(7.5 * cell, 7.5 * cell);
    for (final color in PlayerColor.values) {
      final (a, b) = centerTriangle(color);
      final lit = color == PlayerColor.green || color == PlayerColor.red;
      final path = Path()
        ..moveTo(a.dx * cell, a.dy * cell)
        ..lineTo(b.dx * cell, b.dy * cell)
        ..lineTo(c.dx, c.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = _shade(color.color, lit ? 0.07 : -0.1),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  static Color _shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  void _drawStar(
    Canvas canvas,
    Offset center,
    double radius,
    LudoPalette p, {
    double depth = 0,
  }) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final pt = center + Offset(math.cos(angle), math.sin(angle)) * r;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    if (depth > 0) {
      canvas.drawPath(path.shift(Offset(0, depth)), Paint()..color = p.star);
    }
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
  Widget pawn({
    required PlayerColor color,
    required double width,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  }) => CustomPaint(
    size: Size(width, width * BoardStyle.pawnAspect),
    painter: _PawnPainter(color.color, lifted: lifted),
  );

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

/// Peão desenhado numa caixa de 26×40: base, corpo afunilando e cabeça
/// redonda com brilho, a luz vindo de cima à esquerda.
class _PawnPainter extends CustomPainter {
  _PawnPainter(this.color, {required this.lifted});

  final Color color;
  final bool lifted;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 26, size.height / 40);
    final hsl = HSLColor.fromColor(color);
    Color shade(double a) =>
        hsl.withLightness((hsl.lightness + a).clamp(0.0, 1.0)).toColor();
    final light = shade(0.16);
    final dark = shade(-0.18);

    // Sombra no chão: some um pouco quando a peça está no ar.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(13, 36.5), width: 22, height: 7),
      Paint()
        ..color = Colors.black.withValues(alpha: lifted ? 0.12 : 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(13, 34), width: 21, height: 7.6),
      Paint()..color = dark,
    );
    final body = Path()
      ..moveTo(2.5, 33)
      ..quadraticBezierTo(2.5, 29, 7, 28)
      ..lineTo(9.5, 18)
      ..lineTo(16.5, 18)
      ..lineTo(19, 28)
      ..quadraticBezierTo(23.5, 29, 23.5, 33)
      ..quadraticBezierTo(13, 37.5, 2.5, 33)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [light, color, dark],
          stops: const [0, 0.45, 1],
        ).createShader(const Rect.fromLTWH(2.5, 18, 21, 19)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(13, 18.5), width: 11, height: 4),
      Paint()..color = dark,
    );
    const head = Rect.fromLTWH(5.8, 4.3, 14.4, 14.4);
    canvas.drawOval(
      head,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.75,
          colors: [Colors.white.withValues(alpha: 0.95), light, dark],
          stops: const [0, 0.25, 1],
        ).createShader(head),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(10.4, 8.6), width: 4.4, height: 2.8),
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(_PawnPainter old) =>
      old.color != color || old.lifted != lifted;
}

/// Os dois cantos externos (em casas) do triângulo de cada cor no centro.
(Offset, Offset) centerTriangle(PlayerColor color) => switch (color) {
  PlayerColor.red => (const Offset(6, 9), const Offset(6, 6)),
  PlayerColor.green => (const Offset(6, 6), const Offset(9, 6)),
  PlayerColor.yellow => (const Offset(9, 6), const Offset(9, 9)),
  PlayerColor.blue => (const Offset(9, 9), const Offset(6, 9)),
};
