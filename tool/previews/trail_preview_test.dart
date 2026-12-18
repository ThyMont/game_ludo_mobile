// Prévia do rastro das peças em cada estilo (imagens em build/previews).
// Rodar com: flutter test tool/previews/trail_preview_test.dart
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
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

GameState _state(int red) => GameState(
  players: const [PlayerColor.red, PlayerColor.yellow],
  pieces: {
    PlayerColor.red: [red, inBase, inBase, inBase],
    PlayerColor.yellow: [inBase, inBase, inBase, inBase],
  },
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingRoll,
);

void main() {
  final cases = [
    ('neon-escuro', BoardStyleId.neon, LudoPalette.dark, null),
    (
      'madeira-pegadas',
      BoardStyleId.wood,
      LudoPalette.light,
      TrailKind.footprints,
    ),
    ('madeira-folhas', BoardStyleId.wood, LudoPalette.light, TrailKind.leaves),
    ('doce-claro', BoardStyleId.candy, LudoPalette.light, null),
  ];
  for (final (name, style, palette, trail) in cases) {
    for (final ms in [500, 850, 1300]) {
      testWidgets('rastro $name $ms', (tester) async {
        tester.view.physicalSize = const Size(600, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        BoardViewDebug.trail = trail;
        addTearDown(() => BoardViewDebug.trail = null);
        final store = MemoryStore();
        final settings = AppSettings(store)..boardStyle = style;
        final key = GlobalKey();
        Widget host(GameState s) => AppScope(
          settings: settings,
          saves: GameSaves(store),
          sounds: SoundEffects(settings),
          child: MaterialApp(
            theme: ThemeData(
              brightness: palette.brightness,
              extensions: [palette],
            ),
            home: Scaffold(
              backgroundColor: palette.background,
              body: RepaintBoundary(
                key: key,
                child: Container(
                  color: palette.background,
                  padding: const EdgeInsets.all(16),
                  child: BoardView(
                    state: s,
                    selectableMoves: const [],
                    onPick: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(host(_state(10)));
        await tester.pumpWidget(host(_state(16)));
        for (var t = 0; t < ms; t += 16) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/previews/rastro-$name-$ms.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        });
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
