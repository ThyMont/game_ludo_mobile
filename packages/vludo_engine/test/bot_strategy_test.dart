import 'package:vludo_engine/bot.dart';
import 'package:vludo_engine/vludo_engine.dart';
import 'package:test/test.dart';

const engine = GameEngine();
const bot = BotStrategy();
const red = PlayerColor.red;
const yellow = PlayerColor.yellow;

GameState rolledState(Map<PlayerColor, List<int>> pieces, int roll) {
  final state = GameState(
    players: const [yellow, red],
    pieces: {
      for (final color in [yellow, red])
        color: [
          ...?pieces[color],
          ...List.filled(
            piecesPerPlayer - (pieces[color]?.length ?? 0),
            inBase,
          ),
        ],
    },
    currentPlayerIndex: 0,
    phase: TurnPhase.awaitingRoll,
  );
  return engine.roll(state, roll).state;
}

Move botChoice(GameState state) => bot.choose(state, engine.legalMoves(state));

void main() {
  // O bot joga de amarelo (sai na casa 26). Progresso p do amarelo fica na
  // casa (26 + p) % 52; progresso q do vermelho, na casa q.

  test('prefere capturar', () {
    // Amarelo no progresso 10 (casa 36) + 3 = casa 39? Não: 39 é saída do
    // azul (segura). Usa 11 + 3 = 14 → casa 40, vermelho no progresso 40.
    final state = rolledState({
      yellow: [11, 30],
      red: [40],
    }, 3);
    final move = botChoice(state);
    expect(move.isCapture, isTrue);
    expect(move.pieceIndex, 0);
  });

  test('prefere chegar ao centro a só avançar', () {
    final state = rolledState({
      yellow: [53, 20],
    }, 3);
    expect(botChoice(state).finishes, isTrue);
  });

  test('com 6, prefere tirar peça da base a avançar uma peça segura', () {
    final state = rolledState({
      yellow: [20],
    }, 6);
    expect(botChoice(state).leavesBase, isTrue);
  });

  test('evita parar logo à frente de uma peça adversária', () {
    // Peça 0: 2 + 2 = 4 → casa 30; vermelho no progresso 27 (casa 27)
    // ficaria 3 casas atrás. Peça 1: 40 + 2 = 42 → casa 16, sem ameaça.
    final state = rolledState({
      yellow: [2, 40],
      red: [27],
    }, 2);
    expect(botChoice(state).pieceIndex, 1);
  });

  test('foge de uma casa ameaçada', () {
    // Peça 0 no progresso 5 (casa 31) com vermelho na casa 29 (2 atrás).
    // Peça 1 no progresso 30 (casa 4), tranquila. Dado 5 leva a peça 0 para
    // casa 36, 7 casas à frente do vermelho.
    final state = rolledState({
      yellow: [5, 30],
      red: [29],
    }, 5);
    expect(botChoice(state).pieceIndex, 0);
  });

  test('sem nada especial, avança a peça mais adiantada', () {
    final state = rolledState({
      yellow: [10, 20],
    }, 2);
    expect(botChoice(state).pieceIndex, 1);
  });

  test('o bot vence um jogador aleatório na maioria das partidas', () {
    var botWins = 0;
    for (var seed = 0; seed < 100; seed++) {
      final dice = Dice(seed: seed);
      final random = Dice(seed: seed + 1000);
      var state = engine.newGame(const [yellow, red]);
      while (!state.isFinished) {
        state = engine.roll(state, dice.roll()).state;
        if (state.phase != TurnPhase.awaitingMove) continue;
        final moves = engine.legalMoves(state);
        final move = state.currentPlayer == yellow
            ? bot.choose(state, moves)
            : moves[(random.roll() - 1) % moves.length];
        state = engine.applyMove(state, move).state;
      }
      if (state.winner == yellow) botWins++;
    }
    expect(botWins, greaterThan(60));
  });
}
