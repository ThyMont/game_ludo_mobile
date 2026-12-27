import 'dart:math';

import 'package:vludo_engine/vludo_engine.dart';
import 'package:test/test.dart';

/// Joga muitas partidas com dado e escolhas aleatórias e confere que o
/// motor nunca entra em estado inválido e que toda partida termina.
void main() {
  const engine = GameEngine();

  for (final players in [
    [PlayerColor.red, PlayerColor.yellow],
    PlayerColor.values,
  ]) {
    test('${players.length} jogadores: 200 partidas aleatórias terminam', () {
      for (var seed = 0; seed < 200; seed++) {
        final dice = Dice(seed: seed);
        final choose = Random(seed);
        var state = engine.newGame(players);
        var steps = 0;

        while (!state.isFinished) {
          expect(++steps, lessThan(20000), reason: 'partida $seed não acaba');
          state = engine.roll(state, dice.roll()).state;
          if (state.phase == TurnPhase.awaitingMove) {
            final moves = engine.legalMoves(state);
            expect(moves, isNotEmpty);
            state = engine
                .applyMove(state, moves[choose.nextInt(moves.length)])
                .state;
          }
          for (final pieces in state.pieces.values) {
            expect(pieces, hasLength(piecesPerPlayer));
            for (final p in pieces) {
              expect(p, inInclusiveRange(inBase, finishedProgress));
            }
          }
        }

        expect(state.winner, isNotNull);
        expect(state.hasWon(state.winner!), isTrue);
        expect(state.runnerUp, isNotNull);
        expect(state.runnerUp, isNot(state.winner));
        if (players.length > 2) expect(state.hasWon(state.runnerUp!), isTrue);
      }
    });
  }
}
