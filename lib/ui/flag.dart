import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// Bandeira do idioma, desenhada (emoji de bandeira não aparece em todo
/// aparelho). O automático mostra um globo.
///
/// Português usa a do Brasil e inglês a dos Estados Unidos.
class LanguageFlag extends StatelessWidget {
  const LanguageFlag(this.language, {super.key, this.width = 28});

  final AppLanguage language;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 2 / 3;
    if (language == AppLanguage.system) {
      return SizedBox(
        width: width,
        height: height,
        child: Icon(Icons.language, size: height * 1.15),
      );
    }
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 1.5)],
      ),
      child: CustomPaint(painter: _FlagPainter(language)),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter(this.language);

  final AppLanguage language;

  @override
  void paint(Canvas canvas, Size size) {
    switch (language) {
      case AppLanguage.pt:
        _brazil(canvas, size);
      case AppLanguage.en:
        _usa(canvas, size);
      case AppLanguage.es:
        _spain(canvas, size);
      case AppLanguage.fr:
        _france(canvas, size);
      case AppLanguage.system:
        break;
    }
  }

  static Paint _fill(int color) => Paint()..color = Color(color);

  void _brazil(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, _fill(0xFF009C3B));
    final w = s.width, h = s.height;
    final rhombus = Path()
      ..moveTo(w * 0.5, h * 0.1)
      ..lineTo(w * 0.92, h * 0.5)
      ..lineTo(w * 0.5, h * 0.9)
      ..lineTo(w * 0.08, h * 0.5)
      ..close();
    canvas.drawPath(rhombus, _fill(0xFFFFDF00));
    final center = Offset(w * 0.5, h * 0.5);
    final r = h * 0.24;
    canvas.drawCircle(center, r, _fill(0xFF002776));
    // Faixa branca atravessando o globo.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: center.translate(-r * 0.35, r * 1.6),
        radius: r * 2,
      ),
      math.pi * 1.25,
      math.pi * 0.6,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.28,
    );
    canvas.restore();
  }

  void _usa(Canvas canvas, Size s) {
    final stripe = s.height / 13;
    canvas.drawRect(Offset.zero & s, _fill(0xFFFFFFFF));
    for (var i = 0; i < 13; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripe, s.width, stripe),
        _fill(0xFFB22234),
      );
    }
    final canton = Rect.fromLTWH(0, 0, s.width * 0.42, stripe * 7);
    canvas.drawRect(canton, _fill(0xFF3C3B6E));
    final star = _fill(0xFFFFFFFF);
    const cols = 5, rows = 4;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        canvas.drawCircle(
          Offset(
            canton.width * (x + 0.5 + (y.isOdd ? 0.25 : 0)) / (cols + 0.25),
            canton.height * (y + 0.5) / rows,
          ),
          canton.height * 0.055,
          star,
        );
      }
    }
  }

  void _spain(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, _fill(0xFFAA151B));
    canvas.drawRect(
      Rect.fromLTWH(0, s.height / 4, s.width, s.height / 2),
      _fill(0xFFF1BF00),
    );
  }

  void _france(Canvas canvas, Size s) {
    final third = s.width / 3;
    canvas.drawRect(Rect.fromLTWH(0, 0, third, s.height), _fill(0xFF002395));
    canvas.drawRect(
      Rect.fromLTWH(third, 0, third, s.height),
      _fill(0xFFFFFFFF),
    );
    canvas.drawRect(
      Rect.fromLTWH(third * 2, 0, third + 0.5, s.height),
      _fill(0xFFED2939),
    );
  }

  @override
  bool shouldRepaint(_FlagPainter old) => old.language != language;
}
