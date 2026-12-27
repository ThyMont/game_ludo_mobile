import 'board.dart';
import 'game_state.dart';
import 'move.dart';
import 'rules.dart';

/// O que aconteceu em um passo da partida, para a interface poder mostrar
/// (e, no futuro, animar ou enviar pela rede).
sealed class GameEvent {
  const GameEvent();
}

class DiceRolled extends GameEvent {
  const DiceRolled(this.color, this.value);
  final PlayerColor color;
  final int value;
}

class PieceMoved extends GameEvent {
  const PieceMoved(this.move);
  final Move move;
}

class PieceCaptured extends GameEvent {
  const PieceCaptured(this.capture, {required this.by});
  final Capture capture;
  final PlayerColor by;
}

/// O jogador não tinha movimento válido com esse dado.
class NoLegalMoves extends GameEvent {
  const NoLegalMoves(this.color, this.value);
  final PlayerColor color;
  final int value;
}

/// O jogador tirou o limite de 6 seguidos e perdeu a vez.
class TooManySixes extends GameEvent {
  const TooManySixes(this.color);
  final PlayerColor color;
}

class ExtraTurn extends GameEvent {
  const ExtraTurn(this.color);
  final PlayerColor color;
}

class TurnPassed extends GameEvent {
  const TurnPassed({required this.from, required this.to});
  final PlayerColor from;
  final PlayerColor to;
}

class GameWon extends GameEvent {
  const GameWon(this.color);
  final PlayerColor color;
}

/// Definiu o 2º lugar, e com ele o fim da partida.
class SecondPlace extends GameEvent {
  const SecondPlace(this.color);
  final PlayerColor color;
}

/// Resultado de um passo: o novo estado e os eventos, em ordem.
class StepResult {
  const StepResult(this.state, this.events);
  final GameState state;
  final List<GameEvent> events;
}

/// Motor de regras puro: não guarda estado, não sabe quem joga (humano,
/// bot ou alguém pela rede) e não usa nada de Flutter.
///
/// O turno tem dois passos: [roll] com o valor do dado e, se houver
/// movimentos, [applyMove] com um dos [legalMoves].
class GameEngine {
  const GameEngine([this.rules = RuleSet.classic]);

  final RuleSet rules;

  GameState newGame(List<PlayerColor> players) => GameState.initial(players);

  /// Registra o valor do dado para o jogador da vez.
  ///
  /// Se não houver movimento válido, ou se ele estourar o limite de 6
  /// seguidos, o turno se resolve aqui mesmo.
  StepResult roll(GameState state, int value) {
    if (state.phase != TurnPhase.awaitingRoll) {
      throw StateError('Não é hora de rolar o dado (${state.phase.name}).');
    }
    if (value < 1 || value > 6) {
      throw ArgumentError.value(value, 'value', 'O dado vai de 1 a 6.');
    }

    final color = state.currentPlayer;
    final events = <GameEvent>[DiceRolled(color, value)];
    final sixes = value == 6 ? state.consecutiveSixes + 1 : 0;

    if (value == 6 &&
        rules.maxConsecutiveSixes > 0 &&
        sixes >= rules.maxConsecutiveSixes) {
      events.add(TooManySixes(color));
      return _passTurn(state, events);
    }

    final rolled = state.copyWith(
      phase: TurnPhase.awaitingMove,
      lastRoll: () => value,
      consecutiveSixes: sixes,
    );

    if (legalMoves(rolled).isEmpty) {
      events.add(NoLegalMoves(color, value));
      if (value == 6 && rules.extraTurnOnSix) {
        events.add(ExtraTurn(color));
        return StepResult(
          rolled.copyWith(phase: TurnPhase.awaitingRoll, lastRoll: () => null),
          events,
        );
      }
      return _passTurn(state, events);
    }

    return StepResult(rolled, events);
  }

  /// Movimentos válidos para o jogador da vez com o dado já rolado.
  List<Move> legalMoves(GameState state) {
    if (state.phase != TurnPhase.awaitingMove) return const [];
    final color = state.currentPlayer;
    final value = state.lastRoll!;
    final moves = <Move>[];
    final pieces = state.pieces[color]!;

    for (var i = 0; i < pieces.length; i++) {
      final from = pieces[i];
      final int to;
      if (from == inBase) {
        if (!rules.exitRolls.contains(value)) continue;
        to = 0;
      } else if (from == finishedProgress) {
        continue;
      } else {
        to = from + value;
        if (to > finishedProgress) continue; // precisa do valor exato
      }
      moves.add(
        Move(
          color: color,
          pieceIndex: i,
          from: from,
          to: to,
          captures: _capturesAt(state, color, to),
        ),
      );
    }
    return moves;
  }

