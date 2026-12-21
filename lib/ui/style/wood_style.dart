import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';
import 'classic_style.dart' show centerTriangle;
import 'pawn_painter.dart';

/// Madeira: tabuleiro claro com veios, casas entalhadas, bases tingidas em
/// tons escuros de madeira e peças envernizadas.
class WoodStyle extends BoardStyle {
  const WoodStyle();

  static const _light = Color(0xFFEBCB98);
  static const _dark = Color(0xFFD8AA6C);
  static const _grain = Color(0xFFB8854F);
  static const _line = Color(0xFF9C7448);
  static const _cream = Color(0xFFF3E0BD);
  static const _slot = Color(0xFFE2C79A);
  static const _ink = Color(0xFF3B2414);

  @override
  BoardStyleId get id => BoardStyleId.wood;

  @override
  double get boardRadius => 18;

  @override
  List<BoxShadow> boardShadow(LudoPalette palette) => [
    BoxShadow(
      color: const Color(0xFF3C230F).withValues(alpha: 0.3),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  @override
  Color pieceColor(PlayerColor color) => switch (color) {
    PlayerColor.red => const Color(0xFF9A3232),
    PlayerColor.green => const Color(0xFF557341),
    PlayerColor.yellow => const Color(0xFFC9962E),
    PlayerColor.blue => const Color(0xFF2F6273),
  };

  @override
  CustomPainter? background(Brightness brightness) =>
      WoodBackgroundPainter(dark: brightness == Brightness.dark);

  @override
  Color pipColor(PlayerColor color) => _cream;

  @override
  Color edgeColor(LudoPalette palette) => const Color(0xFFB8854F);

  Color _tint(PlayerColor color) => switch (color) {
    PlayerColor.red => const Color(0xFFC98C7C),
    PlayerColor.green => const Color(0xFF9DAF83),
    PlayerColor.yellow => const Color(0xFFE2C37D),
    PlayerColor.blue => const Color(0xFF86A6AE),
  };

  @override
  TrailKind get trail => TrailKind.footprints;

  @override
  Color effectColor(PlayerColor color, LudoPalette palette) =>
      _shade(pieceColor(color), 0.12);

  static Color _shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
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
    final rect = Offset.zero & size;

    // Fundo de madeira clara com veios.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_light, _dark],
        ).createShader(rect),
    );
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..color = _grain.withValues(alpha: 0.25);
    final rng = math.Random(7);
    for (var y = 0.02; y < 1; y += 0.045 + rng.nextDouble() * 0.05) {
      final h = size.height * y;
      final wave = size.height * (0.006 + rng.nextDouble() * 0.012);
      grain.strokeWidth = 0.6 + rng.nextDouble() * 1.2;
      canvas.drawPath(
        Path()
          ..moveTo(0, h)
          ..cubicTo(
            size.width * 0.3,
            h + wave,
            size.width * 0.6,
            h - wave,
            size.width,
            h + wave * 0.5,
          ),
        grain,
      );
    }

    // Casas entalhadas: sombra em cima (mais funda) e luz embaixo.
    final round = Radius.circular(cell * 0.14);
    void carved(int r, int c, Color fill) {
      final box = Rect.fromLTWH(
        c * cell,
        r * cell,
        cell,
        cell,
      ).deflate(cell * 0.05);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box.shift(Offset(0, cell * 0.04)), round),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, round),
        Paint()..color = _line.withValues(alpha: 0.75),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(box.left, box.top + cell * 0.06, box.right, box.bottom),
          round,
        ),
        Paint()..color = fill,
      );
    }

    const cellFill = Color(0xFFF1D9AE);
    for (final (r, c) in BoardGeometry.track) {
      carved(r, c, cellFill);
    }
    for (final color in PlayerColor.values) {
      for (var i = 0; i < 5; i++) {
        final (r, c) = BoardGeometry.homeColumnCell(color, i);
        carved(r, c, _tint(color));
      }
      final (sr, sc) = BoardGeometry.track[color.startSquare];
      carved(sr, sc, pieceColor(color));
    }
    // Estrelas queimadas na madeira.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      final center = Offset((c + 0.5) * cell, (r + 0.5) * cell + cell * 0.03);
      final path = _star(center, cell * 0.3);
      canvas.drawPath(path, Paint()..color = _ink.withValues(alpha: 0.55));
    }

    // Bases: madeira tingida, com uma placa clara elevada e furos.
    for (final color in PlayerColor.values) {
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(
        c0 * cell,
        r0 * cell,
        cell * 6,
        cell * 6,
      ).deflate(cell * 0.1);
      // O canto que encosta no canto do tabuleiro acompanha a curva dele,
      // para a borda da base não ser cortada.
      final radius = Radius.circular(cell * 0.45);
      final corner = Radius.circular(
        math.max(cell * 0.45, boardRadius - cell * 0.1),
      );
      final shape = RRect.fromRectAndCorners(
        outer,
        topLeft: color == PlayerColor.red ? corner : radius,
        topRight: color == PlayerColor.green ? corner : radius,
        bottomRight: color == PlayerColor.yellow ? corner : radius,
        bottomLeft: color == PlayerColor.blue ? corner : radius,
      );
      final stain = pieceColor(color);
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_shade(stain, 0.06), _shade(stain, -0.1)],
          ).createShader(outer),
      );
      // Veios por cima do tingido.
      canvas.save();
      canvas.clipRRect(shape);
      final dark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.12);
      for (var k = 1; k < 9; k++) {
        final y = outer.top + outer.height * k / 9;
        canvas.drawPath(
          Path()
            ..moveTo(outer.left, y)
            ..quadraticBezierTo(
              outer.center.dx,
              y + cell * (k.isEven ? 0.18 : -0.18),
              outer.right,
              y,
            ),
          dark,
        );
      }
      canvas.restore();

      final inner = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.9),
        Radius.circular(cell * 0.7),
      );
      if (color == turn) {
        canvas.drawRRect(
          inner.inflate(cell * 0.25),
          Paint()
            ..color = const Color(0xFFFFF3D6).withValues(alpha: 0.75)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.4),
        );
      }
      canvas.drawRRect(
        inner.shift(Offset(0, cell * 0.12)),
        Paint()
          ..color = const Color(0xFF3C230F).withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.12),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8EAD0), _cream],
          ).createShader(inner.outerRect),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = _line,
      );
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        final hole = Rect.fromCircle(center: center, radius: cell * 0.55);
        canvas.drawCircle(
          center,
          cell * 0.55,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, -0.4),
              radius: 0.8,
              colors: [_shade(_slot, -0.18), _slot, _shade(_slot, 0.04)],
              stops: const [0, 0.7, 1],
            ).createShader(hole),
        );
        canvas.drawCircle(
          center,
          cell * 0.55,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xFFB08758),
        );
      }
    }

    // Centro em pirâmide de madeira tingida.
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
        Paint()..color = _shade(pieceColor(color), lit ? 0.06 : -0.08),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeJoin = StrokeJoin.round
          ..color = _cream.withValues(alpha: 0.7),
      );
    }
  }

  Path _star(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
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
    final base = pieceColor(color);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Verniz: brilho em cima à esquerda, escurecendo para a borda.
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.9,
          colors: [
            Color.lerp(base, Colors.white, 0.45)!,
            base,
            const Color(0xFF2A1A0E),
          ],
          stops: const [0, 0.4, 1],
        ),
        border: Border.all(color: _ink.withValues(alpha: 0.55), width: 1.2),
        boxShadow: [
          if (selectable)
            BoxShadow(color: effectColor(color, palette), spreadRadius: 2.5),
          BoxShadow(
            color: const Color(0xFF3C230F).withValues(alpha: 0.4),
            blurRadius: lifted ? 9 : diameter * 0.08,
            offset: Offset(0, lifted ? 5 : diameter * 0.07),
          ),
        ],
      ),
      // Anel do torneado no meio da ficha.
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.45,
          heightFactor: 0.45,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1,
              ),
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
    painter: PawnPainter(pieceColor(color), lifted: lifted),
  );
}

