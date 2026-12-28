import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'colors.dart';
import 'still_paint.dart';
import 'style/board_style.dart';
import 'style/pawn_painter.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';

/// Clareia (positivo) ou escurece (negativo) a cor.
Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

/// Cores da tela inicial fora dos botões. O Clássico tem um fundo azul só
/// dela; os outros temas usam o próprio fundo, com a faixa de baixo na cor
/// das superfícies.
class HomeLook {
  const HomeLook({
    required this.dark,
    required this.ink,
    required this.panel,
    required this.line,
    required this.gold,
  });

  factory HomeLook.of(BuildContext context) {
    final palette = context.palette;
    if (context.boardStyle.id == BoardStyleId.classic) {
      return HomeLook(
        dark: true,
        ink: Colors.white,
        panel: palette.isDark
            ? const Color(0xF2101430)
            : const Color(0xF21A2154),
        line: palette.isDark
            ? const Color(0xFF5F6BB5)
            : const Color(0xFFA9B4FF),
        gold: const Color(0xFFFFC93C),
      );
    }
    return HomeLook(
      dark: palette.isDark,
      ink: palette.ink,
      panel: palette.surface.withValues(alpha: 0.94),
      line: palette.gridLine,
      gold: palette.isDark ? const Color(0xFFFFC93C) : const Color(0xFFB87900),
    );
  }

  /// Fundo escuro: os ícones da barra de status ficam claros.
  final bool dark;
  final Color ink;

  /// Faixa de baixo e cartão do perfil.
  final Color panel;

  /// Linha onde os peões ficam em pé e contornos.
  final Color line;

  /// Estrelas do nível.
  final Color gold;
}

/// Fundo da tela inicial: o do tema ou, no Clássico, casas de tabuleiro em
/// tons de azul.
class HomeBackdrop extends StatelessWidget {
  const HomeBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      context.boardStyle.id != BoardStyleId.classic
      ? StyleBackdrop(child: child)
      : StillPaint(
          painter: HomeTilesPainter(dark: context.palette.isDark),
          child: RepaintBoundary(child: child),
        );
}

class HomeTilesPainter extends CustomPainter {
  const HomeTilesPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(area)
      ..drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [Color(0xFF2B3368), Color(0xFF1B2148)]
                : const [Color(0xFF5561B8), Color(0xFF38428E)],
          ).createShader(area),
      );
    const cell = 80.0;
    const alphas = [0.07, 0.035, 0.05, 0.09, 0.13, 0.07];
    for (var y = 0; y * cell - 14 < size.height; y++) {
      for (var x = 0; x * cell - 20 < size.width; x++) {
        final tone = (x * 7 + y * 13 + x * y * 3) % alphas.length;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x * cell - 17, y * cell - 11, cell - 6, cell - 6),
            const Radius.circular(13),
          ),
          Paint()
            ..color = (tone < 2 ? Colors.white : const Color(0xFF141B55))
                .withValues(alpha: alphas[tone]),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HomeTilesPainter old) => old.dark != dark;
}

/// O botão de jogar: um tabuleiro de quatro cores com o triângulo no meio.
class PlayBoardPainter extends CustomPainter {
  const PlayBoardPainter({required this.colors, required this.frame});

  /// Cores de cima à esquerda, cima à direita, baixo à esquerda e à direita.
  final List<Color> colors;

  /// Moldura e disco do meio.
  final Color frame;

  static const _sign = Color(0xFF2B3566);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 208);
    RRect box(double l, double t, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));
    canvas
      ..drawRRect(box(0, 0, 200, 208, 54), Paint()..color = frame)
      ..drawRRect(box(8, 16, 184, 184, 46), Paint()..color = _sign)
      ..save()
      ..clipRRect(box(8, 8, 184, 184, 46));
    for (final (i, color) in colors.indexed) {
      canvas.drawRect(
        Rect.fromLTWH(i.isEven ? 0 : 100, i < 2 ? 0 : 100, 100, 100),
        Paint()..color = color,
      );
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(200, 0)
          ..lineTo(200, 36)
          ..quadraticBezierTo(100, 56, 0, 36)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.2),
      )
      ..restore()
      ..drawCircle(
        const Offset(100, 104),
        59,
        Paint()..color = Colors.black.withValues(alpha: 0.18),
      )
      ..drawCircle(const Offset(100, 100), 59, Paint()..color = frame);
    final sign = Path()
      ..moveTo(84, 73)
      ..lineTo(128, 100)
      ..lineTo(84, 127)
      ..close();
    final paint = Paint()
      ..color = frame.computeLuminance() > 0.4 ? _sign : Colors.white;
    canvas
      ..drawPath(sign, paint)
      ..drawPath(
        sign,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(PlayBoardPainter old) =>
      old.frame != frame ||
      [for (final (i, c) in colors.indexed) old.colors[i] != c].contains(true);
}

