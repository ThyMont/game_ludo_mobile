import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/players.dart';

import 'game_controller_test.dart' show ScriptedDice;

const _f = finishedProgress;
const _you = PlayerColor.red;
const _bot = PlayerColor.green;
const _other = PlayerColor.yellow;

/// Você (vermelho) contra 2 máquinas, com [turn] a uma casa de ganhar.
GameController _almost(
  PlayerColor turn, {
  Future<bool> Function()? ask,
  List<int> dice = const [1, 2],
}) {
  const colors = [_you, _bot, _other];
  return GameController(
    dice: ScriptedDice(dice),
    askContinue: ask,
    moveAnimation: (_) => const Duration(seconds: 1),
    players: [
      HumanPlayer(name: 'Você', color: _you),
      for (final c in const [_bot, _other])
        BotPlayer(name: c.name, color: c, thinkTime: Duration.zero),
    ],
    initialState: GameState(
      players: colors,
      pieces: {
        for (final c in colors)
          c: c == turn ? const [_f, _f, _f, 55] : const [_f, 10, 20, 30],
      },
      currentPlayerIndex: colors.indexOf(turn),
      phase: TurnPhase.awaitingRoll,
      captures: const {_other: 1},
    ),
  );
}

void main() {
  test('o fim e a coroa esperam a peça chegar ao centro', () {
    fakeAsync((async) {
      final c = _almost(_you);
      expect(c.leader, _you); // 3 peças no centro
      c.start();
      async.flushMicrotasks();
      c.roll();
      async.elapse(const Duration(milliseconds: 500));
      // No jogo local, a sua vitória encerra a partida.
      expect(c.state.isFinished, isTrue);
      expect(c.settled, isFalse);
      async.elapse(const Duration(milliseconds: 600));
      expect(c.settled, isTrue);
      expect(c.winner!.color, _you);
      expect(placementOf(c.state, _other), 2); // mais capturas
      c.dispose();
    });
  });

  test('a máquina ganhou: sem continuar, vale a colocação de agora', () {
    fakeAsync((async) {
      var asked = 0;
      final c = _almost(
        _bot,
        ask: () async {
          asked++;
          return false;
        },
      )..start();
      async.elapse(const Duration(milliseconds: 500));
      expect(asked, 0); // a peça ainda anda
      async.elapse(const Duration(seconds: 1));
      expect(asked, 1);
      expect(c.state.isFinished, isTrue);
      expect(c.state.runnerUp, isNull);
      expect(placementOf(c.state, _you), 3);
      c.dispose();
    });
  });

  test('continuando, joga até sair o 2º lugar', () {
    fakeAsync((async) {
      final c = _almost(_bot, ask: () async => true)..start();
      async.elapse(const Duration(seconds: 2));
      expect(c.playingForSecond, isTrue);
      expect(c.leader, _bot);
      for (var i = 0; i < 5000 && !c.state.isFinished; i++) {
        if (c.canRoll) c.roll();
        if (c.selectableMoves.isNotEmpty) c.pick(c.selectableMoves.first);
        async.elapse(const Duration(seconds: 1));
      }
      expect(c.state.isFinished, isTrue);
      expect(c.state.runnerUp, isIn([_you, _other]));
      c.dispose();
    });
  });

  test('encerrar no meio da vez da pessoa para a partida', () {
    fakeAsync((async) {
      final c = _almost(_bot, ask: () async => true, dice: [1, 2, 3])..start();
      for (var i = 0; i < 20 && !c.canRoll; i++) {
        async.elapse(const Duration(seconds: 1));
      }
      expect(c.canRoll, isTrue);
      c.finish();
      async.elapse(const Duration(seconds: 5));
      expect(c.state.isFinished, isTrue);
      expect(c.canRoll, isFalse);
      expect(c.winner!.color, _bot);
      c.dispose();
    });
  });
}
