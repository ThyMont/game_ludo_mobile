// Prévia dos cartões dos jogadores em pé e deitado, com a coroa em quem
// lidera (imagens em build/previews).
// Rodar com: flutter test tool/previews/chips_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/second_place_screen_test.dart' show FriendsRoom;

final _key = GlobalKey();

Widget _wrap(Widget app) => RepaintBoundary(key: _key, child: app);

Future<void> _shot(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/cartoes-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

/// Vez da pessoa (vermelho). Com [leader], alguém lidera sozinho.
SavedGame _game(PlayerColor? leader) => SavedGame(
  setup: LocalGameSetup.standard,
  state: GameState(
    players: PlayerColor.values,
    pieces: {
      for (final c in PlayerColor.values)
        c: c == leader
            ? [finishedProgress, finishedProgress, 30, inBase]
            : [14, inBase, inBase, inBase],
    },
    currentPlayerIndex: 0,
    phase: TurnPhase.awaitingRoll,
  ),
);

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

  for (final (name, size, leader, theme, text) in const [
    ('em-pe', Size(392, 844), PlayerColor.red, 'dark', 'medium'),
    ('sem-coroa', Size(827, 386), null, 'dark', 'medium'),
    ('coroa-voce', Size(827, 386), PlayerColor.red, 'dark', 'medium'),
    ('coroa-azul', Size(827, 386), PlayerColor.blue, 'light', 'medium'),
    ('pequeno', Size(640, 360), PlayerColor.green, 'light', 'large'),
    ('tablet', Size(1280, 800), PlayerColor.yellow, 'light', 'medium'),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      final store = MemoryStore({
        'ludo.tutorialSeen': 'true',
        'ludo.boardStyle': 'elements',
        'ludo.themeMode': theme,
        'ludo.textSize': text,
      });
      await GameSaves(store).save(_game(leader));
      await tester.pumpWidget(_wrap(LudoApp(store: store)));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Continuar partida'));
      for (var t = 0; t < 900; t += 16) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await _shot(tester, name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('online', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(827, 386) * 2;
    addTearDown(tester.view.reset);
    final table = await FriendsRoom.open(
      tester,
      settings: const {'ludo.themeMode': 'dark', 'ludo.language': 'pt'},
      wrap: _wrap,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await _shot(tester, 'online');
    await table.close();
  });
}
