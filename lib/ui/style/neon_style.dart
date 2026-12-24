import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../board_geometry.dart';
import '../colors.dart';
import 'board_style.dart';
import 'classic_style.dart' show centerTriangle;
import 'pawn_painter.dart';

/// Neon: o tabuleiro é uma tela escura com traços de luz nas cores dos
/// jogadores. No tema claro a tela continua escura (é ela que acende), e o
/// que fica claro é a sala em volta: fundo lilás com brilho colorido.
class NeonStyle extends BoardStyle {
  const NeonStyle();

  static const _screen = Color(0xFF0C0B20);
  static const _screenLit = Color(0xFF19163F);
  static const _wire = Color(0xFF8C86FF);
  static const _white = Color(0xFFF2F0FF);

  static bool _isDark(LudoPalette palette) =>
      palette.surface.computeLuminance() < 0.5;

  @override
  BoardStyleId get id => BoardStyleId.neon;

  @override
  double get boardRadius => 18;

  @override
  List<BoxShadow> boardShadow(LudoPalette palette) => _isDark(palette)
      ? [
          BoxShadow(
            color: const Color(0xFF7A5CFF).withValues(alpha: 0.45),
            blurRadius: 26,
          ),
        ]
      : [
          BoxShadow(
            color: const Color(0xFFFF3D9A).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(-6, 6),
          ),
          BoxShadow(
            color: const Color(0xFF2FD8FF).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(6, -4),
          ),
          BoxShadow(
            color: const Color(0xFF1A1440).withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ];

  @override
  Color pieceColor(PlayerColor color) => switch (color) {
    PlayerColor.red => const Color(0xFFFF3D7F),
    PlayerColor.green => const Color(0xFF3DFF95),
    PlayerColor.yellow => const Color(0xFFFFE14D),
    PlayerColor.blue => const Color(0xFF3DD2FF),
  };

  @override
  Color pipColor(PlayerColor color) => _screen;

  @override
  Color edgeColor(LudoPalette palette) => const Color(0xFF2C2470);

  /// Lateral escura, só com um reflexo da cor: quem acende é o filete.
  @override
  Color baseSideColor(PlayerColor color, LudoPalette palette) =>
      Color.lerp(_screenLit, pieceColor(color), 0.42)!;

  @override
  Color baseRimColor(PlayerColor color, LudoPalette palette) =>
      pieceColor(color);

  @override
  TrailKind get trail => TrailKind.light;

  @override
  Color effectColor(PlayerColor color, LudoPalette palette) =>
      pieceColor(color);

  @override
  CustomPainter? background(Brightness brightness) =>
      NeonBackgroundPainter(dark: brightness == Brightness.dark);

  /// Traço de luz: um halo borrado e, por cima, a linha nítida.
  static void _glow(
    Canvas canvas,
    Path path,
    Color color,
    double width, {
    double halo = 1,
  }) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 2.2
        ..color = color.withValues(alpha: 0.55 * halo)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.6),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = color,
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
    final rect = Offset.zero & size;