/// Tábuas de madeira atrás da tela: nogueira escura no tema escuro e
/// madeira clara, quase crua, no tema claro.
class WoodBackgroundPainter extends CustomPainter {
  const WoodBackgroundPainter({required this.dark});

  final bool dark;

  static const _plank = 72.0;

  @override
  void paint(Canvas canvas, Size size) {
    final base = dark ? const Color(0xFF3A2617) : const Color(0xFFEADBC1);
    final shade = dark ? const Color(0xFF2B1B0F) : const Color(0xFFDCC7A4);
    final grain = dark ? const Color(0xFF4E3420) : const Color(0xFFCDB38A);
    final seam = dark ? const Color(0xFF1C110A) : const Color(0xFFB99C70);
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final rows = (size.height / _plank).ceil();
    for (var r = 0; r < rows; r++) {
      final rng = math.Random(31 + r * 17);
      final top = r * _plank;
      final rect = Rect.fromLTWH(0, top, size.width, _plank);
      // Cada tábua tem um tom levemente diferente.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(base, shade, rng.nextDouble() * 0.5)!,
              Color.lerp(base, shade, 0.4 + rng.nextDouble() * 0.6)!,
            ],
          ).createShader(rect),
      );
      // Veios ondulados ao longo da tábua.
      final grainPaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = grain.withValues(alpha: 0.7);
      for (var g = 0; g < 7; g++) {
        final y = top + 6 + rng.nextDouble() * (_plank - 12);
        final amp = 1.5 + rng.nextDouble() * 3;
        final wave = 120 + rng.nextDouble() * 160;
        final phase = rng.nextDouble() * math.pi * 2;
        final path = Path()..moveTo(0, y);
        for (var x = 0.0; x <= size.width; x += 8) {
          path.lineTo(x, y + math.sin(x / wave * math.pi * 2 + phase) * amp);
        }
        grainPaint.strokeWidth = 0.6 + rng.nextDouble() * 0.9;
        canvas.drawPath(path, grainPaint);
      }
      // Um nó de vez em quando.
      if (rng.nextDouble() < 0.45) {
        final c = Offset(
          rng.nextDouble() * size.width,
          top + _plank * (0.3 + rng.nextDouble() * 0.4),
        );
        for (var k = 3; k >= 1; k--) {
          canvas.drawOval(
            Rect.fromCenter(center: c, width: 9.0 * k + 4, height: 4.0 * k + 2),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = grain,
          );
        }
        canvas.drawOval(
          Rect.fromCenter(center: c, width: 6, height: 3),
          Paint()..color = seam.withValues(alpha: 0.7),
        );
      }
      // Emendas: entre tábuas e uma de topo em posição aleatória.
      canvas.drawRect(
        Rect.fromLTWH(0, top, size.width, 1.5),
        Paint()..color = seam,
      );
      final joint = rng.nextDouble() * size.width;
      canvas.drawRect(
        Rect.fromLTWH(joint, top, 1.5, _plank),
        Paint()..color = seam.withValues(alpha: 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(WoodBackgroundPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
