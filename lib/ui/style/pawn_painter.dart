import 'package:material_ui/material_ui.dart';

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
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(13, 36.5), width: 22, height: 7),
      Paint()
        ..color = Colors.black.withValues(alpha: lifted ? 0.12 : 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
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
