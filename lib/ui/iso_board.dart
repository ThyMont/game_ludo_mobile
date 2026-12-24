import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'board_geometry.dart';
import 'colors.dart';
import 'style/board_style.dart';

/// Projeção isométrica do tabuleiro: o quadrado 15×15 vira um losango, com
/// o canto de baixo à direita (a base de quem joga) na frente. Posições em
/// casas, já com o giro do tabuleiro; o resultado é em pixels.
class IsoProjection {
  factory IsoProjection(Size size) {
    final cell = math.max(
      1.0,
      math.min(size.height / _heightInCells, size.width / _widthInCells),
    );
    return IsoProjection._(
      cell,
      Offset(
        size.width / 2,
        (size.height - cell * _heightInCells) / 2 + headroom * cell,
      ),
    );
  }

  const IsoProjection._(this.cell, this.origin);

  /// Altura do losango dividida pela largura.
  static const flatten = 0.6;

  /// Quanto uma casa de altura sobe na tela (o complemento de [flatten]).
  static const _rise = 0.8;

  /// Espessura dos blocos, em casas.
  static const thickness = 1.0;

  /// Folga em cima, para os peões da base de trás.
  static const headroom = 0.6;

  static const _s = math.sqrt1_2;
  static const _heightInCells =
      BoardGeometry.gridSize * 2 * _s * flatten +
      headroom +
      thickness * _rise +
      0.15;
  static const _widthInCells = BoardGeometry.gridSize * 2 * _s;

  /// As bases são um pouco menores que as 6×6 casas delas, para sobrar um
  /// vão entre os blocos.
  static const baseScale = 0.92;

  /// Lado de uma casa, em pixels, antes de achatar.
  final double cell;

  /// Onde cai o canto de trás do tabuleiro.
  final Offset origin;

  /// Ponto do tabuleiro na tela; [z] é a altura, em casas.
  Offset project(Offset p, [double z = 0]) =>
      origin +
      Offset((p.dx - p.dy) * _s, (p.dx + p.dy) * _s * flatten - z * _rise) *
          cell;

  /// Leva o plano do tabuleiro (em pixels, [cell] por casa) para a tela.
  Matrix4 get plane => Matrix4.identity()
    ..setEntry(0, 0, _s)
    ..setEntry(0, 1, -_s)
    ..setEntry(1, 0, _s * flatten)
    ..setEntry(1, 1, _s * flatten)
    ..setEntry(0, 3, origin.dx)
    ..setEntry(1, 3, origin.dy);

  /// O deslocamento no tabuleiro que aparece como [d] na tela (em casas).
  static Offset unproject(Offset d) {
    final across = d.dx / _s;
    final down = d.dy / (_s * flatten);
    return Offset((down + across) / 2, (down - across) / 2);
  }

  /// Lugar de uma peça dentro da base, já encolhida.
  static Offset insetBase(Offset p) {
    final center = Offset(p.dx < 7.5 ? 3 : 12, p.dy < 7.5 ? 3 : 12);
    return center + (p - center) * baseScale;
  }
}

/// O tabuleiro vazio em blocos: a cruz do caminho e as quatro bases, com
/// espessura e sombra. O topo é o próprio desenho do estilo.
class IsoBoardPainter extends CustomPainter {
  const IsoBoardPainter(
    this.style,
    this.palette, {
    this.turn,
    this.quarterTurns = 0,
  });

  final BoardStyle style;
  final LudoPalette palette;

  /// Cor da vez (a base dela brilha).
  final PlayerColor? turn;
  final int quarterTurns;

  /// Bases na tela, na ordem dos cantos de [BoardGeometry.cornerOf].
  static const _bases = [
    Rect.fromLTWH(0, 0, 6, 6),
    Rect.fromLTWH(9, 0, 6, 6),
    Rect.fromLTWH(9, 9, 6, 6),
    Rect.fromLTWH(0, 9, 6, 6),
  ];

  static const _across = Rect.fromLTWH(0, 6, 15, 3);
  static const _along = Rect.fromLTWH(6, 0, 3, 15);
  static const _baseRadius = 0.7;
  static const _armRadius = 0.3;

  static Rect _baseRect(int corner) => Rect.fromCenter(
    center: _bases[corner].center,
    width: 6 * IsoProjection.baseScale,
    height: 6 * IsoProjection.baseScale,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final iso = IsoProjection(size);
    final cell = iso.cell;
    final plane = iso.plane.storage;

    RRect inPixels(Rect r, double radius) => RRect.fromRectAndRadius(
      Rect.fromLTRB(
        r.left * cell,
        r.top * cell,
        r.right * cell,
        r.bottom * cell,
      ),
      Radius.circular(radius * cell),
    );

    // Sombra de todos os blocos no chão, um pouco para a direita.
    final ground = Path();
    for (var i = 0; i < 4; i++) {
      ground.addRRect(inPixels(_baseRect(i), _baseRadius));
    }
    ground
      ..addRRect(inPixels(_across, _armRadius))
      ..addRRect(inPixels(_along, _armRadius));
    canvas
      ..save()
      ..translate(0, IsoProjection.thickness * IsoProjection._rise * cell)
      ..transform(plane)
      ..translate(cell * 0.45, cell * 0.2)
      ..drawPath(
        ground..fillType = PathFillType.nonZero,
        Paint()
          ..color = Colors.black.withValues(alpha: palette.isDark ? 0.5 : 0.26)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.42),
      )
      ..restore();

