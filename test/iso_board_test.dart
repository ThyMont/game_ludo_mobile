import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/board_geometry.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/iso_board.dart';
import 'package:material_ui/material_ui.dart';

const _size = Size(600, 400);

GameState _state(Map<PlayerColor, List<int>> pieces) => GameState(
  players: const [PlayerColor.red, PlayerColor.yellow],
  pieces: pieces,
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingMove,
  lastRoll: 2,
);

Widget _board(
  GameState state, {
  List<Move> moves = const [],
  ValueChanged<Move>? onPick,
  int turns = 0,
}) => MaterialApp(
  home: Center(
    child: SizedBox.fromSize(
      size: _size,
      child: BoardView(
        state: state,
        selectableMoves: moves,
        onPick: onPick ?? (_) {},
        isometric: true,
        quarterTurns: turns,
      ),
    ),
  ),
);

void main() {
  test('o losango cabe na tela e a base de quem joga fica na frente', () {
    for (final size in const [_size, Size(300, 400), Size(900, 300)]) {
      final iso = IsoProjection(size);
      final back = iso.project(Offset.zero);
      final right = iso.project(const Offset(15, 0));
      final front = iso.project(const Offset(15, 15), -IsoProjection.thickness);
      final left = iso.project(const Offset(0, 15));
      expect(back.dy, greaterThanOrEqualTo(0));
      expect(front.dy, lessThanOrEqualTo(size.height));
      expect(left.dx, greaterThanOrEqualTo(-0.01));
      expect(right.dx, lessThanOrEqualTo(size.width + 0.01));
      expect(front.dx, closeTo(size.width / 2, 0.01));
      expect(front.dy, greaterThan(left.dy));
    }
  });

  test('um deslocamento na tela volta certo para o tabuleiro', () {
    final iso = IsoProjection(_size);
    const d = Offset(0.3, -0.2);
    final moved =
        iso.project(IsoProjection.unproject(d)) - iso.project(Offset.zero);
    expect(moved.dx, closeTo(d.dx * iso.cell, 0.001));
    expect(moved.dy, closeTo(d.dy * iso.cell, 0.001));
  });

  testWidgets('entre peças vizinhas, vale a mais perto do dedo', (
    tester,
  ) async {
    for (var turns = 0; turns < 4; turns++) {
      final picked = <int>[];
      const moves = [
        Move(color: PlayerColor.red, pieceIndex: 0, from: 1, to: 3),
        Move(color: PlayerColor.red, pieceIndex: 1, from: 2, to: 4),
      ];
      await tester.pumpWidget(
        _board(
          _state({
            PlayerColor.red: [1, 2, -1, -1],
            PlayerColor.yellow: [-1, -1, -1, -1],
          }),
          moves: moves,
          onPick: (m) => picked.add(m.pieceIndex),
          turns: turns,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final a = tester.getCenter(find.byKey(const ValueKey('piece-red-0')));
      final b = tester.getCenter(find.byKey(const ValueKey('piece-red-1')));
      await tester.tapAt(Offset.lerp(a, b, 0.4)!);
      await tester.tapAt(Offset.lerp(a, b, 0.6)!);
      expect(picked, [0, 1], reason: 'giro $turns');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a peça sai da base e termina na casa de saída', (tester) async {
    const yellow = [-1, -1, -1, -1];
    await tester.pumpWidget(
      _board(
        _state({
          PlayerColor.red: [-1, -1, -1, -1],
          PlayerColor.yellow: yellow,
        }),
      ),
    );
    await tester.pumpWidget(
      _board(
        _state({
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: yellow,
        }),
      ),
    );
    await tester.pumpAndSettle();
    final iso = IsoProjection(_size);
    final origin = tester.getTopLeft(find.byType(BoardView));
    final piece = tester.getCenter(find.byKey(const ValueKey('piece-red-0')));
    final cell =
        origin + iso.project(BoardGeometry.pieceCenter(PlayerColor.red, 0, 0));
    // O pé fica no centro da casa; o corpo, logo acima.
    expect(piece.dx, closeTo(cell.dx, 0.5));
    expect(piece.dy, lessThan(cell.dy));
    expect(piece.dy, greaterThan(cell.dy - iso.cell));
    expect(tester.takeException(), isNull);
  });
}
