import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/board_geometry.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/style/trail.dart';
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

Future<List<TrailMark> Function()> _play(
  WidgetTester tester,
  BoardStyleId style, {
  bool calm = false,
}) async {
  final store = MemoryStore();
  final settings = AppSettings(store)..boardStyle = style;
  Widget host(GameState s) => MediaQuery(
    data: MediaQueryData(disableAnimations: calm),
    child: AppScope(
      settings: settings,
      saves: GameSaves(store),
      sounds: SoundEffects(settings),
      child: MaterialApp(
        home: Center(
          child: SizedBox.square(
            dimension: 300,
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
  await tester.pumpWidget(host(_state(14)));
  return () =>
      (tester.state(find.byType(BoardView)) as dynamic).trailMarks
          as List<TrailMark>;
}

void main() {
  test('cada estilo tem o seu rastro', () {
    expect(boardStyleFor(BoardStyleId.classic).trail, TrailKind.none);
    expect(boardStyleFor(BoardStyleId.neon).trail, TrailKind.light);
    expect(boardStyleFor(BoardStyleId.wood).trail, TrailKind.footprints);
    expect(boardStyleFor(BoardStyleId.candy).trail, TrailKind.sprinkles);
    expect(boardStyleFor(BoardStyleId.elements).trail, TrailKind.elements);
  });

  testWidgets('nos Elementos, cada marca sabe de quem é a peça', (
    tester,
  ) async {
    final marks = await _play(tester, BoardStyleId.elements);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(marks(), isNotEmpty);
    expect(marks().every((m) => m.owner == PlayerColor.red), isTrue);
    await tester.pumpAndSettle();
    expect(marks(), isEmpty);
  });

  testWidgets('o Neon deixa uma faixa de luz que apaga sozinha', (
    tester,
  ) async {
    final marks = await _play(tester, BoardStyleId.neon);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 16));
    expect(marks(), isNotEmpty);
    await tester.pumpAndSettle();
    expect(marks(), isEmpty);
  });

  testWidgets('o Doce deixa confeitos em cada casa do caminho', (tester) async {
    final marks = await _play(tester, BoardStyleId.candy);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // A casa de saída e as 4 casas andadas em 600 ms deixaram confeitos.
    expect(marks().length, 5);
    expect(marks().first.at, BoardGeometry.pieceCenter(PlayerColor.red, 0, 10));
    await tester.pumpAndSettle();
    expect(marks(), isEmpty);
  });

  testWidgets('sem rastro no Clássico e com "reduzir movimento"', (
    tester,
  ) async {
    var marks = await _play(tester, BoardStyleId.classic);
    await tester.pump(const Duration(milliseconds: 300));
    expect(marks(), isEmpty);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    marks = await _play(tester, BoardStyleId.candy, calm: true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(marks(), isEmpty);
    await tester.pumpAndSettle();
  });
}
