import 'board.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'move.dart';

/// Heurística do bot, em Dart puro para poder ser testada sem a tela.
///
/// Cada movimento ganha pontos e o maior vence. Em ordem de peso:
/// capturar > chegar ao centro > sair da base > entrar na reta final >
/// sair de uma casa ameaçada; perde pontos se terminar numa casa ameaçada.
/// No empate, avança a peça mais adiantada.
class BotStrategy {
  const BotStrategy([this.engine = const GameEngine()]);

  final GameEngine engine;

  Move choose(GameState state, List<Move> moves) {
    assert(moves.isNotEmpty);
    var best = moves.first;
    var bestScore = double.negativeInfinity;
    for (final move in moves) {
      final value = score(state, move);
      if (value > bestScore) {
        best = move;
        bestScore = value;
      }
    }
    return best;
  }

  double score(GameState state, Move move) {
    var value = 0.0;
    if (move.isCapture) value += 100;
    if (move.finishes) value += 80;
    if (move.leavesBase) value += 60;
    if (move.from <= lastTrackProgress && move.to > lastTrackProgress) {
      value += 50;
    }
    if (move.from >= 0 && _isThreatened(state, move.color, move.from)) {
      value += 30;
    }
    if (_isThreatened(state, move.color, move.to)) value -= 40;
    value += move.to / 10; // desempate: a peça mais adiantada
    return value;
  }

  /// Uma peça de [color] com esse progresso pode ser capturada na próxima
  /// rolagem de algum adversário (está de 1 a 6 casas à frente dele, fora
  /// de casa segura)?
  bool _isThreatened(GameState state, PlayerColor color, int progress) {
    final square = absoluteSquare(color, progress);
    if (square == null || engine.isSafeSquare(square)) return false;
    for (final other in state.players) {
      if (other == color) continue;
      for (final p in state.pieces[other]!) {
        if (p == inBase) {
          // Uma peça na base ameaça a própria casa de saída, mas ela é segura.
          continue;
        }
        if (p > lastTrackProgress) continue;
        for (var steps = 1; steps <= 6; steps++) {
          final target = p + steps;
          if (target > lastTrackProgress) break;
          if (absoluteSquare(other, target) == square) return true;
        }
      }
    }
    return false;
  }
}
