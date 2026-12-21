import '../engine.dart';

/// Quem decide as jogadas de uma cor.
///
/// O controlador da partida só conversa com esta interface, então tanto faz
/// se do outro lado está alguém tocando na tela ([HumanPlayer]), o bot
/// ([BotPlayer]) ou, no futuro, um jogador remoto que responde pela rede.
abstract class Player {
  Player({required this.name, required this.color});

  final String name;
  final PlayerColor color;

  /// `true` quando as ações vêm da tela deste aparelho (o controlador
  /// libera o botão do dado e o toque nas peças).
  bool get isLocalHuman => false;

  /// Apelido de quem joga pela rede (null: a tela usa "Você" ou a cor).
  String? get nickname => null;

  /// Cor do mascote do perfil, nas partidas online.
  PlayerColor? get avatar => null;

  /// Completa quando o jogador quer rolar o dado.
  Future<void> waitForRoll(GameState state);

  /// Escolhe um dos [moves] (nunca vazio).
  Future<Move> chooseMove(GameState state, List<Move> moves);

  /// Cancela qualquer espera pendente (fim da tela, partida reiniciada).
  void cancel() {}
}

/// Lançado em esperas canceladas por [Player.cancel].
class PlayerCancelled implements Exception {
  const PlayerCancelled();
}
