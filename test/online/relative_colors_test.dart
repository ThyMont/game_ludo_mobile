import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/online/relative_colors.dart';

void main() {
  test('quem joga aparece sempre na cor preferida', () {
    for (final seat in PlayerColor.values) {
      for (final preferred in PlayerColor.values) {
        final colors = RelativeColors.forSeat(seat, preferred);
        expect(colors.color(seat), preferred);
        // Ninguém fica com a mesma cor e a ordem em volta não muda.
        final seen = [for (final c in PlayerColor.values) colors.color(c)];
        expect(seen.toSet(), hasLength(4));
        for (var i = 0; i < 4; i++) {
          expect((seen[(i + 1) % 4].index - seen[i].index) % 4, 1);
        }
      }
    }
  });

  test('a partida anda igual com as cores trocadas', () {
    const engine = GameEngine();
    for (final preferred in PlayerColor.values) {
      final colors = RelativeColors.forSeat(PlayerColor.green, preferred);
      final dice = Dice(seed: preferred.index + 1);
      var server = engine.newGame(PlayerColor.values);
      var screen = colors.state(server);
      for (var i = 0; i < 4000 && !server.isFinished; i++) {
        final StepResult a;
        final StepResult b;
        if (server.phase == TurnPhase.awaitingRoll) {
          final value = dice.roll();
          a = engine.roll(server, value);
          b = engine.roll(screen, value);
        } else {
          final moves = engine.legalMoves(server);
          expect(engine.legalMoves(screen), moves.map(colors.move));
          final move = moves[i % moves.length];
          a = engine.applyMove(server, move);
          b = engine.applyMove(screen, colors.move(move));
        }
        server = a.state;
        screen = b.state;
        expect(screen.toJson(), colors.state(server).toJson());
        expect(
          b.events.map(eventToJson),
          a.events.map((e) => eventToJson(colors.event(e))),
        );
      }
      expect(server.isFinished, isTrue);
    }
  });
}
