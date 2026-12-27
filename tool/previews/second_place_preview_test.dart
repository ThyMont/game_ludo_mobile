// Prévia do novo fim de partida: coroa, "continuar pelo 2º lugar", quem
// ganhou assistindo e placar (imagens em build/previews). Rodar com:
// flutter test tool/previews/second_place_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/ui/winner_notice.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/second_place_screen_test.dart';

final _key = GlobalKey();

Widget _wrap(Widget app) => RepaintBoundary(key: _key, child: app);

Future<void> _shot(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/fim-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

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
    void phone(WidgetTester tester) {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
    }

    for (final mode in ['light', 'dark']) {
      final settings = {'ludo.themeMode': mode, 'ludo.language': 'pt'};
      testWidgets('local $name $mode', (tester) async {
        phone(tester);
        await playLocal(
          tester,
          winner: PlayerColor.yellow,
          settings: settings,
          wrap: _wrap,
          onScreen: (s) => _shot(tester, '$s-$name-$mode'),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        await _shot(tester, 'pergunta-$name-$mode');
        await tester.tap(find.text('Ver placar'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        expect(find.byType(EndOverlay), findsOneWidget);
        await _shot(tester, 'placar-$name-$mode');
      });

      testWidgets('online $name $mode', (tester) async {
        phone(tester);
        for (final (seat, what) in const [(0, 'ganhou'), (1, 'aviso')]) {
          final table = await FriendsRoom.open(
            tester,
            settings: settings,
            wrap: _wrap,
          );
          await table.win(seat);
          await table.until(
            seat == 0 ? find.byType(WinnerCard) : find.byType(WinnerBanner),
          );
          await tester.pump(const Duration(milliseconds: 600));
          await _shot(tester, 'online-$what-$name-$mode');
          if (seat == 0) {
            await tester.tap(find.text('Assistir'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 600));
            await _shot(tester, 'online-assistindo-$name-$mode');
          }
          await table.close();
        }
      });
    }
  }
}
