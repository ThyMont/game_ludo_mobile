import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';
import 'classic_style.dart' show centerTriangle;
import 'pawn_painter.dart';

/// Os quatro elementos, um para cada cor de jogador.
enum LudoElement {
  fire,
  air,
  earth,
  water;

  static LudoElement of(PlayerColor color) => switch (color) {
    PlayerColor.red => fire,
    PlayerColor.yellow => air,
    PlayerColor.green => earth,
    PlayerColor.blue => water,
  };
}

/// Elementos: cada cor é um elemento, com paleta, textura e símbolo
/// próprios. Fogo (chama, faíscas), Ar (redemoinho e brisa), Terra
/// (montanha, pedra rachada) e Água (ondas). Tabuleiro de pergaminho claro.
///
/// É um tema especial: liga e desliga em [BoardStyleId.elements].
class ElementsStyle extends BoardStyle {
  const ElementsStyle();

  static const _parchment = Color(0xFFF6EEDF);
  static const _cellTop = Color(0xFFFFFBF3);
  static const _cellEdge = Color(0xFFE3D5BB);
  static const _ink = Color(0xFF4A3424);
  static const _sparkle = Color(0xFFC9A86E);

  /// Tons de cada elemento: (principal, claro, escuro, apoio).
  static (Color, Color, Color, Color) tones(LudoElement e) => switch (e) {
    LudoElement.fire => (
      const Color(0xFFD23F2C),
      const Color(0xFFF39A45),
      const Color(0xFF7A1D14),
      const Color(0xFFE8642B),
    ),
    LudoElement.air => (
      const Color(0xFFE9AE33),
      const Color(0xFFFFE19A),
      const Color(0xFFA9661C),
      const Color(0xFF7EC3E8),
    ),
    LudoElement.earth => (
      const Color(0xFF4A8B3F),
      const Color(0xFFA9CB80),
      const Color(0xFF2B4E24),
      const Color(0xFF7A5A3A),
    ),
    LudoElement.water => (
      const Color(0xFF2E72C3),
      const Color(0xFF8FD0F0),
      const Color(0xFF163E72),
      const Color(0xFF4FA8DC),
    ),
  };

  @override
  BoardStyleId get id => BoardStyleId.elements;

  @override
  double get boardRadius => 18;

  @override
  List<BoxShadow> boardShadow(LudoPalette palette) => [
    BoxShadow(
      color: const Color(0xFF5A3A1E).withValues(alpha: 0.28),
      blurRadius: 20,
      offset: const Offset(0, 7),
    ),
  ];

  @override
  Color pieceColor(PlayerColor color) => tones(LudoElement.of(color)).$1;

  @override
  Color pipColor(PlayerColor color) =>
      color == PlayerColor.yellow ? const Color(0xFF5A3510) : Colors.white;

  @override
  Color edgeColor(LudoPalette palette) => const Color(0xFF6E4E32);

  @override
  TrailKind get trail => TrailKind.elements;

  @override
  Color effectColor(PlayerColor color, LudoPalette palette) =>
      pieceColor(color);

