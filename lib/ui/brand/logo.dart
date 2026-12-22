import 'package:material_ui/material_ui.dart';

import '../../app_info.dart';
import '../../engine.dart';
import '../colors.dart';
import '../style/board_style.dart';
import '../style/style_colors.dart';
import 'mascot.dart';
import '../fonts.dart';

/// O nome do jogo ("V-Ludo") na fonte arredondada: o "V-" na cor do texto,
/// destacando o trocadilho com "veludo", e "Ludo" nas cores dos jogadores do
/// estilo escolhido.
class GameWordmark extends StatelessWidget {
  const GameWordmark({super.key, this.size = 56});

  final double size;

  /// Letras do nome, desenhadas uma a uma.
  static const text = AppInfo.name;

  static const _cycle = [
    PlayerColor.red,
    PlayerColor.green,
    PlayerColor.yellow,
    PlayerColor.blue,
  ];

  /// Cor de jogador da letra [index], ou null para as letras na cor do
  /// texto (o "V" e o hífen).
  static PlayerColor? colorOf(int index) {
    final start = text.indexOf('L');
    if (start < 0 || index < start) return null;
    return _cycle[(index - start) % _cycle.length];
  }

  /// Cor do contorno de adesivo (a do círculo do mascote) e do "L".
  static (Color outline, Color first) _tones(BuildContext context) {
    final outline = mascotDisc(context);
    final light = outline.computeLuminance() > 0.4;
    return (outline, light ? const Color(0xFF1B1F2A) : const Color(0xFFF4F5F7));
  }

  /// Preenchimento da letra [index].
  static TextStyle styleFor(
    BuildContext context,
    int index, {
    required double size,
  }) {
    final player = colorOf(index);
    final color = player == null
        ? _tones(context).$2
        : context.playerColor(player);
    final neon = context.boardStyle.id == BoardStyleId.neon;
    return TextStyle(
      fontFamily: AppFonts.title,
      fontVariations: const [FontVariation('wght', 700)],
      fontSize: size,
      height: 1,
      color: color,
      shadows: neon && player != null
          ? [Shadow(color: color, blurRadius: size / 4)]
          : null,
    );
  }

  /// Contorno fino na cor do círculo do mascote, como um adesivo: separa as
  /// letras de qualquer fundo (tábuas escuras, granulado, linhas).
  static TextStyle outlineFor(BuildContext context, {required double size}) {
    final r = size * 0.04;
    return TextStyle(
      fontFamily: AppFonts.title,
      fontVariations: const [FontVariation('wght', 700)],
      fontSize: size,
      height: 1,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 2
        ..strokeJoin = StrokeJoin.round
        ..color = _tones(context).$1,
      shadows: [
        Shadow(
          color: Colors.black.withValues(alpha: 0.18),
          offset: Offset(0, r * 1.6),
          blurRadius: r,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => OutlinedText(
    outline: TextSpan(
      text: text,
      style: outlineFor(context, size: size),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < text.length; i++)
            TextSpan(
              text: text[i],
              style: styleFor(context, i, size: size),
            ),
        ],
      ),
      textAlign: TextAlign.center,
    ),
  );
}

/// Desenha [outline] (texto em traço) por trás de [child], que deve ser o
/// mesmo texto preenchido.
class OutlinedText extends StatelessWidget {
  const OutlinedText({super.key, required this.outline, required this.child});

  final TextSpan outline;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    // Mesmo estilo de base e escala de fonte que o Text usa, para o traço
    // cair exatamente sobre as letras.
    painter: _OutlinePainter(
      TextSpan(style: DefaultTextStyle.of(context).style, children: [outline]),
      MediaQuery.textScalerOf(context),
    ),
    child: child,
  );
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.span, this.scaler);

  final TextSpan span;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      textScaler: scaler,
    )..layout(minWidth: size.width);
    painter.paint(canvas, Offset(0, (size.height - painter.height) / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_OutlinePainter old) =>
      old.span != span || old.scaler != scaler;
}

/// O mascote parado, já piscando e com o dado.
class GameMascot extends StatelessWidget {
  const GameMascot({super.key, this.size = 120, this.color = PlayerColor.red});

  final double size;

  /// Cor do peão (a do perfil; vermelho no logo).
  final PlayerColor color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: MascotPainter(
          color: context.playerColor(color),
          diceColors: [
            for (final c in PlayerColor.values) context.playerColor(c),
          ],
          disc: mascotDisc(context),
        ),
      ),
    );
  }
}

/// Cor do círculo atrás do mascote, combinando com o estilo e o tema.
Color mascotDisc(BuildContext context) => switch (context.boardStyle.id) {
  BoardStyleId.wood => const Color(0xFFF3E0BD),
  BoardStyleId.neon => const Color(0xFF1A1740),
  BoardStyleId.candy =>
    context.palette.isDark ? const Color(0xFF4A3340) : Colors.white,
  BoardStyleId.dogs =>
    context.palette.isDark ? const Color(0xFF3A2C24) : const Color(0xFFFFFCF6),
  BoardStyleId.elements =>
    context.palette.isDark ? const Color(0xFF3A2E2A) : const Color(0xFFFFFBF3),
  BoardStyleId.classic =>
    context.palette.isDark ? const Color(0xFF232838) : Colors.white,
};
