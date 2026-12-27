import 'board.dart';
import 'game_state.dart';

/// Compara [a] e [b] na classificação: negativo se [a] está na frente, zero
/// se estão empatados. Vale, nesta ordem: quem levou todas as peças ao
/// centro primeiro, mais peças no centro, mais capturas e menos peças
/// perdidas.
int compareStanding(GameState state, PlayerColor a, PlayerColor b) {
  int arrival(PlayerColor c) => c == state.winner
      ? 0
      : c == state.runnerUp
      ? 1
      : 2;
  int home(PlayerColor c) =>
      state.pieces[c]!.where((p) => p == finishedProgress).length;
  final order = [
    arrival(a).compareTo(arrival(b)),
    home(b).compareTo(home(a)),
    state.captures[b]!.compareTo(state.captures[a]!),
    state.losses[a]!.compareTo(state.losses[b]!),
  ];
  return order.firstWhere((c) => c != 0, orElse: () => 0);
}

/// Jogadores do primeiro ao último. Empatados ficam na ordem dos turnos.
List<PlayerColor> standingsOf(GameState state) {
  final turn = {for (final (i, c) in state.players.indexed) c: i};
  return [...state.players]..sort((a, b) {
    final order = compareStanding(state, a, b);
    return order != 0 ? order : turn[a]!.compareTo(turn[b]!);
  });
}

/// Colocação de [color], a partir de 1. Empatados dividem a mesma.
int placementOf(GameState state, PlayerColor color) =>
    1 + state.players.where((c) => compareStanding(state, c, color) < 0).length;

/// Quem está na frente sozinho agora (null com empate na liderança).
PlayerColor? leaderOf(GameState state) {
  final [first, second, ...] = standingsOf(state);
  return compareStanding(state, first, second) < 0 ? first : null;
}
