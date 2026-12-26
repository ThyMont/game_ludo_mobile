import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Oval de borda macia, como um borrão de intensidade [blur], mas feita com
/// degradê. Um borrão de verdade custa caro para a placa de vídeo, e isto é
/// usado em coisas desenhadas muitas vezes por quadro.
void paintSoftOval(Canvas canvas, Rect oval, Color color, double blur) {
  final box = oval.inflate(blur * 2);
  final radius = box.width / 2;
  // Onde a borda começa a sumir, na direção mais estreita.
  final solid = math.max(0.0, 1 - 4 * blur / (box.shortestSide / 2));
  Color at(double alpha) => color.withValues(alpha: color.a * alpha);
  canvas
    ..save()
    ..translate(box.center.dx, box.center.dy)
    ..scale(1, box.height / box.width)
    ..drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [at(1), at(0.85), at(0.5), at(0.15), at(0)],
          stops: [
            solid,
            solid + (1 - solid) * 0.25,
            solid + (1 - solid) * 0.5,
            solid + (1 - solid) * 0.75,
            1,
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius)),
    )
    ..restore();
}

/// Peão desenhado numa caixa de 26×40: base, corpo afunilando e cabeça
/// redonda com brilho, a luz vindo de cima à esquerda.
class PawnPainter extends CustomPainter {
  PawnPainter(this.color, {required this.lifted, this.outline});

  final Color color;

  /// Contorno em volta do peão, para ele se destacar de uma casa da mesma
  /// cor.
  final Color? outline;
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
    paintSoftOval(
      canvas,
      Rect.fromCenter(center: const Offset(13, 36.5), width: 22, height: 7),
      Colors.black.withValues(alpha: lifted ? 0.12 : 0.28),
      1.2,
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
    const head = Rect.fromLTWH(5.8, 4.3, 14.4, 14.4);
    final footRect = Rect.fromCenter(
      center: const Offset(13, 34),
      width: 21,
      height: 7.6,
    );
    if (outline case final outline?) {
      final line = Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round;
      canvas
        ..drawOval(footRect, line)
        ..drawPath(body, line)
        ..drawOval(head, line);
    }
    canvas.drawOval(footRect, Paint()..color = dark);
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
  bool shouldRepaint(PawnPainter old) =>
      old.color != color || old.lifted != lifted || old.outline != outline;
}
