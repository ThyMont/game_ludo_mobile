import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// Coroa dourada na cabeça de quem está em 1º lugar, um pouco torta. Fica
/// por cima do avatar e pode passar da borda dele.
///
/// Aparece e some com um pulinho quando a liderança muda.
class Crowned extends StatelessWidget {
  const Crowned({super.key, required this.show, required this.child});

  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: show ? context.s.place(1) : null,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: show ? 1 : 0),
      duration: const Duration(milliseconds: 450),
      curve: show ? Curves.easeOutBack : Curves.easeIn,
      builder: (context, size, child) => CustomPaint(
        foregroundPainter: size <= 0 ? null : CrownPainter(size: size),
        child: child,
      ),
      child: child,
    ),
  );
}

/// Desenha a coroa no alto de um avatar redondo.
class CrownPainter extends CustomPainter {
  const CrownPainter({this.size = 1});

  /// De 0 (escondida) a 1 (inteira), crescendo a partir da cabeça.
  final double size;

  static const _outline = Color(0xFF7A4A06);

  static final _body = Path()
    ..moveTo(-30, 3)
    ..cubicTo(-36, -10, -40, -24, -37, -31)
    ..cubicTo(-34, -37, -27, -31, -19, -20)
    ..cubicTo(-13, -34, -6, -46, 0, -46)
    ..cubicTo(6, -46, 13, -34, 19, -20)
    ..cubicTo(27, -31, 34, -37, 37, -31)
    ..cubicTo(40, -24, 36, -10, 30, 3)
    ..quadraticBezierTo(0, 11, -30, 3)
    ..close();

  static final _shine = Path()
    ..moveTo(-23, -12)
    ..quadraticBezierTo(-25, -18, -28, -22)
    ..moveTo(-5, -28)
    ..quadraticBezierTo(-3, -34, 0, -37);

  static final _gold = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFE98A), Color(0xFFFFC629), Color(0xFFE8950C)],
    ).createShader(const Rect.fromLTRB(-38, -46, 38, 7));

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size box) {
    // Medidas na caixa de 170 do mascote.
    final unit = box.shortestSide / 170;
    canvas
      ..save()
      ..translate(box.width / 2, box.height / 2)
      ..scale(unit)
      ..translate(0, -63)
      ..scale(1.25 * size)
      ..rotate(17 * math.pi / 180)
      ..translate(3, -1)
      ..drawPath(_body, _gold)
      ..drawPath(_body, _line(_outline, 4.4))
      ..drawPath(_shine, _line(Colors.white.withValues(alpha: 0.85), 4))
      ..drawCircle(
        const Offset(0, -10),
        6.5,
        Paint()..color = const Color(0xFFE4405F),
      )
      ..drawCircle(const Offset(0, -10), 6.5, _line(_outline, 2.4))
      ..restore();
  }

  @override
  bool shouldRepaint(CrownPainter old) => old.size != size;
}
