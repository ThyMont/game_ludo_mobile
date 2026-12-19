import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// O mascote do V-Ludo: um peão sorridente que pisca, segurando um dado
/// com os pontos nas quatro cores, dentro de um círculo.
///
/// Desenhado numa caixa de 170×170. [wink] vai de 0 (olho aberto) a 1
/// (piscando); [dice] de 0 (sem dado) a 1 (dado no lugar); [squash] achata o
/// peão quando ele aterrissa (0 = normal).
class MascotPainter extends CustomPainter {
  const MascotPainter({
    required this.color,
    required this.diceColors,
    required this.disc,
    this.wink = 1,
    this.dice = 1,
    this.squash = 0,
    this.drop = 0,
  });

  final Color color;

  /// Cores dos pontos do dado (vermelho, verde, amarelo, azul).
  final List<Color> diceColors;

  /// Cor do círculo atrás do peão.
  final Color disc;
  final double wink;
  final double dice;
  final double squash;

  /// Deslocamento vertical do peão (em unidades da caixa), para a queda.
  final double drop;

  static const _ink = Color(0xFF1B1F2A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 170, size.height / 170);
    canvas.drawCircle(const Offset(85, 80), 74, Paint()..color = disc);

    const k = 1.18;
    const x = 85.0;
    const y = 150.0;
    // Sombra no chão: menor quando o peão está no alto.
    final lift = (drop.abs() / 120).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(x, y - 2 * k),
        width: 88 * k * (1 - 0.5 * lift),
        height: 18 * k * (1 - 0.5 * lift),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.16 * (1 - lift * 0.6)),
    );

    canvas.save();
    // Achata a partir do pé ao aterrissar.
    canvas.translate(x, y + drop);
    canvas.scale(1 + squash * 0.18, 1 - squash * 0.18);
    canvas.translate(-x, -y);
    final fill = Paint()..color = color;
    final body = Path()
      ..moveTo(x - 40 * k, y - 10 * k)
      ..quadraticBezierTo(x - 40 * k, y - 30 * k, x - 20 * k, y - 36 * k)
      ..lineTo(x - 12 * k, y - 66 * k)
      ..lineTo(x + 12 * k, y - 66 * k)
      ..lineTo(x + 20 * k, y - 36 * k)
      ..quadraticBezierTo(x + 40 * k, y - 30 * k, x + 40 * k, y - 10 * k)
      ..quadraticBezierTo(x, y + 2 * k, x - 40 * k, y - 10 * k)
      ..close();
    canvas.drawPath(body, fill);
    canvas.drawCircle(const Offset(x, y - 84 * k), 26 * k, fill);
    canvas.drawCircle(
      const Offset(x - 9 * k, y - 94 * k),
      8 * k,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );

    // Rosto: olho esquerdo aberto, o direito pisca, sorriso e bochechas.
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * k
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(x - 9 * k, y - 84 * k),
        width: 7.2 * k,
        height: 10 * k,
      ),
      Paint()..color = _ink,
    );
    if (wink < 0.5) {
      // Ainda aberto, fechando.
      final open = 1 - wink * 2;
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(x + 9 * k, y - 84 * k),
          width: 7.2 * k,
          height: math.max(1.5, 10 * k * open),
        ),
        Paint()..color = _ink,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(x + 5 * k, y - 84 * k)
          ..quadraticBezierTo(x + 9 * k, y - 88 * k, x + 13 * k, y - 84 * k),
        ink,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(x - 8 * k, y - 74 * k)
        ..quadraticBezierTo(x, y - 66 * k, x + 8 * k, y - 74 * k),
      ink,
    );
    final blush = Paint()..color = const Color(0x80FF788C);
    canvas.drawCircle(const Offset(x - 17 * k, y - 76 * k), 4 * k, blush);
    canvas.drawCircle(const Offset(x + 17 * k, y - 76 * k), 4 * k, blush);
    canvas.restore();

    // Dado na mão, entrando com um giro.
    if (dice > 0) {
      canvas.save();
      canvas.translate(128, 112 + drop);
      canvas.rotate((14 - (1 - dice) * 120) * math.pi / 180);
      canvas.scale(dice);
      final face = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 34, height: 34),
        const Radius.circular(8),
      );
      canvas.drawRRect(face, Paint()..color = Colors.white);
      canvas.drawRRect(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFD6D9E2),
      );
      const pips = [Offset(-7, 7), Offset(-7, -7), Offset(7, -7), Offset(7, 7)];
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(pips[i], 3.6, Paint()..color = diceColors[i]);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(MascotPainter old) =>
      old.wink != wink ||
      old.dice != dice ||
      old.squash != squash ||
      old.drop != drop ||
      old.color != color ||
      old.disc != disc;
}