  @override
  CustomPainter? background(Brightness brightness) =>
      ElementsBackgroundPainter(dark: brightness == Brightness.dark);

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
    canvas.drawRect(Offset.zero & size, Paint()..color = _parchment);
    // O tabuleiro é girado na tela para a base da pessoa ficar embaixo à
    // direita. Símbolos e texturas giram de volta para ficarem de pé.
    final back = -(quarterTurns % 4) * math.pi / 2;
    void upright(Offset center, void Function() draw) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(back);
      canvas.translate(-center.dx, -center.dy);
      draw();
      canvas.restore();
    }

    void symbol(LudoElement e, Offset c, double r, Color color) =>
        upright(c, () => paintElementSymbol(canvas, e, c, r, color));

    final round = Radius.circular(cell * 0.18);
    RRect tile(int r, int c, Color top, Color edge, {Color? topEnd}) {
      final rect = Rect.fromLTWH(
        c * cell,
        r * cell,
        cell,
        cell,
      ).deflate(cell * 0.05);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.shift(Offset(0, cell * 0.06)), round),
        Paint()..color = edge,
      );
      final shape = RRect.fromRectAndRadius(rect, round);
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, topEnd ?? _shade(top, -0.04)],
          ).createShader(rect),
      );
      return shape;
    }

    for (final (r, c) in BoardGeometry.track) {
      tile(r, c, _cellTop, _cellEdge);
    }
    // Retas finais alternando dois tons do elemento; casa de saída com o
    // símbolo.
    for (final color in PlayerColor.values) {
      final e = LudoElement.of(color);
      final (main, _, dark, accent) = tones(e);
      final alt = e == LudoElement.air
          ? const Color(0xFFE48A2C)
          : e == LudoElement.earth
          ? accent
          : e == LudoElement.water
          ? accent
          : const Color(0xFFE8642B);
      for (var i = 0; i < 5; i++) {
        final (r, c) = BoardGeometry.homeColumnCell(color, i);
        final top = i.isEven ? main : alt;
        tile(r, c, top, _shade(top, -0.16));
      }
      final (sr, sc) = BoardGeometry.track[color.startSquare];
      tile(sr, sc, main, dark);
      symbol(
        e,
        Offset((sc + 0.5) * cell, (sr + 0.5) * cell),
        cell * 0.34,
        Colors.white,
      );
    }
    // Casas seguras: brilho de quatro pontas.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
      canvas.drawPath(
        _sparklePath(center, cell * 0.3),
        Paint()..color = _sparkle,
      );
    }

    // Bases: a textura do elemento, um cartão creme com o símbolo grande e
    // apagado, e os lugares das peças tracejados.
    for (final color in PlayerColor.values) {
      final e = LudoElement.of(color);
      final (main, light, dark, _) = tones(e);
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(
        c0 * cell,
        r0 * cell,
        cell * 6,
        cell * 6,
      ).deflate(cell * 0.1);
      final radius = Radius.circular(cell * 0.55);
      final corner = Radius.circular(
        math.max(cell * 0.35, boardRadius - cell * 0.1),
      );
      final shape = RRect.fromRectAndCorners(
        outer,
        topLeft: color == PlayerColor.red ? corner : radius,
        topRight: color == PlayerColor.green ? corner : radius,
        bottomRight: color == PlayerColor.yellow ? corner : radius,
        bottomLeft: color == PlayerColor.blue ? corner : radius,
      );
      canvas.drawRRect(
        shape.shift(Offset(0, cell * 0.08)),
        Paint()..color = dark,
      );
      canvas.save();
      canvas.clipRRect(shape);
      upright(outer.center, () => _paintTexture(canvas, e, outer, cell));
      canvas.restore();

      final inner = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.85),
        Radius.circular(cell * 0.6),
      );
      if (color == turn) {
        canvas.drawRRect(
          inner.inflate(cell * 0.3),
          Paint()
            ..color = light.withValues(alpha: 0.95)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.45),
        );
      }
      canvas.drawRRect(
        inner.shift(Offset(0, cell * 0.1)),
        Paint()..color = dark.withValues(alpha: 0.55),
      );
      final card = Color.lerp(_cellTop, light, 0.18)!;
      canvas.drawRRect(inner, Paint()..color = card);
      canvas.drawRRect(
        inner,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, cell * 0.08)
          ..color = dark.withValues(alpha: 0.8),
      );
      symbol(
        e,
        inner.outerRect.center,
        inner.outerRect.width * 0.36,
        main.withValues(alpha: 0.2),
      );
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        canvas.drawCircle(
          center,
          cell * 0.5,
          Paint()..color = main.withValues(alpha: 0.1),
        );
        _dashedCircle(
          canvas,
          center,
          cell * 0.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, cell * 0.05)
            ..strokeCap = StrokeCap.round
            ..color = main.withValues(alpha: 0.75),
        );
      }
    }

    // Centro: quatro triângulos e um medalhão com os quatro símbolos.
    final c = Offset(7.5 * cell, 7.5 * cell);
    for (final color in PlayerColor.values) {
      final (a, b) = centerTriangle(color);
      final path = Path()
        ..moveTo(a.dx * cell, a.dy * cell)
        ..lineTo(b.dx * cell, b.dy * cell)
        ..lineTo(c.dx, c.dy)
        ..close();
      final (main, light, _, _) = tones(LudoElement.of(color));
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.center,
            end: Alignment((a.dx + b.dx) / 2 - 7.5, (a.dy + b.dy) / 2 - 7.5),
            colors: [Color.lerp(main, light, 0.35)!, main],
          ).createShader(path.getBounds()),
      );
    }
    canvas.drawCircle(
      c + Offset(0, cell * 0.06),
      cell * 0.82,
      Paint()..color = _ink.withValues(alpha: 0.35),
    );
    canvas.drawCircle(c, cell * 0.8, Paint()..color = _cellTop);
    canvas.drawCircle(
      c,
      cell * 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.06)
        ..color = _ink.withValues(alpha: 0.6),
    );
    for (final (e, d) in [
      (LudoElement.fire, const Offset(-0.3, -0.3)),
      (LudoElement.earth, const Offset(0.3, -0.3)),
      (LudoElement.water, const Offset(-0.3, 0.3)),
      (LudoElement.air, const Offset(0.3, 0.3)),
    ]) {
      symbol(e, c + d * cell, cell * 0.2, tones(e).$1);
    }
  }

  /// Textura de cada elemento dentro do retângulo da base.
  void _paintTexture(Canvas canvas, LudoElement e, Rect r, double cell) {
    final (main, light, dark, accent) = tones(e);
    switch (e) {
      case LudoElement.fire:
        canvas.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [light, main, dark],
              stops: const [0, 0.55, 1],
            ).createShader(r),
        );
        // Faíscas: pontinhos claros espalhados.
        final rng = math.Random(11);
        final dot = Paint()..color = const Color(0xFFFFD9A0);
        for (var i = 0; i < 60; i++) {
          final p = Offset(
            r.left + rng.nextDouble() * r.width,
            r.top + rng.nextDouble() * r.height,
          );
          dot.color = const Color(0xFFFFD9A0)
              .withValues(alpha: 0.25 + rng.nextDouble() * 0.4);
          canvas.drawCircle(p, cell * (0.04 + rng.nextDouble() * 0.04), dot);
        }
      case LudoElement.air:
        canvas.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [light, main, dark],
              stops: const [0, 0.5, 1],
            ).createShader(r),
        );
        // Brisa: fileiras de traços ondulados claros e alguns azul-céu.
        final rng = math.Random(5);
        for (var row = 0; row < 9; row++) {
          final y = r.top + (row + 0.5) * r.height / 9;
          for (var k = 0; k < 3; k++) {
            final x = r.left + (k + rng.nextDouble() * 0.5) * r.width / 3;
            final sky = rng.nextDouble() < 0.25;
            _tilde(
              canvas,
              Offset(x, y),
              cell * 0.7,
              cell * 0.1,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeCap = StrokeCap.round
                ..strokeWidth = math.max(1, cell * 0.06)
                ..color = (sky ? accent : Colors.white).withValues(
                  alpha: sky ? 0.7 : 0.45,
                ),
            );
          }
        }
      case LudoElement.earth:
        canvas.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_shade(main, 0.04), main, accent],
              stops: const [0, 0.55, 1],
            ).createShader(r),
        );
        // Pedra rachada: uma malha de hexágonos irregulares.
        final crack = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, cell * 0.05)
          ..strokeJoin = StrokeJoin.round
          ..color = dark.withValues(alpha: 0.45);
        final h = cell * 0.75;
        final w = h * math.sqrt(3) / 2;
        final rng = math.Random(3);
        for (var row = -1; row * h * 0.75 < r.height + h; row++) {
          for (var col = -1; col * w < r.width + w; col++) {
            final cx = r.left + col * w + (row.isOdd ? w / 2 : 0);
            final cy = r.top + row * h * 0.75;
            final path = Path();
            for (var k = 0; k < 6; k++) {
              final a = math.pi / 6 + k * math.pi / 3;
              final j = 0.85 + rng.nextDouble() * 0.2;
              final p = Offset(
                cx + math.cos(a) * h / 2 * j,
                cy + math.sin(a) * h / 2 * j,
              );
              k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path..close(), crack);
          }
        }
      case LudoElement.water:
        canvas.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, main, dark],
              stops: const [0, 0.5, 1],
            ).createShader(r),
        );
        // Ondas: linhas onduladas de ponta a ponta.
        final wave = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, cell * 0.06)
          ..color = light.withValues(alpha: 0.5);
        final rows = 12;
        for (var row = 0; row < rows; row++) {
          final y = r.top + (row + 0.5) * r.height / rows;
          final path = Path()..moveTo(r.left, y);
          final step = cell * 0.5;
          for (var x = r.left; x < r.right; x += step) {
            final up = ((x - r.left) / step).round().isEven;
            path.quadraticBezierTo(
              x + step / 2,
              y + (up ? -1 : 1) * cell * 0.14,
              x + step,
              y,
            );
          }
          canvas.drawPath(path, wave);
        }
    }
  }

  static void _tilde(
    Canvas canvas,
    Offset start,
    double length,
    double amp,
    Paint paint,
  ) {
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        start.dx + length * 0.3,
        start.dy - amp * 2,
        start.dx + length * 0.7,
        start.dy + amp * 2,
        start.dx + length,
        start.dy,
      );
    canvas.drawPath(path, paint);
  }

  static void _dashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    const dashes = 14;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < dashes; i++) {
      final a = i * 2 * math.pi / dashes;
      canvas.drawArc(rect, a, math.pi / dashes, false, paint);
    }
  }

  static Path _sparklePath(Offset c, double r) {
    final s = r * 0.28;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + s * 0.4, c.dy - s * 0.4, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + s * 0.4, c.dy + s * 0.4, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - s * 0.4, c.dy + s * 0.4, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - s * 0.4, c.dy - s * 0.4, c.dx, c.dy - r)
      ..close();
  }

  @override
  Widget piece({
    required PlayerColor color,
    required double diameter,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  }) {
    final e = LudoElement.of(color);
    final (main, light, dark, _) = tones(e);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.35),
          radius: 0.95,
          colors: [light, main, dark],
          stops: const [0, 0.55, 1],
        ),
        border: Border.all(
          color: Colors.white,
          width: math.max(1.5, diameter * 0.07),
        ),
        boxShadow: [
          if (selectable) BoxShadow(color: light, spreadRadius: 2.5),
          BoxShadow(
            color: dark.withValues(alpha: 0.5),
            blurRadius: lifted ? 9 : diameter * 0.1,
            offset: Offset(0, lifted ? 5 : diameter * 0.08),
          ),
        ],
      ),
      child: CustomPaint(painter: ElementSymbolPainter(e, Colors.white)),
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
    foregroundPainter: _PawnBadge(LudoElement.of(color)),
  );
}

