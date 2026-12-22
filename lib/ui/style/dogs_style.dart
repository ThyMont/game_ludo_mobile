import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';
import 'classic_style.dart' show centerTriangle;
import 'pawn_painter.dart';

/// O cachorro de cada cor: pelagem própria, com a coleira (o fundo da
/// peça) na cor do jogador.
enum DogBreed {
  /// Vira-lata caramelo (vermelho).
  caramel,

  /// Dourado de pelo claro (amarelo).
  golden,

  /// Branco com pintas pretas (verde).
  spotted,

  /// Cinza e branco de olhos azuis, orelhas em pé (azul).
  husky;

  static DogBreed of(PlayerColor color) => switch (color) {
    PlayerColor.red => caramel,
    PlayerColor.yellow => golden,
    PlayerColor.green => spotted,
    PlayerColor.blue => husky,
  };

  /// Tons da pelagem: (pelo, orelha, focinho).
  (Color, Color, Color) get coat => switch (this) {
    caramel => (
      const Color(0xFFD08F4E),
      const Color(0xFF9A5B2A),
      const Color(0xFFF7E2C2),
    ),
    golden => (
      const Color(0xFFEBC27A),
      const Color(0xFFC88E3F),
      const Color(0xFFFFF1D6),
    ),
    spotted => (
      const Color(0xFFFBF8F2),
      const Color(0xFF2E2A28),
      const Color(0xFFFFFFFF),
    ),
    husky => (
      const Color(0xFF8D97A8),
      const Color(0xFF5C6577),
      const Color(0xFFFFFFFF),
    ),
  };
}

/// Cães: um parque de cachorros. Cada cor é um cachorro (peças com
/// carinha), bases são caminhas sobre mantas xadrez, casas seguras têm um
/// osso, as retas finais têm patinhas indo para o centro e o centro é a
/// tigela de ração.
class DogsStyle extends BoardStyle {
  const DogsStyle();

  static const _board = Color(0xFFFBF3E4);
  static const _cellTop = Color(0xFFFFFCF6);
  static const _cellEdge = Color(0xFFE6D6BC);
  static const _ink = Color(0xFF4B3526);
  static const _bone = Color(0xFFDDBF94);

  /// Tons de cada cor: (principal, claro, escuro).
  static (Color, Color, Color) tones(PlayerColor color) => switch (color) {
    PlayerColor.red => (
      const Color(0xFFE2584B),
      const Color(0xFFF7A08E),
      const Color(0xFF8E2A22),
    ),
    PlayerColor.green => (
      const Color(0xFF45A86E),
      const Color(0xFFA6DDB6),
      const Color(0xFF225E3C),
    ),
    PlayerColor.yellow => (
      const Color(0xFFF1B533),
      const Color(0xFFFFE19A),
      const Color(0xFF9C6A12),
    ),
    PlayerColor.blue => (
      const Color(0xFF3F80D8),
      const Color(0xFF9FC6F5),
      const Color(0xFF1E4682),
    ),
  };

  @override
  BoardStyleId get id => BoardStyleId.dogs;

  @override
  double get boardRadius => 20;

  @override
  List<BoxShadow> boardShadow(LudoPalette palette) => [
    BoxShadow(
      color: const Color(0xFF5A3A1E).withValues(alpha: 0.26),
      blurRadius: 20,
      offset: const Offset(0, 7),
    ),
  ];

  @override
  Color pieceColor(PlayerColor color) => tones(color).$1;

  @override
  Color pipColor(PlayerColor color) =>
      color == PlayerColor.yellow ? const Color(0xFF5A3A10) : Colors.white;

  @override
  Color edgeColor(LudoPalette palette) => const Color(0xFF8A6442);

  @override
  TrailKind get trail => TrailKind.paws;

  @override
  Color effectColor(PlayerColor color, LudoPalette palette) =>
      pieceColor(color);

