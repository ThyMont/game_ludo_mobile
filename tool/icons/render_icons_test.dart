// Gera as imagens-mestre do ícone do app a partir do mascote.
// Rodar com: flutter test tool/icons/render_icons_test.dart
// Depois: python3 tool/icons/make_icons.py (recorta nos tamanhos de cada loja).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/brand/mascot.dart';
import 'package:ludo/ui/colors.dart';
import 'package:material_ui/material_ui.dart';

const _size = 1024.0;

/// Fundo do ícone: azul com um leve degradê.
void _paintBackground(Canvas canvas) {
  const rect = Rect.fromLTWH(0, 0, _size, _size);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5B8FF0), Color(0xFF2E5FC9)],
      ).createShader(rect),
  );
}

/// O mascote com o círculo ocupando [discFraction] da largura, centralizado.
void _paintMascot(Canvas canvas, double discFraction) {
  // No desenho de 170×170 o círculo tem raio 74 e centro em (85, 80).
  final box = discFraction * _size * 170 / 148;
  final scale = box / 170;
  canvas.save();
  canvas.translate(_size / 2 - 85 * scale, _size / 2 - 80 * scale);
  MascotPainter(
    color: PlayerColor.red.color,
    diceColors: [for (final c in PlayerColor.values) c.color],
    disc: Colors.white,
  ).paint(canvas, Size.square(box));
  canvas.restore();
}

Future<void> _save(String name, void Function(Canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(1024, 1024);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('build/icons/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('gera os ícones', (tester) async {
    await tester.runAsync(() async {
      await _save('full', (c) {
        _paintBackground(c);
        _paintMascot(c, 0.74);
      });
      await _save('maskable', (c) {
        _paintBackground(c);
        _paintMascot(c, 0.6);
      });
      await _save('background', _paintBackground);
      await _save('foreground', (c) => _paintMascot(c, 0.56));
    });
  });
}
