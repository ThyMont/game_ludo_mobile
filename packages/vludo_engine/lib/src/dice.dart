import 'dart:math';

/// Dado de seis faces. Com [seed], a sequência é sempre a mesma, o que
/// facilita testes e, no futuro, reproduzir partidas.
class Dice {
  Dice({int? seed}) : _random = Random(seed);

  final Random _random;

  int roll() => _random.nextInt(6) + 1;
}