/// Dado em perspectiva, com pontos nas cores dos jogadores.
class CornerDicePainter extends CustomPainter {
  const CornerDicePainter(this.pips);

  /// Vermelho, verde, amarelo e azul, na ordem de [PlayerColor.values].
  final List<Color> pips;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 124);
    paintSoftOval(
      canvas,
      Rect.fromCenter(center: const Offset(61, 112), width: 92, height: 20),
      Colors.black.withValues(alpha: 0.24),
      2,
    );
    void side(List<Offset> points, Color color) {
      final path = Path()..addPolygon(points, true);
      canvas
        ..drawPath(path, Paint()..color = color)
        ..drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12
            ..strokeJoin = StrokeJoin.round,
        );
    }

    side(const [
      Offset(60, 64),
      Offset(18, 41),
      Offset(18, 85),
      Offset(60, 110),
    ], const Color(0xFFDEE2EE));
    side(const [
      Offset(60, 64),
      Offset(102, 41),
      Offset(102, 85),
      Offset(60, 110),
    ], const Color(0xFFB1B9CF));
    side(const [
      Offset(60, 16),
      Offset(102, 39),
      Offset(60, 62),
      Offset(18, 39),
    ], Colors.white);

    // Um círculo achatado no plano da face com eixos [u] e [v].
    void pip(Offset origin, Offset u, Offset v, double x, double y, Color c) {
      final center = origin + u * x + v * y;
      canvas
        ..save()
        ..transform(
          (Matrix4.identity()
                ..setEntry(0, 0, u.dx)
                ..setEntry(1, 0, u.dy)
                ..setEntry(0, 1, v.dx)
                ..setEntry(1, 1, v.dy)
                ..setEntry(0, 3, center.dx)
                ..setEntry(1, 3, center.dy))
              .storage,
        )
        ..drawCircle(Offset.zero, 7, Paint()..color = c)
        ..restore();
    }

    final [red, green, yellow, blue] = pips;
    const right = Offset(0.87, 0.5);
    const left = Offset(-0.87, 0.5);
    const down = Offset(0, 1);
    const top = Offset(60, 39);
    pip(top, right, left, -17, -17, green);
    pip(top, right, left, 17, -17, yellow);
    pip(top, right, left, -17, 17, red);
    pip(top, right, left, 17, 17, blue);
    for (final d in const [-12.0, 0.0, 12.0]) {
      pip(const Offset(38, 77), right, down, d, d, red);
    }
    for (final d in const [-12.0, 12.0]) {
      pip(const Offset(82, 77), const Offset(0.87, -0.5), down, d, -d, blue);
    }
  }

  @override
  bool shouldRepaint(CornerDicePainter old) =>
      [for (final (i, c) in pips.indexed) old.pips[i] != c].contains(true);
}

/// Peão com chapéu de mago, o ícone dos personagens.
class CharacterIcon extends StatelessWidget {
  const CharacterIcon({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _CharacterPainter(color));
}

class _CharacterPainter extends CustomPainter {
  const _CharacterPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()..color = color;
    canvas
      ..drawPath(
        Path()
          ..moveTo(14.6, 0.9)
          ..lineTo(14.3, 4)
          ..lineTo(16.2, 8.6)
          ..lineTo(7.8, 8.6)
          ..lineTo(10, 3.7)
          ..close(),
        paint,
      )
      ..drawRRect(
        RRect.fromLTRBR(5.6, 8, 18.4, 9.8, const Radius.circular(0.9)),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(8.2, 11)
          ..lineTo(15.8, 11)
          ..quadraticBezierTo(15.6, 13, 13.9, 13.9)
          ..lineTo(15.3, 18)
          ..quadraticBezierTo(18.2, 18.8, 18.2, 20.8)
          ..lineTo(18.2, 22.8)
          ..lineTo(5.8, 22.8)
          ..lineTo(5.8, 20.8)
          ..quadraticBezierTo(5.8, 18.8, 8.7, 18)
          ..lineTo(10.1, 13.9)
          ..quadraticBezierTo(8.4, 13, 8.2, 11)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(_CharacterPainter old) => old.color != color;
}

/// Peões e dado em pé sobre a faixa de baixo. [wide]: um grupo de cada
/// lado, deixando o meio livre. Só enfeite.
class HomeParade extends StatelessWidget {
  const HomeParade({super.key, required this.wide});