  /// Aplica um movimento que precisa estar em [legalMoves].
  StepResult applyMove(GameState state, Move move) {
    final legal = legalMoves(state);
    final chosen = legal.where((m) => m == move).firstOrNull;
    if (chosen == null) {
      throw ArgumentError.value(move, 'move', 'Movimento inválido agora.');
    }

    final color = chosen.color;
    final pieces = {
      for (final entry in state.pieces.entries)
        entry.key: List<int>.of(entry.value),
    };
    pieces[color]![chosen.pieceIndex] = chosen.to;
    final events = <GameEvent>[PieceMoved(chosen)];
    final losses = {...state.losses};
    for (final capture in chosen.captures) {
      losses[capture.color] = losses[capture.color]! + 1;
      pieces[capture.color]![capture.pieceIndex] = inBase;
      events.add(PieceCaptured(capture, by: color));
    }

    final moved = state.copyWith(
      pieces: pieces,
      lastRoll: () => null,
      captures: {
        ...state.captures,
        color: state.captures[color]! + chosen.captures.length,
      },
      losses: losses,
    );

    if (moved.hasWon(color)) {
      if (state.winner != null) {
        events.add(SecondPlace(color));
        return StepResult(
          moved.copyWith(phase: TurnPhase.finished, runnerUp: () => color),
          events,
        );
      }
      events.add(GameWon(color));
      final won = moved.copyWith(winner: () => color);
      final rest = [
        for (final c in state.players)
          if (c != color) c,
      ];
      if (rest.length > 1 && rules.playForSecond) return _passTurn(won, events);
      return StepResult(
        won.copyWith(
          phase: TurnPhase.finished,
          runnerUp: () => rest.length == 1 ? rest.single : null,
        ),
        events,
      );
    }

    final extraTurn =
        (state.lastRoll == 6 && rules.extraTurnOnSix) ||
        (chosen.isCapture && rules.extraTurnOnCapture) ||
        (chosen.finishes && rules.extraTurnOnFinish);

    if (extraTurn) {
      events.add(ExtraTurn(color));
      return StepResult(moved.copyWith(phase: TurnPhase.awaitingRoll), events);
    }
    return _passTurn(moved, events);
  }

  /// Peças adversárias capturadas por uma peça de [color] que chega a
  /// [progress]. Casas seguras, a reta final e o centro não têm captura, e
  /// duas ou mais peças da mesma cor juntas também não são capturadas.
  List<Capture> _capturesAt(GameState state, PlayerColor color, int progress) {
    final square = absoluteSquare(color, progress);
    if (square == null || isSafeSquare(square)) return const [];
    final captures = <Capture>[];
    for (final other in state.players) {
      if (other == color) continue;
      final here = [
        for (var i = 0; i < piecesPerPlayer; i++)
          if (absoluteSquare(other, state.pieces[other]![i]) == square)
            Capture(other, i),
      ];
      // Dupla (ou mais) da mesma cor fica protegida.
      if (rules.pairsAreSafe && here.length >= 2) continue;
      captures.addAll(here);
    }
    return captures;
  }

  bool isSafeSquare(int square) =>
      (rules.startSquaresAreSafe &&
          PlayerColor.values.any((c) => c.startSquare == square)) ||
      (rules.starSquaresAreSafe && starSquares.contains(square));

  StepResult _passTurn(GameState state, List<GameEvent> events) {
    // Quem já terminou não joga mais.
    var next = state.currentPlayerIndex;
    do {
      next = (next + 1) % state.players.length;
    } while (state.hasWon(state.players[next]));
    events.add(TurnPassed(from: state.currentPlayer, to: state.players[next]));
    return StepResult(
      state.copyWith(
        currentPlayerIndex: next,
        phase: TurnPhase.awaitingRoll,
        lastRoll: () => null,
        consecutiveSixes: 0,
      ),
      events,
    );
  }
}
