// Gera o logo neutro do Ludoca (sem tema) para mídias e lojas.
// Rodar com: flutter test tool/icons/render_brand_test.dart
// Saída em branding/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/brand/mascot.dart';
import 'package:ludo/ui/colors.dart';
import 'package:material_ui/material_ui.dart';

const _ink = Color(0xFF1B1F2A);
const _order = [
  PlayerColor.red,
  PlayerColor.green,
  PlayerColor.yellow,
  PlayerColor.blue,
  PlayerColor.red,
  PlayerColor.green,
];

/// "Ludoca" nas cores clássicas, com contorno branco de adesivo.
class _Wordmark {
  _Wordmark(double size)
    : stroke = _painter(size, outline: true),
      fill = _painter(size, outline: false);

  final TextPainter stroke;
  final TextPainter fill;

  double get width => fill.width;
  double get height => fill.height;

  void paint(Canvas canvas, Offset offset) {
    stroke.paint(canvas, offset);
    fill.paint(canvas, offset);
  }

  static TextPainter _painter(double size, {required bool outline}) {
    final r = size * 0.04;
    TextStyle style(int i) => TextStyle(
      fontFamily: 'Fredoka',
      fontVariations: const [FontVariation('wght', 700)],
      fontSize: size,
      height: 1,
      color: outline ? null : (i == 0 ? _ink : _order[i].color),
      foreground: outline
          ? (Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 2
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white)
          : null,
      shadows: outline
          ? [
              Shadow(
                color: Colors.black.withValues(alpha: 0.18),
                offset: Offset(0, r * 1.6),
                blurRadius: r,
              ),
            ]
          : null,
    );
    return TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        children: [
          for (var i = 0; i < 6; i++)
            TextSpan(text: 'Ludoca'[i], style: style(i)),
        ],
      ),
    )..layout();
  }
}

void _mascot(Canvas canvas, Offset topLeft, double box) {
  canvas.save();
  canvas.translate(topLeft.dx, topLeft.dy);
  MascotPainter(
    color: PlayerColor.red.color,
    diceColors: [for (final c in PlayerColor.values) c.color],
    disc: Colors.white,
  ).paint(canvas, Size.square(box));
  canvas.restore();
}

Future<void> _save(
  String name,
  Size size,
  Color? background,
  void Function(Canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background != null) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
  }
  paint(canvas);
  final image = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('branding/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('gera o logo neutro', (tester) async {
    await tester.runAsync(() async {
      final loader = FontLoader('Fredoka')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              File('assets/fonts/Fredoka.ttf').readAsBytesSync(),
            ),
          ),
        );
      await loader.load();

      // Vertical: mascote em cima, nome embaixo.
      const vSize = Size(1600, 1600);
      void vertical(Canvas c) {
        const box = 820.0;
        _mascot(c, Offset((vSize.width - box) / 2, 140), box);
        final w = _Wordmark(300);
        w.paint(c, Offset((vSize.width - w.width) / 2, 1040));
      }

      // Horizontal: mascote à esquerda, nome à direita.
      final hw = _Wordmark(300);
      const hBox = 520.0;
      final hSize = Size(hBox + 60 + hw.width + 160, 640);
      void horizontal(Canvas c) {
        _mascot(c, const Offset(60, 40), hBox);
        hw.paint(c, Offset(hBox + 100, (hSize.height - hw.height) / 2));
      }

      final ww = _Wordmark(300);
      final wSize = Size(ww.width + 80, ww.height + 80);
      void wordOnly(Canvas c) => ww.paint(c, const Offset(40, 32));

      for (final (suffix, bg) in [
        ('transparente', null),
        ('fundo-branco', Colors.white),
        ('fundo-escuro', const Color(0xFF1B1F2A)),
      ]) {
        await _save('ludoca-logo-vertical-$suffix', vSize, bg, vertical);
        await _save('ludoca-logo-horizontal-$suffix', hSize, bg, horizontal);
        await _save('ludoca-nome-$suffix', wSize, bg, wordOnly);
      }
      await _save(
        'ludoca-mascote-transparente',
        const Size(1024, 1024),
        null,
        (c) => _mascot(c, Offset.zero, 1024),
      );
    });
  });
}