  @override
  CustomPainter? background(Brightness brightness) =>
      DogsBackgroundPainter(dark: brightness == Brightness.dark);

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
    canvas.drawRect(Offset.zero & size, Paint()..color = _board);
    // O tabuleiro gira na tela; as patinhas soltas giram de volta para
    // ficarem de pé.
    final back = -(quarterTurns % 4) * math.pi / 2;
    void upright(Offset center, void Function() draw) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(back);
      canvas.translate(-center.dx, -center.dy);
      draw();
      canvas.restore();
    }

    final round = Radius.circular(cell * 0.2);
    void tile(int r, int c, Color top, Color edge) {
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
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, round),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, _shade(top, -0.04)],
          ).createShader(rect),
      );
    }

    Offset centerOf((int, int) rc) =>
        Offset((rc.$2 + 0.5) * cell, (rc.$1 + 0.5) * cell);

    for (final (r, c) in BoardGeometry.track) {
      tile(r, c, _cellTop, _cellEdge);
    }

    // Retas finais: dois tons da cor, com patinhas andando para o centro.
    for (final color in PlayerColor.values) {
      final (main, light, dark) = tones(color);
      for (var i = 0; i < 5; i++) {
        final rc = BoardGeometry.homeColumnCell(color, i);
        final top = i.isEven ? main : Color.lerp(main, light, 0.45)!;
        tile(rc.$1, rc.$2, top, _shade(top, -0.16));
        final at = centerOf(rc);
        final next = i < 4
            ? centerOf(BoardGeometry.homeColumnCell(color, i + 1))
            : const Offset(7.5, 7.5) * cell;
        final dir = next - at;
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(math.atan2(dir.dy, dir.dx) + math.pi / 2);
        paintPaw(
          canvas,
          Offset(cell * (i.isEven ? -0.1 : 0.1), 0),
          cell * 0.26,
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
        canvas.restore();
      }
      // Casa de saída: a cor do jogador com uma pata branca.
      final start = BoardGeometry.track[color.startSquare];
      tile(start.$1, start.$2, main, dark);
      final at = centerOf(start);
      upright(
        at,
        () => paintPaw(canvas, at, cell * 0.32, Paint()..color = Colors.white),
      );
    }

    // Casas seguras: um ossinho.
    for (final square in starSquares) {
      final at = centerOf(BoardGeometry.track[square]);
      paintBone(canvas, at, cell * 0.7, -math.pi / 4, Paint()..color = _bone);
    }

    // Bases: manta xadrez na cor do jogador e uma caminha fofa em cima.
    for (final color in PlayerColor.values) {
      final (main, light, dark) = tones(color);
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
      _paintPlaid(canvas, outer, cell, main, light, dark);
      canvas.restore();

      // Caminha: borda gorda (o rolo) e almofada clara no meio.
      final bed = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.6),
        Radius.circular(cell * 1.1),
      );
      if (color == turn) {
        canvas.drawRRect(
          bed.inflate(cell * 0.3),
          Paint()
            ..color = light.withValues(alpha: 0.95)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.45),
        );
      }
      canvas.drawRRect(
        bed.shift(Offset(0, cell * 0.14)),
        Paint()..color = dark.withValues(alpha: 0.6),
      );
      final bolster = Color.lerp(main, Colors.white, 0.15)!;
      canvas.drawRRect(
        bed,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(bolster, Colors.white, 0.25)!, bolster],
          ).createShader(bed.outerRect),
      );
      final cushion = RRect.fromRectAndRadius(
        bed.outerRect.deflate(cell * 0.38),
        Radius.circular(cell * 0.8),
      );
      canvas.drawRRect(
        cushion.shift(Offset(0, -cell * 0.04)),
        Paint()..color = _shade(bolster, -0.12),
      );
      canvas.drawRRect(
        cushion.shift(Offset(0, cell * 0.04)),
        Paint()..color = Color.lerp(_cellTop, light, 0.25)!,
      );
      final pad = cushion.outerRect.center;
      upright(
        pad,
        () => paintPaw(
          canvas,
          pad,
          cushion.outerRect.width * 0.3,
          Paint()..color = main.withValues(alpha: 0.14),
        ),
      );
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        canvas.drawCircle(
          center,
          cell * 0.48,
          Paint()..color = dark.withValues(alpha: 0.12),
        );
        canvas.drawCircle(
          center,
          cell * 0.48,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, cell * 0.05)
            ..color = main.withValues(alpha: 0.6),
        );
      }
    }

    // Centro: quatro triângulos e a tigela de ração com um osso.
    final c = const Offset(7.5, 7.5) * cell;
    for (final color in PlayerColor.values) {
      final (a, b) = centerTriangle(color);
      final path = Path()
        ..moveTo(a.dx * cell, a.dy * cell)
        ..lineTo(b.dx * cell, b.dy * cell)
        ..lineTo(c.dx, c.dy)
        ..close();
      final (main, light, _) = tones(color);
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
      c + Offset(0, cell * 0.08),
      cell * 0.86,
      Paint()..color = _ink.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      c,
      cell * 0.84,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFB7C3D0), Color(0xFF8592A3)],
        ).createShader(Rect.fromCircle(center: c, radius: cell * 0.84)),
    );
    canvas.drawCircle(c, cell * 0.6, Paint()..color = const Color(0xFF6F5034));
    final rng = math.Random(4);
    for (var i = 0; i < 9; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final d = rng.nextDouble() * cell * 0.4;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * d,
        cell * 0.09,
        Paint()..color = const Color(0xFFA8753F),
      );
    }
    paintBone(
      canvas,
      c,
      cell * 0.95,
      -math.pi / 5,
      Paint()..color = const Color(0xFFFFF4E0),
    );
  }

  /// Manta xadrez: faixas claras e escuras cruzadas sobre a cor.
  void _paintPlaid(
    Canvas canvas,
    Rect r,
    double cell,
    Color main,
    Color light,
    Color dark,
  ) {
    canvas.drawRect(r, Paint()..color = main);
    final band = cell * 0.9;
    final wide = Paint()..color = dark.withValues(alpha: 0.22);
    final thin = Paint()..color = light.withValues(alpha: 0.45);
    for (var x = r.left; x < r.right; x += band * 2) {
      canvas.drawRect(Rect.fromLTWH(x, r.top, band, r.height), wide);
      canvas.drawRect(
        Rect.fromLTWH(x + band * 1.4, r.top, cell * 0.12, r.height),
        thin,
      );
    }
    for (var y = r.top; y < r.bottom; y += band * 2) {
      canvas.drawRect(Rect.fromLTWH(r.left, y, r.width, band), wide);
      canvas.drawRect(
        Rect.fromLTWH(r.left, y + band * 1.4, r.width, cell * 0.12),
        thin,
      );
    }
  }

  @override
  Widget piece({
    required PlayerColor color,
    required double diameter,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  }) {
    final (main, light, dark) = tones(color);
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
          width: math.max(1.5, diameter * 0.06),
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
      child: CustomPaint(painter: DogFacePainter(DogBreed.of(color))),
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
    foregroundPainter: _PawnFace(DogBreed.of(color)),
  );
}