/// O símbolo do elemento no peão em pé, na cabeça.
class _PawnBadge extends CustomPainter {
  const _PawnBadge(this.element);

  final LudoElement element;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 26;
    final sy = size.height / 40;
    paintElementSymbol(
      canvas,
      element,
      Offset(13 * sx, 11.8 * sy),
      4.6 * sx,
      Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(_PawnBadge old) => old.element != element;
}

/// Desenha o símbolo de [element] centrado na caixa toda.
class ElementSymbolPainter extends CustomPainter {
  const ElementSymbolPainter(this.element, this.color, {this.scale = 0.3});

  final LudoElement element;
  final Color color;

  /// Raio do símbolo em fração do menor lado.
  final double scale;

  @override
  void paint(Canvas canvas, Size size) => paintElementSymbol(
    canvas,
    element,
    size.center(Offset.zero),
    size.shortestSide * scale,
    color,
  );

  @override
  bool shouldRepaint(ElementSymbolPainter old) =>
      old.element != element || old.color != color || old.scale != scale;
}

/// Símbolo próprio de cada elemento, de raio [r] em volta de [c]: chama,
/// redemoinho com brisa, montanha e ondas.
void paintElementSymbol(
  Canvas canvas,
  LudoElement element,
  Offset c,
  double r,
  Color color,
) {
  final fill = Paint()..color = color;
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = r * 0.22;
  Offset p(double x, double y) => Offset(c.dx + x * r, c.dy + y * r);
  switch (element) {
    case LudoElement.fire:
      // Gota invertida com uma língua de fogo saindo para o lado.
      final a = p(0.05, -1);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(
          p(0.2, -0.55).dx,
          p(0.2, -0.55).dy,
          p(0.75, -0.25).dx,
          p(0.75, -0.25).dy,
          p(0.72, 0.25).dx,
          p(0.72, 0.25).dy,
        )
        ..cubicTo(
          p(0.7, 0.75).dx,
          p(0.7, 0.75).dy,
          p(0.35, 1).dx,
          p(0.35, 1).dy,
          p(0, 1).dx,
          p(0, 1).dy,
        )
        ..cubicTo(
          p(-0.4, 1).dx,
          p(-0.4, 1).dy,
          p(-0.72, 0.72).dx,
          p(-0.72, 0.72).dy,
          p(-0.72, 0.28).dx,
          p(-0.72, 0.28).dy,
        )
        ..cubicTo(
          p(-0.72, -0.12).dx,
          p(-0.72, -0.12).dy,
          p(-0.45, -0.3).dx,
          p(-0.45, -0.3).dy,
          p(-0.38, -0.55).dx,
          p(-0.38, -0.55).dy,
        )
        ..cubicTo(
          p(-0.22, -0.3).dx,
          p(-0.22, -0.3).dy,
          p(-0.1, -0.25).dx,
          p(-0.1, -0.25).dy,
          p(-0.08, -0.4).dx,
          p(-0.08, -0.4).dy,
        )
        ..cubicTo(
          p(-0.05, -0.65).dx,
          p(-0.05, -0.65).dy,
          a.dx,
          a.dy,
          a.dx,
          a.dy,
        )
        ..close();
      canvas.drawPath(path, fill);
    case LudoElement.air:
      // Redemoinho em espiral e duas linhas de brisa embaixo.
      final spiral = Path();
      const turns = 1.6;
      const steps = 40;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final a = -math.pi / 2 + t * turns * 2 * math.pi;
        final rad = 0.08 + 0.55 * (1 - t);
        final q = p(math.cos(a) * rad, -0.25 + math.sin(a) * rad);
        i == 0 ? spiral.moveTo(q.dx, q.dy) : spiral.lineTo(q.dx, q.dy);
      }
      // Gira para a ponta de fora sair embaixo à direita, ligando à brisa.
      canvas.drawPath(spiral, stroke);
      final breeze = Path()
        ..moveTo(p(-0.85, 0.55).dx, p(-0.85, 0.55).dy)
        ..cubicTo(
          p(-0.3, 0.42).dx,
          p(-0.3, 0.42).dy,
          p(0.3, 0.68).dx,
          p(0.3, 0.68).dy,
          p(0.85, 0.5).dx,
          p(0.85, 0.5).dy,
        )
        ..moveTo(p(-0.6, 0.88).dx, p(-0.6, 0.88).dy)
        ..cubicTo(
          p(-0.15, 0.78).dx,
          p(-0.15, 0.78).dy,
          p(0.25, 0.98).dx,
          p(0.25, 0.98).dy,
          p(0.65, 0.85).dx,
          p(0.65, 0.85).dy,
        );
      canvas.drawPath(breeze, stroke);
    case LudoElement.earth:
      // Montanha de dois picos, o maior à direita, com neve no topo.
      final path = Path()
        ..moveTo(p(-1, 0.8).dx, p(-1, 0.8).dy)
        ..lineTo(p(-0.42, -0.2).dx, p(-0.42, -0.2).dy)
        ..lineTo(p(-0.12, 0.25).dx, p(-0.12, 0.25).dy)
        ..lineTo(p(0.32, -0.85).dx, p(0.32, -0.85).dy)
        ..lineTo(p(1, 0.8).dx, p(1, 0.8).dy)
        ..close();
      canvas.drawPath(path, fill);
    case LudoElement.water:
      // Três ondas que se curvam.
      final w = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.2;
      for (final y in [-0.55, 0.0, 0.55]) {
        final path = Path()..moveTo(p(-0.9, y).dx, p(-0.9, y).dy);
        path.cubicTo(
          p(-0.55, y - 0.38).dx,
          p(-0.55, y - 0.38).dy,
          p(-0.2, y - 0.38).dx,
          p(-0.2, y - 0.38).dy,
          p(0, y).dx,
          p(0, y).dy,
        );
        path.cubicTo(
          p(0.2, y + 0.38).dx,
          p(0.2, y + 0.38).dy,
          p(0.55, y + 0.38).dx,
          p(0.55, y + 0.38).dy,
          p(0.9, y).dx,
          p(0.9, y).dy,
        );
        canvas.drawPath(path, w);
      }
  }
}