    // A tela: escura, um pouco mais acesa no meio.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.75,
          colors: [_screenLit, _screen],
        ).createShader(rect),
    );

    final round = Radius.circular(cell * 0.18);
    RRect box(int r, int c) => RRect.fromRectAndRadius(
      Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(cell * 0.1),
      round,
    );

    // Casas do percurso: só o contorno, em lilás apagado.
    final wire = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, cell * 0.045)
      ..color = _wire.withValues(alpha: 0.45);
    for (final (r, c) in BoardGeometry.track) {
      canvas.drawRRect(box(r, c), Paint()..color = const Color(0xFF15133A));
      canvas.drawRRect(box(r, c), wire);
    }

    // Retas de chegada e casa de saída acesas na cor de cada um.
    for (final color in PlayerColor.values) {
      final neon = pieceColor(color);
      for (var i = 0; i < 5; i++) {
        final (r, c) = BoardGeometry.homeColumnCell(color, i);
        canvas.drawRRect(
          box(r, c),
          Paint()..color = neon.withValues(alpha: 0.16),
        );
        _glow(
          canvas,
          Path()..addRRect(box(r, c)),
          neon,
          cell * 0.06,
          halo: 0.6,
        );
      }
      final (sr, sc) = BoardGeometry.track[color.startSquare];
      canvas.drawRRect(
        box(sr, sc),
        Paint()..color = neon.withValues(alpha: 0.55),
      );
      _glow(canvas, Path()..addRRect(box(sr, sc)), neon, cell * 0.07);
    }

    // Estrelas desenhadas a luz branca.
    for (final square in starSquares) {
      final (r, c) = BoardGeometry.track[square];
      final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
      _glow(canvas, _star(center, cell * 0.28), _white, cell * 0.05, halo: 0.7);
    }

    // Bases: moldura de luz, painel escuro e anéis para as peças.
    for (final color in PlayerColor.values) {
      final neon = pieceColor(color);
      final lit = color == turn;
      final (r0, c0) = BoardGeometry.baseOrigin(color);
      final outer = Rect.fromLTWH(
        c0 * cell,
        r0 * cell,
        cell * 6,
        cell * 6,
      ).deflate(cell * 0.22);
      final radius = Radius.circular(cell * 0.5);
      final corner = Radius.circular(
        math.max(cell * 0.5, boardRadius - cell * 0.22),
      );
      final shape = RRect.fromRectAndCorners(
        outer,
        topLeft: color == PlayerColor.red ? corner : radius,
        topRight: color == PlayerColor.green ? corner : radius,
        bottomRight: color == PlayerColor.yellow ? corner : radius,
        bottomLeft: color == PlayerColor.blue ? corner : radius,
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = RadialGradient(
            radius: 0.8,
            colors: [
              neon.withValues(alpha: lit ? 0.32 : 0.12),
              neon.withValues(alpha: lit ? 0.12 : 0.04),
            ],
          ).createShader(outer),
      );
      _glow(
        canvas,
        Path()..addRRect(shape),
        neon,
        cell * (lit ? 0.12 : 0.08),
        halo: lit ? 1.4 : 0.9,
      );

      final inner = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.78),
        Radius.circular(cell * 0.6),
      );
      canvas.drawRRect(inner, Paint()..color = _screen);
      _glow(canvas, Path()..addRRect(inner), neon, cell * 0.04, halo: 0.5);
      for (var i = 0; i < piecesPerPlayer; i++) {
        final center = BoardGeometry.pieceCenter(color, i, inBase) * cell;
        _glow(
          canvas,
          Path()..addOval(Rect.fromCircle(center: center, radius: cell * 0.5)),
          neon.withValues(alpha: 0.7),
          cell * 0.04,
          halo: 0.5,
        );
      }
    }

    // Centro: quatro triângulos acesos, com contorno branco.
    final c = Offset(7.5 * cell, 7.5 * cell);
    for (final color in PlayerColor.values) {
      final (a, b) = centerTriangle(color);
      final path = Path()
        ..moveTo(a.dx * cell, a.dy * cell)
        ..lineTo(b.dx * cell, b.dy * cell)
        ..lineTo(c.dx, c.dy)
        ..close();
      final neon = pieceColor(color);
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            center: Alignment.center,
            radius: 0.7,
            colors: [neon.withValues(alpha: 0.75), neon.withValues(alpha: 0.2)],
          ).createShader(path.getBounds()),
      );
      _glow(canvas, path, neon, cell * 0.06, halo: 0.8);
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
    final neon = pieceColor(color);
    // Ficha escura com anel de luz e um miolo aceso.
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _screen,
        border: Border.all(color: neon, width: math.max(2, diameter * 0.12)),
        boxShadow: [
          BoxShadow(
            color: neon.withValues(alpha: selectable ? 0.95 : 0.6),
            blurRadius: selectable ? diameter * 0.55 : diameter * 0.3,
            spreadRadius: selectable ? diameter * 0.08 : 0,
          ),
          if (lifted)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 9,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.38,
          heightFactor: 0.38,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.lerp(neon, Colors.white, 0.55),
              boxShadow: [BoxShadow(color: neon, blurRadius: diameter * 0.2)],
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
    painter: _NeonPawnPainter(pieceColor(color), lifted: lifted),
  );
}

