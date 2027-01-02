// Prévia da sala com amigos: criar, esperar com a caixinha dos bots e a
// partida completada (imagens em build/previews). Rodar com:
// flutter test tool/previews/room_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/online/online_fill_bots_test.dart';

final _key = GlobalKey();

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
    ('em-pe', Size(384, 823)),
    ('deitado', Size(823, 384)),
    ('celular-em-pe', Size(384, 724)),
    ('celular-deitado', Size(775, 366)),
    ('tablet-em-pe', Size(960, 1480)),
    ('tablet-deitado', Size(1536, 904)),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      await playRoom(
        tester,
        fill: true,
        settings: const {'ludo.boardStyle': 'wood', 'ludo.themeMode': 'dark'},
        wrap: (app) => RepaintBoundary(key: _key, child: app),
        onScreen: (screen) => tester.runAsync(() async {
          final boundary =
              _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/previews/sala-$screen-$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        }),
      );
    });
  }
}