    // Laterais, de trás para a frente. Os braços da cruz são separados
    // porque a base do lado fica na frente de um e atrás do outro.
    final byCorner = {
      for (final c in PlayerColor.values)
        BoardGeometry.cornerOf(c, quarterTurns): c,
    };
    void base(int corner) => _sides(
      canvas,
      iso,
      _baseRect(corner),
      _baseRadius,
      style.baseSideColor(byCorner[corner]!, palette),
    );
    void arm(Rect r) =>
        _sides(canvas, iso, r, _armRadius, style.edgeColor(palette));
    base(0);
    arm(const Rect.fromLTWH(6, 0, 3, 7));
    arm(const Rect.fromLTWH(0, 6, 7, 3));
    base(1);
    base(3);
    arm(const Rect.fromLTWH(8, 6, 7, 3));
    arm(const Rect.fromLTWH(6, 8, 3, 7));
    base(2);

    // Topos: todos na mesma altura, então ficam sempre por cima das
    // laterais.
    final recorder = ui.PictureRecorder();
    final flat = Canvas(recorder)
      ..translate(7.5 * cell, 7.5 * cell)
      ..rotate(quarterTurns * math.pi / 2)
      ..translate(-7.5 * cell, -7.5 * cell);
    style.paintBoard(
      flat,
      Size.square(BoardGeometry.gridSize * cell),
      palette,
      turn: turn,
      quarterTurns: quarterTurns,
    );
    final board = recorder.endRecording();

    void rim(RRect shape, Color color) => canvas.drawRRect(
      shape.deflate(cell * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.06
        ..color = color,
    );

    canvas
      ..save()
      ..transform(plane);
    final cross = Path.combine(
      PathOperation.union,
      Path()..addRRect(inPixels(_across, _armRadius)),
      Path()..addRRect(inPixels(_along, _armRadius)),
    );
    canvas
      ..save()
      ..clipPath(cross)
      ..drawPicture(board)
      ..restore();
    for (var i = 0; i < 4; i++) {
      final shape = inPixels(_baseRect(i), _baseRadius);
      final center = _bases[i].center * cell;
      canvas
        ..save()
        ..clipRRect(shape)
        ..translate(center.dx, center.dy)
        ..scale(IsoProjection.baseScale)
        ..translate(-center.dx, -center.dy)
        ..drawPicture(board)
        ..restore();
      rim(shape, style.baseRimColor(byCorner[i]!, palette));
    }
    canvas.restore();
    board.dispose();
  }

  /// As duas laterais à vista de um bloco: a da esquerda pega mais luz.
  void _sides(
    Canvas canvas,
    IsoProjection iso,
    Rect r,
    double radius,
    Color color,
  ) {
    // Contorno do topo na tela, a partir do canto de trás e no sentido
    // horário (trás, direita, frente, esquerda).
    final outline = <Offset>[];
    void corner(double cx, double cy, double from) {
      for (var i = 0; i <= 6; i++) {
        final a = from + i / 6 * math.pi / 2;
        outline.add(
          iso.project(
            Offset(cx + math.cos(a) * radius, cy + math.sin(a) * radius),
          ),
        );
      }
    }

    corner(r.left + radius, r.top + radius, math.pi);
    corner(r.right - radius, r.top + radius, -math.pi / 2);
    corner(r.right - radius, r.bottom - radius, 0);
    corner(r.left + radius, r.bottom - radius, math.pi / 2);

    var leftmost = 0;
    var rightmost = 0;
    for (var i = 1; i < outline.length; i++) {
      if (outline[i].dx < outline[leftmost].dx) leftmost = i;
      if (outline[i].dx > outline[rightmost].dx) rightmost = i;
    }
    // Da ponta direita, pela frente, até a ponta esquerda; depois volta
    // pela borda de baixo.
    final front = <Offset>[];
    for (var i = rightmost; ; i = (i + 1) % outline.length) {
      front.add(outline[i]);
      if (i == leftmost) break;
    }
    final drop = Offset(
      0,
      IsoProjection.thickness * IsoProjection._rise * iso.cell,
    );
    final path = Path()
      ..addPolygon([...front, for (final p in front.reversed) p + drop], true);

    Color shade(double amount) {
      final hsl = HSLColor.fromColor(color);
      return hsl
          .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
          .toColor();
    }

    // A quina da frente é arredondada: a cor passa de uma face à outra.
    final edge = iso.project(r.bottomRight).dx;
    final soft = math.max(radius * 0.6, 0.12) * iso.cell;
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(edge - soft, 0),
          Offset(edge + soft, 0),
          [shade(-0.07), shade(-0.2)],
        ),
    );
    // Mais escuro perto do chão.
    final box = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(box.topCenter, box.bottomCenter, [
          Colors.black.withValues(alpha: 0),
          Colors.black.withValues(alpha: 0.2),
        ]),
    );
  }

  @override
  bool shouldRepaint(IsoBoardPainter old) =>
      style != old.style ||
      palette != old.palette ||
      turn != old.turn ||
      quarterTurns != old.quarterTurns;
}