/// Peão com uma poça de luz embaixo, na cor dele.
class _NeonPawnPainter extends PawnPainter {
  _NeonPawnPainter(super.color, {required super.lifted});

  @override
  void paint(Canvas canvas, Size size) {
    // Degradê em vez de borrão: são até 16 peões a cada quadro.
    final pool = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.88),
      width: size.width * 1.75,
      height: size.height * 0.24 + size.width * 0.6,
    );
    final alpha = lifted ? 0.35 : 0.6;
    canvas
      ..save()
      ..translate(pool.center.dx, pool.center.dy)
      ..scale(1, pool.height / pool.width)
      ..drawCircle(
        Offset.zero,
        pool.width / 2,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  color.withValues(alpha: alpha),
                  color.withValues(alpha: alpha * 0.85),
                  color.withValues(alpha: alpha * 0.3),
                  color.withValues(alpha: 0),
                ],
                stops: const [0, 0.4, 0.72, 1],
              ).createShader(
                Rect.fromCircle(center: Offset.zero, radius: pool.width / 2),
              ),
      )
      ..restore();
    super.paint(canvas, size);
  }
}

/// Fundo do Neon. Escuro: noite com grade de luz e brilhos rosa e ciano.
/// Claro: lilás bem clarinho com a mesma grade apagada e brilhos suaves.
class NeonBackgroundPainter extends CustomPainter {
  const NeonBackgroundPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..color = dark ? const Color(0xFF08071A) : const Color(0xFFF4F1FF),
    );
    // Brilhos: gradientes radiais (mais leves que um borrão).
    void blob(Offset center, double radius, Color color, double alpha) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    // No retrato o tabuleiro e os cartões ocupam quase tudo, então o fundo
    // fica mais calmo (ainda mais no escuro) para não brigar com eles.
    final portrait = size.height > size.width;
    final calm = portrait ? (dark ? 0.4 : 0.55) : 1.0;
    final r = math.max(size.width, size.height) * 0.55;
    blob(
      Offset(0, size.height * 0.12),
      r,
      const Color(0xFFFF3D9A),
      (dark ? 0.28 : 0.2) * calm,
    );
    blob(
      Offset(size.width, size.height * 0.9),
      r,
      const Color(0xFF2FD8FF),
      (dark ? 0.24 : 0.22) * calm,
    );
    // Linhas finas disparadas na vertical e na horizontal, nas 4 cores:
    // cada uma com rastro que some e a ponta mais acesa.
    const colors = [
      Color(0xFFFF3D7F),
      Color(0xFF3DFF95),
      Color(0xFFFFE14D),
      Color(0xFF3DD2FF),
    ];
    const step = 26.0;
    final rng = math.Random(11);
    final count =
        ((size.width + size.height) / step * 0.9 * (portrait ? 0.5 : 1))
            .round();
    for (var k = 0; k < count; k++) {
      final color = colors[k % 4];
      final vertical = k.isEven;
      final span = vertical ? size.height : size.width;
      final across = vertical ? size.width : size.height;
      final rail = (rng.nextInt((across / step).ceil()) + 0.5) * step;
      final length = math.min(span, 520) * (0.18 + rng.nextDouble() * 0.32);
      final start = rng.nextDouble() * (span + length) - length;
      final forward = rng.nextBool();
      final a = vertical ? Offset(rail, start) : Offset(start, rail);
      final b = vertical
          ? Offset(rail, start + length)
          : Offset(start + length, rail);
      final (tail, head) = forward ? (a, b) : (b, a);
      final alpha = (dark ? 0.75 : 0.6) * calm;
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..strokeWidth = dark ? 1.2 : 1.4
          ..shader = LinearGradient(
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: alpha),
            ],
          ).createShader(Rect.fromPoints(tail, head)),
      );
      canvas.drawCircle(
        head,
        dark ? 1.6 : 1.8,
        Paint()
          ..color = Color.lerp(
            color,
            Colors.white,
            dark ? 0.5 : 0,
          )!.withValues(alpha: math.min(1, calm * 1.3)),
      );
    }
  }

  @override
  bool shouldRepaint(NeonBackgroundPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
