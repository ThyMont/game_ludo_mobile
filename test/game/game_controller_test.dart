import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/players.dart';

/// Dado com valores fixos, para controlar o roteiro do teste.
class ScriptedDice extends Dice {
  ScriptedDice(this.values);
  final List<int> values;
  var _i = 0;
  @override
  int roll() => values[_i++ % values.length];
}

void main() {
  test('duas máquinas jogam uma partida inteira até alguém vencer', () async {
    final controller = GameController(
      dice: Dice(seed: 7),
      players: [
        BotPlayer(name: 'A', color: PlayerColor.red, thinkTime: Duration.zero),
        BotPlayer(
          name: 'B',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();

    for (var i = 0; i < 10000 && controller.winner == null; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(controller.winner, isNotNull);
    expect(controller.history.first.text, endsWith('venceu a partida!'));
    controller.dispose();
  });

  test('quatro máquinas também chegam ao fim', () async {
    final controller = GameController(
      dice: Dice(seed: 11),
      players: [
        for (final color in PlayerColor.values)
          BotPlayer(name: color.name, color: color, thinkTime: Duration.zero),
      ],
    )..start();
    for (var i = 0; i < 20000 && controller.winner == null; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(controller.winner, isNotNull);
    controller.dispose();
  });

  test('humano rola, escolhe a peça e a vez passa para a máquina', () async {
    final human = HumanPlayer(name: 'Você', color: PlayerColor.red);
    final controller = GameController(
      // Você: 6 (sai da base), 6 (anda 6), 3 (anda sozinha). Máquina: 1.
      dice: ScriptedDice([6, 6, 3, 1]),
      players: [
        human,
        BotPlayer(
          name: 'Máquina',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();
    await pumpEventQueue();

    expect(controller.canRoll, isTrue);
    controller.roll();
    await pumpEventQueue();

    // Com 6 e todas na base, as 4 opções dão no mesmo: sai sozinha.
    expect(controller.selectableMoves, isEmpty);
    expect(controller.state.pieces[PlayerColor.red]![0], 0);

    // Tirou 6: joga de novo. Agora há escolha: andar ou tirar outra peça.
    expect(controller.canRoll, isTrue);
    controller.roll();
    await pumpEventQueue();
    expect(controller.selectableMoves, hasLength(4));
    final advance = controller.selectableMoves.firstWhere((m) => !m.leavesBase);
    controller.pick(advance);
    await pumpEventQueue();
    expect(controller.state.pieces[PlayerColor.red]![0], 6);

    // Tirou 6 de novo: mais uma rolagem. Vem 3 e só a peça 0 pode andar,
    // então ela anda sozinha e a vez passa.
    controller.roll();
    await pumpEventQueue();
    expect(controller.state.pieces[PlayerColor.red]![0], 9);

    // A máquina tira 1, não pode sair da base, e a vez volta para você.
    expect(controller.history.first.text, 'Máquina tirou 1 e não pôde mover.');
    expect(controller.currentPlayer.color, PlayerColor.red);
    expect(controller.canRoll, isTrue);

    controller.dispose();
  });

  test('fechar a tela no meio da espera não gera erro', () async {
    final controller = GameController(
      players: [
        HumanPlayer(name: 'Você', color: PlayerColor.red),
        BotPlayer(
          name: 'Máquina',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();
    await pumpEventQueue();
    controller.dispose();
    await pumpEventQueue();
  });
}