/// Fundo dos Elementos: pergaminho (claro) ou noite morna (escuro) com os
/// quatro símbolos espalhados, bem apagados.
class ElementsBackgroundPainter extends CustomPainter {
  const ElementsBackgroundPainter({required this.dark});

  final bool dark;

  static const _cell = 64.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? const Color(0xFF1F1A1E) : const Color(0xFFF2E8D8),
    );
    final alpha = dark ? 0.16 : 0.14;
    for (var r = 0; r * _cell < size.height + _cell; r++) {
      for (var c = 0; c * _cell < size.width + _cell; c++) {
        final rng = math.Random(r * 911 + c * 131 + 5);
        if (rng.nextDouble() < 0.45) continue;
        final e = LudoElement.values[rng.nextInt(4)];
        final center = Offset(
          (c + 0.2 + rng.nextDouble() * 0.6) * _cell,
          (r + 0.2 + rng.nextDouble() * 0.6) * _cell,
        );
        final tone = ElementsStyle.tones(e);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate((rng.nextDouble() - 0.5) * 0.6);
        paintElementSymbol(
          canvas,
          e,
          Offset.zero,
          7 + rng.nextDouble() * 5,
          (dark ? tone.$2 : tone.$1).withValues(alpha: alpha),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(ElementsBackgroundPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
