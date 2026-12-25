// Prévia do estilo Cães (imagens em build/previews).
// Rodar com: flutter test tool/previews/dogs_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/colors.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/style/dogs_style.dart';
import 'package:material_ui/material_ui.dart';

GameState _state({int red = 30}) => GameState(
  players: PlayerColor.values,
  pieces: {
    PlayerColor.red: [red, 3, inBase, inBase],
    PlayerColor.green: [14, inBase, inBase, inBase],
    PlayerColor.yellow: [inBase, inBase, inBase, 22],
    PlayerColor.blue: [53, 40, inBase, inBase],
  },
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingRoll,
);

Future<void> _save(WidgetTester tester, GlobalKey key, String name) =>
    tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/caes-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

Widget _host(
  AppSettings settings,
  LudoPalette palette,
  GlobalKey key,
  Widget child,
) {
  final store = MemoryStore();
  return AppScope(
    settings: settings,
    saves: GameSaves(store),
    sounds: SoundEffects(settings),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: palette.brightness, extensions: [palette]),
      home: Scaffold(
        body: RepaintBoundary(key: key, child: child),
      ),
    ),
  );
}

void main() {
  const style = DogsStyle();

  for (final (name, palette, turns, isometric) in [
    ('claro', LudoPalette.light, 0, false),
    ('escuro-girado', LudoPalette.dark, 2, false),
    ('isometrico', LudoPalette.light, 0, true),
  ]) {
    testWidgets('tabuleiro $name', (tester) async {
      tester.view.physicalSize = const Size(560, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final settings = AppSettings(MemoryStore())
        ..boardStyle = BoardStyleId.dogs;
      final key = GlobalKey();
      await tester.pumpWidget(
        _host(
          settings,
          palette,
          key,
          CustomPaint(
            painter: style.background(palette.brightness),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 80),
              child: BoardView(
                state: _state(),
                selectableMoves: const [],
                onPick: (_) {},
                quarterTurns: turns,
                isometric: isometric,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await _save(tester, key, 'tabuleiro-$name');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('peças de perto', (tester) async {
    tester.view.physicalSize = const Size(520, 220);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = AppSettings(MemoryStore())..boardStyle = BoardStyleId.dogs;
    final key = GlobalKey();
    await tester.pumpWidget(
      _host(
        settings,
        LudoPalette.light,
        key,
        Container(
          color: const Color(0xFFF5ECDD),
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final c in PlayerColor.values)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 84,
                      child: style.piece(
                        color: c,
                        diameter: 84,
                        palette: LudoPalette.light,
                        lifted: false,
                        selectable: false,
                      ),
                    ),
                    const SizedBox(height: 10),
                    style.pawn(
                      color: c,
                      width: 50,
                      palette: LudoPalette.light,
                      lifted: false,
                      selectable: false,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    await _save(tester, key, 'pecas');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rastro de patinhas', (tester) async {
    tester.view.physicalSize = const Size(600, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = AppSettings(MemoryStore())..boardStyle = BoardStyleId.dogs;
    final key = GlobalKey();
    Widget board(GameState s) => _host(
      settings,
      LudoPalette.light,
      key,
      Padding(
        padding: const EdgeInsets.all(16),
        child: BoardView(state: s, selectableMoves: const [], onPick: (_) {}),
      ),
    );
    await tester.pumpWidget(board(_state(red: 10)));
    await tester.pumpWidget(board(_state(red: 16)));
    for (var t = 0; t < 1000; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _save(tester, key, 'rastro');
    await tester.pumpWidget(const SizedBox());
  });

  for (final won in [true, false]) {
    testWidgets('fim ${won ? 'vitoria' : 'derrota'}', (tester) async {
      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: CustomPaint(
            size: const Size(400, 600),
            painter: style.background(Brightness.light),
            foregroundPainter: EndEffectPainter(
              style: BoardStyleId.dogs,
              won: won,
              time: 3,
              colors: PlayerColor.values.map(style.pieceColor).toList(),
              winnerColor: style.pieceColor(PlayerColor.red),
            ),
          ),
        ),
      );
      await _save(tester, key, 'fim-${won ? 'vitoria' : 'derrota'}');
    });
  }
}
