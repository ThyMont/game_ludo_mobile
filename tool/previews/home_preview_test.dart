// Prévia da tela inicial em temas, tamanhos e idiomas (imagens em
// build/previews).
// Rodar com: flutter test tool/previews/home_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/app_features.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/home_screen.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _shot(
  WidgetTester tester,
  String name,
  Size size, {
  Map<String, String> settings = const {},
  bool saved = true,
  bool all = false,
  bool down = false,
  EdgeInsets bars = EdgeInsets.zero,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  final padding = FakeViewPadding(
    left: bars.left * 2,
    top: bars.top * 2,
    right: bars.right * 2,
    bottom: bars.bottom * 2,
  );
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  addTearDown(tester.view.reset);
  final store = MemoryStore({'ludo.tutorialSeen': 'true', ...settings});
  if (saved) {
    await GameSaves(store).save(
      SavedGame(
        setup: LocalGameSetup.standard,
        state: GameState.initial(PlayerColor.values),
      ),
    );
  }
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: LudoApp(
        store: store,
        version: '0.1.0 (3)',
        serverProbe: (_) async => down ? ServerCheck.down : ServerCheck.up,
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  if (all) {
    // Como fica quando Personagens e Loja forem ligados.
    Navigator.of(tester.element(find.byType(HomeScreen))).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => const HomeScreen(
          features: AppFeatures(characters: true, shop: true),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
  expect(tester.takeException(), isNull, reason: name);
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/previews/home-$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  await tester.pumpWidget(const SizedBox());
}

const _tall = Size(412, 892);
const _wide = Size(892, 412);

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

  for (final style in BoardStyleId.values) {
    for (final theme in ['light', 'dark']) {
      testWidgets('${style.name} $theme', (tester) async {
        final settings = {
          'ludo.boardStyle': style.name,
          'ludo.themeMode': theme,
        };
        await _shot(
          tester,
          '${style.name}-$theme-p',
          _tall,
          settings: settings,
          bars: const EdgeInsets.only(top: 28, bottom: 24),
        );
        await _shot(
          tester,
          '${style.name}-$theme-l',
          _wide,
          settings: settings,
        );
      });
    }
  }

  testWidgets('Loja e Personagens ligados', (tester) async {
    await _shot(tester, 'todos-p', _tall, all: true);
    await _shot(tester, 'todos-l', _wide, all: true);
    await _shot(tester, 'todos-sem-partida-p', _tall, all: true, saved: false);
  });

  testWidgets('estados e tamanhos', (tester) async {
    for (final (name, size) in [('p', _tall), ('l', _wide)]) {
      await _shot(
        tester,
        'duas-partidas-$name',
        size,
        settings: {'ludo.online.session': 'x'},
      );
    }
    await _shot(tester, 'nova-p', _tall, saved: false);
    await _shot(tester, 'nova-l', _wide, saved: false);
    await _shot(tester, 'sem-servidor-p', const Size(360, 640), down: true);
    await _shot(
      tester,
      'tres-botoes-l',
      const Size(827, 386),
      down: true,
      bars: const EdgeInsets.only(right: 48),
    );
    await _shot(tester, 'tablet-l', const Size(1280, 800));
    await _shot(tester, 'tablet-p', const Size(800, 1280));
    for (final language in ['en', 'es', 'fr']) {
      final settings = {'ludo.language': language, 'ludo.textSize': 'large'};
      await _shot(
        tester,
        '$language-p',
        const Size(360, 720),
        settings: settings,
      );
      await _shot(
        tester,
        '$language-l',
        const Size(640, 360),
        settings: settings,
      );
    }
  });
}
