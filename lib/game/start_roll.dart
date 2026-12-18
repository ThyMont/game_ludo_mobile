import 'dart:math' as math;

import '../engine.dart';

/// Uma rodada da disputa de quem começa: o valor que cada um tirou.
typedef StartRound = Map<PlayerColor, int>;

/// Regra clássica para decidir quem começa: todos rolam o dado e quem
/// tirar mais começa. Se houver empate no maior valor, só os empatados
/// rolam de novo, até sobrar um.
class StartRoll {
  StartRoll(this.rounds);

  /// Rola até haver um vencedor.
  factory StartRoll.roll(List<PlayerColor> players, {math.Random? random}) {
    final rng = random ?? math.Random();
    final rounds = <StartRound>[];
    var contenders = players;
    while (true) {
      final round = {for (final c in contenders) c: rng.nextInt(6) + 1};
      rounds.add(round);
      final best = round.values.reduce(math.max);
      final top = [
        for (final e in round.entries)
          if (e.value == best) e.key,
      ];
      if (top.length == 1) return StartRoll(rounds);
      contenders = top;
    }
  }

  final List<StartRound> rounds;

  /// Quem começa: o único com o maior valor na última rodada.
  PlayerColor get winner {
    final last = rounds.last;
    final best = last.values.reduce(math.max);
    return last.entries.firstWhere((e) => e.value == best).key;
  }

  /// Quem empatou com o maior valor na rodada [i] (vazio se não houve
  /// empate).
  List<PlayerColor> tiedIn(int i) {
    final round = rounds[i];
    final best = round.values.reduce(math.max);
    final top = [
      for (final e in round.entries)
        if (e.value == best) e.key,
    ];
    return top.length > 1 ? top : const [];
  }
}
