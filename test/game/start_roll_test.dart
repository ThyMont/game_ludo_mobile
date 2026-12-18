import 'dart:math' as math;

import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/start_roll.dart';
import 'package:test/test.dart';

/// Devolve os valores de dado em ordem (cada valor v vira nextInt = v - 1).
class _Fixed implements math.Random {
  _Fixed(this.values);
  final List<int> values;
  var _i = 0;
  @override
  int nextInt(int max) => values[_i++] - 1;
  @override
  bool nextBool() => throw UnimplementedError();
  @override
  double nextDouble() => throw UnimplementedError();
}

void main() {
  const all = PlayerColor.values;

  test('quem tirar mais começa', () {
    final roll = StartRoll.roll(all, random: _Fixed([3, 6, 2, 5]));
    expect(roll.rounds, hasLength(1));
    expect(roll.winner, PlayerColor.green);
    expect(roll.tiedIn(0), isEmpty);
  });

  test('empate no maior valor: só os empatados rolam de novo', () {
    final roll = StartRoll.roll(all, random: _Fixed([6, 2, 6, 1, 4, 5]));
    expect(roll.rounds, hasLength(2));
    expect(roll.tiedIn(0), [PlayerColor.red, PlayerColor.yellow]);
    expect(roll.rounds[1].keys, [PlayerColor.red, PlayerColor.yellow]);
    expect(roll.winner, PlayerColor.yellow);
  });

  test('empate abaixo do maior valor não importa', () {
    final roll = StartRoll.roll(all, random: _Fixed([2, 2, 5, 1]));
    expect(roll.rounds, hasLength(1));
    expect(roll.winner, PlayerColor.yellow);
  });

  group('partida solo', () {
    test('1 máquina fica na cor oposta', () {
      final setup = LocalGameSetup.solo(PlayerColor.blue, opponents: 1);
      expect(setup.activeColors, [PlayerColor.green, PlayerColor.blue]);
      expect(setup.you, PlayerColor.blue);
      expect(setup.botCount, 1);
    });

    test('2 máquinas: a oposta e a seguinte', () {
      final setup = LocalGameSetup.solo(PlayerColor.red, opponents: 2);
      expect(setup.activeColors, [
        PlayerColor.red,
        PlayerColor.green,
        PlayerColor.yellow,
      ]);
    });

    test('3 máquinas: todas as cores', () {
      final setup = LocalGameSetup.solo(PlayerColor.yellow);
      expect(setup.playerCount, 4);
      expect(setup.nameOf(PlayerColor.yellow), 'Você');
    });
  });
}
