import '../engine.dart';
import 'bot_strategy.dart';
import 'player.dart';

/// Jogador controlado pela máquina. As pausas existem só para dar tempo de
/// acompanhar a jogada na tela; nos testes elas são zero.
class BotPlayer extends Player {
  BotPlayer({
    required super.name,
    required super.color,
    this.strategy = const BotStrategy(),
    this.thinkTime = const Duration(milliseconds: 700),
  });

  final BotStrategy strategy;
  final Duration thinkTime;

  @override
  Future<void> waitForRoll(GameState state) => Future.delayed(thinkTime);

  @override
  Future<Move> chooseMove(GameState state, List<Move> moves) async {
    await Future<void>.delayed(thinkTime);
    return strategy.choose(state, moves);
  }
}
