import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/capture_scene.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

GameState _state(Map<PlayerColor, List<int>> pieces) => GameState(
  players: PlayerColor.values,
  pieces: {
    for (final c in PlayerColor.values)
      c: pieces[c] ?? const [inBase, inBase, inBase, inBase],
  },
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingRoll,
);

/// Progresso de [color] na mesma casa em que o vermelho está em [red].
int _meet(PlayerColor color, int red) =>
    (red - color.startSquare) % trackLength;

void main() {
  for (final isometric in [false, true]) {
    testWidgets('captura do peão, isométrico: $isometric', (tester) async {
      // Em volta do tabuleiro, para os quatro lados, com duas vítimas
      // numa delas.
      for (final (from, to) in [(1, 2), (9, 12), (15, 20), (29, 31)]) {
        final state = ValueNotifier(
          _state({
            PlayerColor.red: [from, inBase, inBase, inBase],
            PlayerColor.yellow: [
              _meet(PlayerColor.yellow, to),
              inBase,
              inBase,
              inBase,
            ],
            if (from == 15)
              PlayerColor.blue: [
                _meet(PlayerColor.blue, to),
                inBase,
                inBase,
                inBase,
              ],
          }),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: ValueListenableBuilder(
              valueListenable: state,
              builder: (_, value, _) => BoardView(
                key: ValueKey(from),
                state: value,
                selectableMoves: const [],
                onPick: (_) {},
                isometric: isometric,
              ),
            ),
          ),
        );
        state.value = _state({
          PlayerColor.red: [to, inBase, inBase, inBase],
        });
        await tester.pump();
        var scenes = 0;
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          scenes += tester
              .widgetList<CustomPaint>(find.byType(CustomPaint))
              .where((p) => p.painter is CaptureScene)
              .length;
        }
        expect(scenes, greaterThan(10));
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('o toque vale da cabeça ao pé da peça, também em tela grande', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1600, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final isometric in [false, true]) {
      for (final at in [inBase, 5]) {
        var picks = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: BoardView(
                key: UniqueKey(),
                state: _state({
                  PlayerColor.red: [at, 20, 20, 20],
                  PlayerColor.yellow: [inBase, inBase, inBase, inBase],
                }),
                selectableMoves: [
                  Move(
                    color: PlayerColor.red,
                    pieceIndex: 0,
                    from: at,
                    to: at == inBase ? 0 : 7,
                  ),
                ],
                onPick: (_) => picks++,
                isometric: isometric,
              ),
            ),
          ),
        );
        final body = tester.getRect(
          find
              .descendant(
                of: find.byKey(const ValueKey('piece-red-0')),
                matching: find.byType(CustomPaint),
              )
              .first,
        );
        final foot = Offset(
          body.center.dx,
          body.top + body.height * (BoardStyle.pawnFoot - 0.04),
        );
        final reason = 'isométrico: $isometric, em $at';
        expect(body.height, greaterThan(60), reason: reason);
        final spots = [
          body.topCenter + const Offset(0, 2),
          body.center,
          foot,
          foot + Offset(body.width * 0.45, 0),
          foot - Offset(body.width * 0.45, 0),
          foot + Offset(0, body.width * 0.25),
        ];
        for (final spot in spots) {
          await tester.tapAt(spot);
        }
        expect(picks, spots.length, reason: reason);
      }
    }
    await tester.pumpWidget(const SizedBox());
  });
}