  final bool wide;

  static const height = 78.0;

  @override
  Widget build(BuildContext context) {
    Widget pawn(PlayerColor color, double width) => SizedBox(
      width: width,
      // A caixa do peão sobra um pouco embaixo do pé.
      height: width * BoardStyle.pawnAspect * 0.955,
      child: OverflowBox(
        alignment: Alignment.topCenter,
        maxHeight: width * BoardStyle.pawnAspect,
        child: StillPaint(
          painter: PawnPainter(context.playerColor(color), lifted: false),
          child: SizedBox(width: width, height: width * BoardStyle.pawnAspect),
        ),
      ),
    );
    Widget die(double turn) => Transform.rotate(
      angle: turn,
      child: StillPaint(
        painter: CornerDicePainter([
          for (final c in PlayerColor.values) context.playerColor(c),
        ]),
        child: const SizedBox(width: 46, height: 47),
      ),
    );
    const gap = SizedBox(width: 10);
    final left = [pawn(PlayerColor.red, 50), gap, pawn(PlayerColor.yellow, 36)];
    final right = [
      pawn(PlayerColor.green, 36),
      gap,
      pawn(PlayerColor.blue, 50),
    ];
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: wide ? 44 : 0),
          child: Row(
            mainAxisAlignment: wide
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: wide
                ? [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [...left, gap, die(-0.14)],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [die(0.14), gap, ...right],
                    ),
                  ]
                : [
                    ...left,
                    const SizedBox(width: 24),
                    die(-0.14),
                    const SizedBox(width: 24),
                    ...right,
                  ],
          ),
        ),
      ),
    );
  }
}

/// Encolhe um pouco enquanto o dedo está em cima, como um botão de
/// verdade.
class HomeTap extends StatefulWidget {
  const HomeTap({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.tooltip,
    this.radius = 20,
  });

  /// O que o leitor de tela fala.
  final String label;

  /// Nome completo, quando o que está escrito é uma forma curta.
  final String? tooltip;
  final VoidCallback? onTap;
  final double radius;
  final Widget child;

  @override
  State<HomeTap> createState() => _HomeTapState();
}

class _HomeTapState extends State<HomeTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final button = Semantics(
      button: true,
      enabled: widget.onTap != null,
      // Com dica, é ela que o leitor de tela fala.
      label: widget.tooltip == null ? widget.label : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: widget.onTap,
          onHighlightChanged: (down) => setState(() => _down = down),
          child: AnimatedScale(
            scale: _down ? 0.94 : 1,
            duration: calm ? Duration.zero : const Duration(milliseconds: 90),
            child: ExcludeSemantics(child: widget.child),
          ),
        ),
      ),
    );
    return switch (widget.tooltip) {
      final tooltip? => Tooltip(
        message: tooltip,
        child: button,
      ),
      null => button,
    };
  }
}

/// Caixa colorida com relevo, a base dos botões da tela inicial.
BoxDecoration homeButtonBox(
  Color color, {
  required double radius,
  Color? rim,
}) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    // O degrau mais escuro embaixo dá a espessura.
    stops: const [0, 0.55, 0.9, 0.9, 1],
    colors: [
      _shade(color, 0.09),
      color,
      color,
      _shade(color, -0.17),
      _shade(color, -0.17),
    ],
  ),
  borderRadius: BorderRadius.circular(radius),
  border: rim == null ? null : Border.all(color: rim, width: 3),
  boxShadow: const [
    BoxShadow(color: Color(0x40000000), blurRadius: 9, offset: Offset(0, 4)),
  ],
);
