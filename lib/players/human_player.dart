import 'dart:async';

import '../engine.dart';
import 'player.dart';

/// Jogador local: as esperas são resolvidas pela tela, via [roll] e [pick].
class HumanPlayer extends Player {
  HumanPlayer({required super.name, required super.color});

  Completer<void>? _rollRequest;
  Completer<Move>? _moveRequest;

  @override
  bool get isLocalHuman => true;

  bool get isWaitingForRoll => _rollRequest != null;
  bool get isWaitingForMove => _moveRequest != null;

  @override
  Future<void> waitForRoll(GameState state) {
    _rollRequest = Completer<void>();
    return _rollRequest!.future;
  }

  @override
  Future<Move> chooseMove(GameState state, List<Move> moves) {
    _moveRequest = Completer<Move>();
    return _moveRequest!.future;
  }

  /// Chamado pelo botão "Rolar dado".
  void roll() {
    final request = _rollRequest;
    _rollRequest = null;
    request?.complete();
  }

  /// Chamado ao tocar em uma peça que pode andar.
  void pick(Move move) {
    final request = _moveRequest;
    _moveRequest = null;
    request?.complete(move);
  }

  /// Esquece os pedidos pendentes sem completá-los (a jogada veio por
  /// outro caminho, como o servidor no modo online).
  void abandon() {
    _rollRequest = null;
    _moveRequest = null;
  }

  @override
  void cancel() {
    final roll = _rollRequest;
    final move = _moveRequest;
    _rollRequest = null;
    _moveRequest = null;
    roll?.completeError(const PlayerCancelled());
    move?.completeError(const PlayerCancelled());
  }
}
