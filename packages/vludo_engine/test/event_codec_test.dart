import 'dart:convert';
import 'dart:math';

import 'package:test/test.dart';
import 'package:vludo_engine/vludo_engine.dart';

/// Joga partidas aleatórias e confere que todo evento e estado sobrevive
/// à ida e volta pelo JSON, como acontece no modo online.
void main() {
  const engine = GameEngine();

  test('eventos e estados voltam iguais do JSON', () {
    final dice = Dice(seed: 7);
    final choose = Random(7);
    var state = engine.newGame(PlayerColor.values);
    final seen = <String>{};
    for (var step = 0; step < 5000 && !state.isFinished; step++) {
      final StepResult result;
      if (state.phase == TurnPhase.awaitingRoll) {
        result = engine.roll(state, dice.roll());
      } else {
        final moves = engine.legalMoves(state);
        result = engine.applyMove(state, moves[choose.nextInt(moves.length)]);
      }
      for (final event in result.events) {
        final json = jsonDecode(jsonEncode(eventToJson(event)));
        final back = eventFromJson((json as Map).cast<String, Object?>());
        expect(jsonEncode(eventToJson(back)), jsonEncode(eventToJson(event)));
        seen.add(json['type'] as String);
      }
      state = result.state;
      final back = GameState.fromJson(
        (jsonDecode(jsonEncode(state.toJson())) as Map).cast<String, Object?>(),
      );
      expect(jsonEncode(back.toJson()), jsonEncode(state.toJson()));
    }
    expect(state.isFinished, isTrue);
    expect(
      seen,
      containsAll(['diceRolled', 'pieceMoved', 'turnPassed', 'gameWon']),
    );
  });

  test('movimento com captura volta igual', () {
    const move = Move(
      color: PlayerColor.red,
      pieceIndex: 2,
      from: 10,
      to: 14,
      captures: [Capture(PlayerColor.blue, 1)],
    );
    final back = moveFromJson(
      (jsonDecode(jsonEncode(moveToJson(move))) as Map).cast<String, Object?>(),
    );
    expect(back, move);
    expect(back.captures, move.captures);
  });
}