/// A carinha do cachorro na cabeça do peão em pé.
class _PawnFace extends CustomPainter {
  const _PawnFace(this.breed);

  final DogBreed breed;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 26;
    final sy = size.height / 40;
    paintDogFace(canvas, breed, Offset(13 * sx, 11.5 * sy), 6.4 * sx);
  }

  @override
  bool shouldRepaint(_PawnFace old) => old.breed != breed;
}

/// Desenha a carinha de [breed] centrada na caixa.
class DogFacePainter extends CustomPainter {
  const DogFacePainter(this.breed, {this.scale = 0.42});

  final DogBreed breed;

  /// Raio da carinha em fração do menor lado.
  final double scale;

  @override
  void paint(Canvas canvas, Size size) => paintDogFace(
    canvas,
    breed,
    size.center(Offset.zero),
    size.shortestSide * scale,
  );

  @override
  bool shouldRepaint(DogFacePainter old) =>
      old.breed != breed || old.scale != scale;
}

/// Carinha de cachorro de raio [r] em volta de [c]: orelhas, cabeça,
/// focinho claro, nariz, olhos e a linguinha de fora.
void paintDogFace(Canvas canvas, DogBreed breed, Offset c, double r) {
  final (fur, ear, muzzle) = breed.coat;
  Offset p(double x, double y) => Offset(c.dx + x * r, c.dy + y * r);
  final earPaint = Paint()..color = ear;
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.06
    ..color = const Color(0xFF3A2618).withValues(alpha: 0.35);

  // Orelhas: caídas nos três primeiros, em pé no de olhos azuis.
  if (breed == DogBreed.husky) {
    for (final s in [-1.0, 1.0]) {
      final path = Path()
        ..moveTo(p(s * 0.72, -0.1).dx, p(s * 0.72, -0.1).dy)
        ..lineTo(p(s * 0.62, -0.95).dx, p(s * 0.62, -0.95).dy)
        ..lineTo(p(s * 0.12, -0.55).dx, p(s * 0.12, -0.55).dy)
        ..close();
      canvas.drawPath(path, earPaint);
      final inner = Path()
        ..moveTo(p(s * 0.6, -0.3).dx, p(s * 0.6, -0.3).dy)
        ..lineTo(p(s * 0.58, -0.75).dx, p(s * 0.58, -0.75).dy)
        ..lineTo(p(s * 0.3, -0.52).dx, p(s * 0.3, -0.52).dy)
        ..close();
      canvas.drawPath(inner, Paint()..color = const Color(0xFFF3C6C6));
    }
  } else {
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(p(s * 0.66, -0.05).dx, p(s * 0.66, -0.05).dy);
      canvas.rotate(s * 0.35);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, r * 0.12),
          width: r * 0.48,
          height: r * 0.92,
        ),
        earPaint,
      );
      canvas.restore();
    }
  }

  // Cabeça.
  final head = Rect.fromCenter(
    center: p(0, 0.02),
    width: r * 1.42,
    height: r * 1.34,
  );
  canvas.drawOval(head, Paint()..color = fur);
  canvas.save();
  canvas.clipPath(Path()..addOval(head));
  switch (breed) {
    case DogBreed.spotted:
      final spot = Paint()..color = ear;
      for (final (x, y, s) in [
        (-0.42, -0.42, 0.16),
        (0.38, -0.5, 0.11),
        (0.55, 0.05, 0.13),
        (-0.6, 0.18, 0.1),
        (0.05, -0.62, 0.08),
      ]) {
        canvas.drawCircle(p(x, y), r * s, spot);
      }
    case DogBreed.husky:
      // Máscara branca: testa em V e bochechas.
      final mask = Path()
        ..moveTo(p(-0.75, 0.75).dx, p(-0.75, 0.75).dy)
        ..lineTo(p(-0.7, 0.05).dx, p(-0.7, 0.05).dy)
        ..quadraticBezierTo(
          p(-0.3, -0.05).dx,
          p(-0.3, -0.05).dy,
          p(-0.1, -0.5).dx,
          p(-0.1, -0.5).dy,
        )
        ..lineTo(p(0, -0.6).dx, p(0, -0.6).dy)
        ..lineTo(p(0.1, -0.5).dx, p(0.1, -0.5).dy)
        ..quadraticBezierTo(
          p(0.3, -0.05).dx,
          p(0.3, -0.05).dy,
          p(0.7, 0.05).dx,
          p(0.7, 0.05).dy,
        )
        ..lineTo(p(0.75, 0.75).dx, p(0.75, 0.75).dy)
        ..close();
      canvas.drawPath(mask, Paint()..color = muzzle);
    case DogBreed.caramel:
    case DogBreed.golden:
      // Testa um pouco mais clara.
      canvas.drawOval(
        Rect.fromCenter(center: p(0, -0.35), width: r * 0.5, height: r * 0.7),
        Paint()..color = Color.lerp(fur, muzzle, 0.35)!,
      );
  }
  canvas.restore();
  canvas.drawOval(head, outline);

  // Focinho claro.
  canvas.drawOval(
    Rect.fromCenter(center: p(0, 0.34), width: r * 0.86, height: r * 0.58),
    Paint()..color = muzzle,
  );
  // Linguinha.
  canvas.drawOval(
    Rect.fromCenter(center: p(0.06, 0.6), width: r * 0.24, height: r * 0.26),
    Paint()..color = const Color(0xFFF07A8A),
  );
  // Boca.
  final mouth = Path()
    ..moveTo(p(-0.2, 0.42).dx, p(-0.2, 0.42).dy)
    ..quadraticBezierTo(
      p(-0.1, 0.54).dx,
      p(-0.1, 0.54).dy,
      p(0, 0.42).dx,
      p(0, 0.42).dy,
    )
    ..quadraticBezierTo(
      p(0.1, 0.54).dx,
      p(0.1, 0.54).dy,
      p(0.2, 0.42).dx,
      p(0.2, 0.42).dy,
    );
  canvas.drawPath(
    mouth,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.06
      ..color = const Color(0xFF2B1C14),
  );
  // Nariz.
  canvas.drawOval(
    Rect.fromCenter(center: p(0, 0.2), width: r * 0.3, height: r * 0.2),
    Paint()..color = const Color(0xFF231712),
  );
  canvas.drawCircle(
    p(-0.05, 0.16),
    r * 0.04,
    Paint()..color = Colors.white.withValues(alpha: 0.7),
  );
  // Olhos (azuis no de orelhas em pé).
  final eye = breed == DogBreed.husky
      ? const Color(0xFF3A8FE0)
      : const Color(0xFF231712);
  for (final s in [-1.0, 1.0]) {
    canvas.drawCircle(p(s * 0.28, -0.1), r * 0.1, Paint()..color = eye);
    if (breed == DogBreed.husky) {
      canvas.drawCircle(
        p(s * 0.28, -0.1),
        r * 0.05,
        Paint()..color = const Color(0xFF14233A),
      );
    }
    canvas.drawCircle(
      p(s * 0.28 - 0.03, -0.14),
      r * 0.035,
      Paint()..color = Colors.white,
    );
  }
}

