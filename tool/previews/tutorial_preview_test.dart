// Prévia do tutorial e do dado antes da primeira rolagem (imagens em
// build/previews).
// Rodar com: flutter test tool/previews/tutorial_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/tutorial-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

Future<void> _steps(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(
  WidgetTester tester,
  Size size,
  Map<String, String> settings,
) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: LudoApp(
        store: MemoryStore({'ludo.tutorialSeen': 'true', ...settings}),
      ),
    ),
  );
  await _steps(tester, 1000);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 15));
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

  // O dado antes de alguém rolar, no tutorial e na partida.
  for (final style in BoardStyleId.values) {
    for (final theme in ['light', 'dark']) {
      testWidgets('dado parado ${style.name} $theme', (tester) async {
        final settings = {
          'ludo.boardStyle': style.name,
          'ludo.themeMode': theme,
        };
        await _open(tester, _portrait, settings);
        await tester.tap(find.byTooltip('Como jogar'));
        await _steps(tester, 600);
        await tester.tap(find.text('Tire 1 ou 6 para sair da base'));
        await _steps(tester, 1700);
        await _shot(tester, 'dado-${style.name}-$theme');
        await _close(tester);

        await _open(tester, _portrait, settings);
        await tester.tap(find.text('Jogo local'));
        await _steps(tester, 600);
        await tester.tap(find.text('Iniciar partida'));
        for (
          var i = 0;
          i < 300 &&
              tester
                  .widgetList(find.text('Rolar dado'))
                  .followedBy(tester.widgetList(find.text('Aguarde…')))
                  .isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        await _shot(tester, 'partida-${style.name}-$theme');
        await _close(tester);
      });
    }
  }

  // Todas as lições, em pé e deitado.
  for (final (size, text) in const [
    (_landscape, 'medium'),
    (Size(640, 360), 'large'),
    (_portrait, 'medium'),
  ]) {
    final name = '${size.width.round()}x${size.height.round()}';
    testWidgets('lições em $name', (tester) async {
      await _open(tester, size, {
        'ludo.themeMode': 'dark',
        'ludo.textSize': text,
      });
      await tester.tap(find.byTooltip('Como jogar'));
      await _steps(tester, 600);
      await tester.ensureVisible(find.text('Fazer o tutorial completo'));
      await tester.tap(find.text('Fazer o tutorial completo'));
      await _steps(tester, 700);
      Finder button(String label) => find.widgetWithText(FilledButton, label);
      var shot = 0;
      Future<void> next() => _shot(tester, 'licao-$name-${shot++}');
      await next();
      for (
        var i = 0;
        i < 600 && find.text('Pronto para jogar!').evaluate().isEmpty;
        i++
      ) {
        final board = tester.widgetList<BoardView>(find.byType(BoardView)).last;
        if (button('Próxima regra').evaluate().isNotEmpty) {
          await tester.tap(button('Próxima regra'));
          await _steps(tester, 400);
          await next();
        } else if (button('Concluir').evaluate().isNotEmpty) {
          await tester.tap(button('Concluir'));
        } else if (button('Rolar dado').evaluate().isNotEmpty) {
          await tester.tap(button('Rolar dado'));
        } else if (board.selectableMoves.isNotEmpty) {
          board.onPick(board.selectableMoves.first);
        }
        await _steps(tester, 150);
      }
      await _steps(tester, 500);
      await next();
      await _close(tester);
    });
  }
}
