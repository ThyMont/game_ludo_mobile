// Prévia da escolha entre voltar à partida com amigos e desistir dela
// (imagens em build/previews). Rodar com:
// flutter test tool/previews/leave_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/online/online_invite_test.dart' show InviteScene;
import '../../test/online/online_leave_test.dart';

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
    ('em-pe', Size(390, 844)),
    ('deitado', Size(827, 386)),
  ]) {
    testWidgets(name, (tester) async {
      final s = await InviteScene.open(tester, players: 2);
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      await leaveMatch(
        s,
        extra: const {'ludo.language': 'pt'},
        wrap: (app) => RepaintBoundary(key: _key, child: app),
      );
      await tester.runAsync(() async {
        final boundary =
            _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/sair-$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      await s.close();
    });
  }
}