/// Pata (almofada e quatro dedos) de raio [r], de pé, em volta de [c].
void paintPaw(Canvas canvas, Offset c, double r, Paint paint) {
  final pad = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, r * 0.32),
          width: r * 1.05,
          height: r * 0.82,
        ),
        Radius.circular(r * 0.4),
      ),
    );
  canvas.drawPath(pad, paint);
  for (final (x, y, w, h) in [
    (-0.62, -0.18, 0.34, 0.44),
    (-0.22, -0.62, 0.34, 0.46),
    (0.22, -0.62, 0.34, 0.46),
    (0.62, -0.18, 0.34, 0.44),
  ]) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(x * r, y * r),
        width: w * r,
        height: h * r,
      ),
      paint,
    );
  }
}

/// Ossinho de comprimento [length] em volta de [c], girado [angle].
void paintBone(
  Canvas canvas,
  Offset c,
  double length,
  double angle,
  Paint paint,
) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  final half = length / 2;
  final knob = length * 0.15;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: length * 0.75,
        height: knob * 1.15,
      ),
      Radius.circular(knob * 0.5),
    ),
    paint,
  );
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(sx * (half - knob), sy * knob * 0.68),
        knob,
        paint,
      );
    }
  }
  canvas.restore();
}

/// Fundo dos Cães: creme (claro) ou chocolate (escuro) com patinhas e
/// ossinhos espalhados, bem apagados.
class DogsBackgroundPainter extends CustomPainter {
  const DogsBackgroundPainter({required this.dark});

  final bool dark;

  static const _cell = 60.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? const Color(0xFF221B18) : const Color(0xFFF5ECDD),
    );
    final colors = PlayerColor.values
        .map((c) => DogsStyle.tones(c).$1)
        .toList();
    final alpha = dark ? 0.16 : 0.13;
    for (var r = 0; r * _cell < size.height + _cell; r++) {
      for (var c = 0; c * _cell < size.width + _cell; c++) {
        final rng = math.Random(r * 733 + c * 151 + 9);
        if (rng.nextDouble() < 0.4) continue;
        final center = Offset(
          (c + 0.2 + rng.nextDouble() * 0.6) * _cell,
          (r + 0.2 + rng.nextDouble() * 0.6) * _cell,
        );
        final paint = Paint()
          ..color = colors[rng.nextInt(4)].withValues(alpha: alpha);
        final angle = (rng.nextDouble() - 0.5) * 1.2;
        if (rng.nextDouble() < 0.7) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(angle);
          paintPaw(canvas, Offset.zero, 8 + rng.nextDouble() * 4, paint);
          canvas.restore();
        } else {
          paintBone(canvas, center, 20 + rng.nextDouble() * 8, angle, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(DogsBackgroundPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
