import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';
import 'classic_style.dart' show centerTriangle;
import 'pawn_painter.dart';

/// Doce: tabuleiro de chocolate, casas fofas como marshmallow, cores de bala
/// (morango, menta, limão, mirtilo) com brilho, e peças como jujubas. O
/// chocolate faz as casas claras se destacarem; no escuro ele é mais amargo.
class CandyStyle extends BoardStyle {
  const CandyStyle();

  static const _frosting = Color(0xFFFFF4EA);
  static const _marshmallow = Color(0xFFFFFFFF);
  static const _cocoa = Color(0xFF6B3F2A);

  /// O chocolate entre as casas e a sombra delas.
  static Color _chocolate(LudoPalette palette) =>
      palette.isDark ? const Color(0xFF8F5A42) : const Color(0xFFB07A58);
  static Color _chocolateShade(LudoPalette palette) =>
      palette.isDark ? const Color(0xFF5A3426) : const Color(0xFF85543A);

  @override
  BoardStyleId get id => BoardStyleId.candy;

  @override
  double get boardRadius => 22;

  @override
  List<BoxShadow> boardShadow(LudoPalette palette) => [
    BoxShadow(
      color: const Color(0xFFE77FA0).withValues(alpha: 0.28),
      blurRadius: 22,
      offset: const Offset(0, 8),
    ),
  ];

  @override
  Color pieceColor(PlayerColor color) => switch (color) {
    PlayerColor.red => const Color(0xFFF0386B),
    PlayerColor.green => const Color(0xFF1FA866),
    PlayerColor.yellow => const Color(0xFFFFB31A),
    PlayerColor.blue => const Color(0xFF2A83F0),
  };

  @override
  Color pipColor(PlayerColor color) =>
      color == PlayerColor.yellow ? _cocoa : Colors.white;

  @override
  Color edgeColor(LudoPalette palette) => _chocolate(palette);

  /// Filete de glacê, que separa as bases do chocolate e do fundo.
  @override
  Color baseRimColor(PlayerColor color, LudoPalette palette) => _frosting;

  @override
  TrailKind get trail => TrailKind.sprinkles;

  @override
  Color effectColor(PlayerColor color, LudoPalette palette) =>
      _shade(pieceColor(color), -0.05);

  @override
  CustomPainter? background(Brightness brightness) =>
      CandyBackgroundPainter(dark: brightness == Brightness.dark);

  static Color _shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Faixa de brilho no topo de uma forma, como bala de açúcar.
  static void _gloss(Canvas canvas, RRect shape, {double strength = 0.55}) {
    final r = shape.outerRect;
    final glossRect = Rect.fromLTWH(
      r.left + r.width * 0.16,
      r.top + r.height * 0.1,
      r.width * 0.68,
      r.height * 0.28,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(glossRect, Radius.circular(glossRect.height / 2)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: strength),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(glossRect),
    );
  }

