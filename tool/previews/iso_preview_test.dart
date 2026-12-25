// Prévia das telas em paisagem, com o tabuleiro isométrico (imagens em
// build/previews).
// Rodar com: flutter test tool/previews/iso_preview_test.dart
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
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/landscape_screens.dart';

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/iso-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

/// Partida no meio, na vez da pessoa (vermelho), que tirou 4.
SavedGame _midGame() => SavedGame(
  setup: LocalGameSetup.standard,
  state: GameState(
    players: PlayerColor.values,
    pieces: {
      PlayerColor.red: [30, 14, finishedProgress, inBase],
      PlayerColor.green: [14, 14, 52, inBase],
      PlayerColor.yellow: [inBase, finishedProgress, 9, 44],
      PlayerColor.blue: [53, 37, inBase, inBase],
    },
    currentPlayerIndex: 0,
    phase: TurnPhase.awaitingMove,
    lastRoll: 4,
  ),
  lastRoll: 4,
  lastRollBy: PlayerColor.red,
);

Future<void> _open(
  WidgetTester tester,
  Size size, {
  BoardStyleId style = BoardStyleId.classic,
  String theme = 'light',
  SavedGame? game,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
  final store = MemoryStore({
    'ludo.tutorialSeen': 'true',
    'ludo.boardStyle': style.name,
    'ludo.themeMode': theme,
  });
  if (game != null) await GameSaves(store).save(game);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: LudoApp(store: store),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _steps(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

const _phone = Size(915, 412);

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
  for (final (style, theme) in [
    for (final s in BoardStyleId.values) (s, 'light'),
    (BoardStyleId.classic, 'dark'),
    (BoardStyleId.neon, 'dark'),
    (BoardStyleId.candy, 'dark'),
  ]) {
    testWidgets('partida ${style.name} $theme', (tester) async {
      await _open(tester, _phone, style: style, theme: theme, game: _midGame());
      await tester.tap(find.text('Continuar partida'));
      await _steps(tester, 900);
      await _shot(tester, '${style.name}-$theme');
      // Anda da casa 14 à 18 e captura; fotos no meio do pulo e depois.
      await tester.tap(find.byKey(const ValueKey('piece-red-1')));
      await _steps(tester, 380);
      await _shot(tester, '${style.name}-$theme-andando');
      await _steps(tester, 360);
      await _shot(tester, '${style.name}-$theme-depois');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final size in const [
    Size(745, 386),
    Size(640, 360),
    Size(800, 360),
    Size(1280, 800),
    Size(412, 900),
  ]) {
    final name = '${size.width.round()}x${size.height.round()}';
    testWidgets('partida em $name', (tester) async {
      await _open(tester, size, game: _midGame());
      await tester.tap(find.text('Continuar partida'));
      await _steps(tester, 900);
      await _shot(tester, name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  Widget wrap(Widget app) => RepaintBoundary(key: _key, child: app);
  for (final (size, text) in const [
    (_phone, 'medium'),
    (Size(640, 360), 'large'),
    (Size(412, 900), 'medium'),
  ]) {
    final suffix = '${size.width.round()}x${size.height.round()}';
    testWidgets('menus em $suffix', (tester) async {
      Future<void> shot(String name) => _shot(tester, 'menu-$name-$suffix');
      final settings = {'ludo.textSize': text};
      await visitMenus(
        tester,
        size,
        settings: settings,
        wrap: wrap,
        onScreen: shot,
      );
      await visitEnd(tester, size, wrap: wrap, onScreen: shot);
      await visitOnline(
        tester,
        size,
        settings: settings,
        wrap: wrap,
        onScreen: shot,
      );
    });
  }
}
