import '../engine.dart';

/// Uma lição do tutorial: uma regra, um tabuleiro montado para ela e os
/// passos que a pessoa joga.
///
/// Os valores do dado são combinados, mas quem decide o que acontece com
/// eles é o motor de regras da partida de verdade. Se uma regra mudar no
/// motor, os testes do tutorial acusam a lição que ficou errada.
class TutorialLesson {
  const TutorialLesson({
    required this.title,
    required this.start,
    required this.steps,
    this.showRoute = false,
    this.showSafeSquares = false,
  });

  /// A regra em poucas palavras (também é a linha dela na lista).
  final String title;
  final GameState Function(TutorialSeats seats) start;
  final List<TutorialStep> steps;

  /// Desenha o caminho de quem joga, da saída ao centro.
  final bool showRoute;

  /// Marca as casas seguras.
  final bool showSafeSquares;
}

/// Quem está no tabuleiro do tutorial: a cor da pessoa e a rival, em frente.
class TutorialSeats {
  TutorialSeats(this.you)
    : rival = PlayerColor.values[(you.index + 2) % PlayerColor.values.length];

  final PlayerColor you;
  final PlayerColor rival;

  /// Monta um tabuleiro. As casas são contadas a partir da saída da pessoa,
  /// inclusive as das peças rivais ([rivalAt]).
  GameState board({List<int> yours = const [], List<int> rivalAt = const []}) {
    List<int> fill(Iterable<int> on) => [
      ...on,
      for (var i = on.length; i < piecesPerPlayer; i++) inBase,
    ];
    return GameState(
      players: [you, rival],
      pieces: {
        you: fill(yours),
        rival: fill([for (final square in rivalAt) _rivalProgress(square)]),
      },
      currentPlayerIndex: 0,
      phase: TurnPhase.awaitingRoll,
    );
  }

  int _rivalProgress(int square) =>
      (you.startSquare + square - rival.startSquare) % trackLength;
}

sealed class TutorialStep {
  const TutorialStep(this.text);

  /// O que o tutorial diz enquanto o passo acontece.
  final String text;
}

/// A pessoa rola o dado (sai [value]) e, se houver escolha, toca num peão.
class YourRoll extends TutorialStep {
  const YourRoll(
    super.text,
    this.value, {
    this.choose = '',
    this.want,
    this.retry = '',
  });

  final int value;

  /// O que dizer quando houver mais de um peão para mover.
  final String choose;

  /// A jogada que a lição quer mostrar. Sem ela, qualquer uma serve.
  final bool Function(Move move)? want;

  /// O que dizer se a pessoa fizer outra jogada válida; o passo volta.
  final String retry;
}

/// A rival rola e anda sozinha.
class RivalRoll extends TutorialStep {
  const RivalRoll(super.text, this.value);
  final int value;
}

/// Um peão da pessoa percorre o caminho inteiro, só para mostrar.
class WalkRoute extends TutorialStep {
  const WalkRoute(super.text);
}

/// Fim da lição.
class LessonDone extends TutorialStep {
  const LessonDone(super.text);
}
