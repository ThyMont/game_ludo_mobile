// Prévia da escolha da cor na primeira abertura (imagens em build/previews).
// Rodar com: flutter test tool/previews/first_color_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/splash_screen.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/cor-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

Future<void> _open(
  WidgetTester tester,
  Size size,
  Map<String, String> s,
) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: LudoApp(store: MemoryStore(s), showSplash: true),
    ),
  );
  await tester.pump(SplashScreen.duration);
  await tester.pumpAndSettle();
}

const _portrait = Size(390, 844);
const _landscape = Size(827, 386);

void main() {
  setUpAll(() async {
    Future<void> f(String n, String p) async =>
        (FontLoader(n)..addFont(
              Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
            ))
            .load();
    await f('Nunito', 'assets/fonts/Nunito.ttf');
    await f('Fredoka', 'assets/fonts/Fredoka.ttf');
    await f(
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/'
          'MaterialIcons-Regular.otf',
    );
  });

  for (final (name, size) in const [
    ('em-pe', _portrait),
    ('deitado', _landscape),
  ]) {
    testWidgets('sequência $name', (tester) async {
      await _open(tester, size, {'ludo.themeMode': 'light'});
      await _shot(tester, '$name-1');
      await tester.tap(find.text('Azul'));
      await tester.pumpAndSettle();
      await _shot(tester, '$name-2');
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      await _shot(tester, '$name-3');
      await tester.tap(find.text('Jogo local'));
      await tester.pumpAndSettle();
      await _shot(tester, '$name-4');
    });
    for (final language in ['pt', 'en', 'es', 'fr']) {
      testWidgets('$language $name', (tester) async {
        await _open(tester, size, {
          'ludo.themeMode': 'dark',
          'ludo.language': language,
        });
        await _shot(tester, '$name-escuro-$language');
      });
    }
  }
}