  @override
  void paintBoard(
    Canvas canvas,
    Size size,
    LudoPalette palette, {
    PlayerColor? turn,
    int quarterTurns = 0,
  }) {
    final cell = size.width / BoardGeometry.gridSize;
    canvas.drawRect(Offset.zero & size, Paint()..color = _chocolate(palette));

    final round = Radius.circular(cell * 0.3);
    // Casa fofa: uma sombrinha de chocolate embaixo e o topo arredondado.
    RRect puff(int r, int c, Color top, {Color? bottom}) {
      final rect = Rect.fromLTWH(
        c * cell,
        r * cell,
        cell,
        cell,
      ).deflate(cell * 0.07);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.shift(Offset(0, cell * 0.08)), round),
        Paint()..color = bottom ?? _chocolateShade(palette),
      );
      final shape = RRect.fromRectAndRadius(rect, round);
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, _shade(top, -0.04)],
          ).createShader(rect),
      );
      return shape;
    }

    for (final (r, c) in BoardGeometry.track) {
      puff(r, c, _marshmallow);
    }
    for (final color in PlayerColor.values) {
      final candy = pieceColor(color);
      final light = Color.lerp(candy, Colors.white, 0.22)!;
      for (var i = 0; i < 5; i++) {
        final (r, c) = BoardGeometry.homeColumnCell(color, i);
        _gloss(canvas, puff(r, c, light, bottom: _shade(candy, -0.16)));
      }
      final (sr, sc) = BoardGeometry.track[color.startSquare];
      _gloss(
        canvas,
        puff(sr, sc, _shade(candy, -0.06), bottom: _shade(candy, -0.24)),
        strength: 0.7,
      );
    }
    // Estrelas de chocolate.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
      final star = _star(center, cell * 0.3);
      canvas.drawPath(star, Paint()..color = _cocoa);
    }

    // Bases: bloco de bala listrado, glacê creme em cima e forminhas.
    for (final color in PlayerColor.values) {
      final candy = pieceColor(color);
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(
        c0 * cell,
        r0 * cell,
        cell * 6,
        cell * 6,
      ).deflate(cell * 0.12);
      final radius = Radius.circular(cell * 0.7);
      final corner = Radius.circular(
        math.max(cell * 0.45, boardRadius - cell * 0.12),
      );
      final shape = RRect.fromRectAndCorners(
        outer,
        topLeft: color == PlayerColor.red ? corner : radius,
        topRight: color == PlayerColor.green ? corner : radius,
        bottomRight: color == PlayerColor.yellow ? corner : radius,
        bottomLeft: color == PlayerColor.blue ? corner : radius,
      );
      canvas.drawRRect(
        shape.shift(Offset(0, cell * 0.1)),
        Paint()..color = _shade(candy, -0.16),
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_shade(candy, 0.06), _shade(candy, -0.04)],
          ).createShader(outer),
      );
      // Listras diagonais de papel de bala.
      canvas.save();
      canvas.clipRRect(shape);
      final stripe = Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..strokeWidth = cell * 0.45;
      for (var k = -1.0; k < 13; k += 1.1) {
        canvas.drawLine(
          Offset(outer.left + k * cell, outer.top),
          Offset(outer.left + (k - 6) * cell, outer.bottom),
          stripe,
        );
      }
      canvas.restore();

      final inner = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.85),
        Radius.circular(cell * 0.9),
      );
      if (color == turn) {
        canvas.drawRRect(
          inner.inflate(cell * 0.3),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.4),
        );
      }
      canvas.drawRRect(
        inner.shift(Offset(0, cell * 0.1)),
        Paint()..color = _shade(candy, -0.12),
      );
      canvas.drawRRect(inner, Paint()..color = _frosting);
      // Bolinhas de glacê em volta do creme.
      final dots = Paint()..color = Color.lerp(candy, Colors.white, 0.25)!;
      final ir = inner.outerRect.deflate(cell * 0.32);
      for (var side = 0; side < 4; side++) {
        for (var k = 0; k < 7; k++) {
          final f = (k + 0.5) / 7;
          final p = switch (side) {
            0 => Offset(ir.left + ir.width * f, ir.top),
            1 => Offset(ir.right, ir.top + ir.height * f),
            2 => Offset(ir.right - ir.width * f, ir.bottom),
            _ => Offset(ir.left, ir.bottom - ir.height * f),
          };
          canvas.drawCircle(p, cell * 0.07, dots);
        }
      }
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        final cup = Rect.fromCircle(center: center, radius: cell * 0.55);
        canvas.drawCircle(
          center,
          cell * 0.55,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, -0.4),
              radius: 0.8,
              colors: [
                Color.lerp(_cocoa, _frosting, 0.35)!,
                Color.lerp(_cocoa, _frosting, 0.65)!,
              ],
            ).createShader(cup),
        );
      }
    }

    // Centro: quatro fatias de bala com brilho e contorno branco.
    final c = Offset(7.5 * cell, 7.5 * cell);
    for (final color in PlayerColor.values) {
      final (a, b) = centerTriangle(color);
      final path = Path()
        ..moveTo(a.dx * cell, a.dy * cell)
        ..lineTo(b.dx * cell, b.dy * cell)
        ..lineTo(c.dx, c.dy)
        ..close();
      final candy = pieceColor(color);
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            radius: 0.8,
            colors: [Color.lerp(candy, Colors.white, 0.35)!, candy],
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, cell * 0.06)
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
  }

  Path _star(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.5;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final pt = center + Offset(math.cos(angle), math.sin(angle)) * r;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    return path..close();
  }

  @override
  Widget piece({
    required PlayerColor color,
    required double diameter,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  }) {
    final candy = pieceColor(color);
    // Jujuba: brilho grande em cima, borda mais escura e contorno branco.
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 0.95,
          colors: [
            Color.lerp(candy, Colors.white, 0.5)!,
            candy,
            _shade(candy, -0.14),
          ],
          stops: const [0, 0.5, 1],
        ),
        border: Border.all(
          color: Colors.white,
          width: math.max(1.5, diameter * 0.07),
        ),
        boxShadow: [
          if (selectable)
            BoxShadow(color: effectColor(color, palette), spreadRadius: 2.5),
          BoxShadow(
            color: _shade(candy, -0.2).withValues(alpha: 0.45),
            blurRadius: lifted ? 9 : diameter * 0.1,
            offset: Offset(0, lifted ? 5 : diameter * 0.08),
          ),
        ],
      ),
      child: Align(
        alignment: const Alignment(-0.15, -0.5),
        child: FractionallySizedBox(
          widthFactor: 0.5,
          heightFactor: 0.22,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(diameter),
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ),
      ),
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
    painter: PawnPainter(
      pieceColor(color),
      lifted: lifted,
      outline: Colors.white,
    ),
  );
}

/// Fundo do Doce: granulado colorido espalhado sobre creme rosado (claro)
/// ou chocolate amargo (escuro).
class CandyBackgroundPainter extends CustomPainter {
  const CandyBackgroundPainter({required this.dark});

  final bool dark;

  static const _sprinkles = [
    Color(0xFFFF8FB1), // morango
    Color(0xFF8EDDB5), // menta
    Color(0xFFFFD36E), // limão
    Color(0xFF8CC2FF), // mirtilo
    Color(0xFFC9A7FF), // uva
  ];

  static const _cell = 40.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? const Color(0xFF241519) : const Color(0xFFFFE6EA),
    );
    final alpha = dark ? 0.32 : 0.55;
    final paint = Paint();
    for (var r = 0; r * _cell < size.height + _cell; r++) {
      for (var c = 0; c * _cell < size.width + _cell; c++) {
        // Posição sorteada por célula, sempre igual entre telas.
        final rng = math.Random(r * 733 + c * 97 + 3);
        if (rng.nextDouble() < 0.35) continue;
        final center = Offset(
          (c + rng.nextDouble()) * _cell,
          (r + rng.nextDouble()) * _cell,
        );
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(rng.nextDouble() * math.pi);
        paint.color = _sprinkles[rng.nextInt(_sprinkles.length)].withValues(
          alpha: alpha,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 13, height: 4.5),
            const Radius.circular(2.25),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(CandyBackgroundPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
