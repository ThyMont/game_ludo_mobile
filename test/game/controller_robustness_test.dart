import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/players.dart';

import 'game_controller_test.dart' show ScriptedDice;

/// Máquina que falha na primeira vez que vai rolar.
class FlakyBot extends BotPlayer {
  FlakyBot({required super.color}) : super(name: 'X', thinkTime: Duration.zero);
  var failed = false;
  @override
  Future<void> waitForRoll(GameState state) {
    if (!failed) {
      failed = true;
      throw StateError('falha simulada');
    }
    return super.waitForRoll(state);
  }
}

/// Máquina que falha uma vez antes de cada rolagem.
class AlwaysFlakyBot extends BotPlayer {
  AlwaysFlakyBot({required super.color})
    : super(name: 'X', thinkTime: Duration.zero);
  var turns = 0;
  var _fail = true;
  @override
  Future<void> waitForRoll(GameState state) {
    final fail = _fail;
    _fail = !_fail;
    if (fail) throw StateError('falha simulada');
    turns++;
    return super.waitForRoll(state);
  }
}

void main() {
  test('o último aviso da vez da pessoa sempre libera o botão', () async {
    final human = HumanPlayer(name: 'Você', color: PlayerColor.red);
    final controller = GameController(
      dice: ScriptedDice([1, 2, 3, 4, 5]),
      players: [
        human,
        BotPlayer(
          name: 'B',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    );
    final seen = <bool>[];
    controller.addListener(() {
      final s = controller.state;
      if (s.phase == TurnPhase.awaitingRoll &&
          s.currentPlayer == PlayerColor.red) {
        seen.add(controller.canRoll);
      }
    });
    controller.start();
    for (var turn = 0; turn < 3; turn++) {
      await pumpEventQueue();
      expect(controller.canRoll, isTrue);
      controller.roll();
    }
    await pumpEventQueue();
    expect(seen, isNotEmpty);
    expect(seen.last, isTrue);
    controller.dispose();
  });

  test('um erro inesperado não deixa a partida parada', () async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    final controller = GameController(
      dice: ScriptedDice([1, 2, 3]),
      players: [
        FlakyBot(color: PlayerColor.red),
        BotPlayer(
          name: 'B',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();
    await pumpEventQueue();

    expect(errors, hasLength(1));
    expect(controller.history.length, greaterThan(1)); // seguiu jogando
    controller.dispose();
  });

  test('erros espalhados pela partida não a param de vez', () async {
    final previous = FlutterError.onError;
    FlutterError.onError = (_) {};
    addTearDown(() => FlutterError.onError = previous);

    final flaky = AlwaysFlakyBot(color: PlayerColor.red);
    final controller = GameController(
      dice: ScriptedDice([2, 3, 4, 5, 2, 3, 4, 5, 2, 3, 4, 5, 2, 3, 4, 5]),
      players: [
        flaky,
        BotPlayer(
          name: 'B',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();
    await pumpEventQueue(times: 200);
    expect(flaky.turns, greaterThan(4));
    controller.dispose();
  });
}
