import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/players.dart';
import 'package:ludo/storage/key_value_store.dart';

const vsOneBot = LocalGameSetup({
  PlayerColor.red: SeatType.human,
  PlayerColor.green: SeatType.empty,
  PlayerColor.yellow: SeatType.bot,
  PlayerColor.blue: SeatType.empty,
});

/// Vermelho tirou 3 e ainda vai escolher entre duas peças.
SavedGame midMove() => SavedGame(
  setup: vsOneBot,
  state: GameState(
    players: const [PlayerColor.red, PlayerColor.yellow],
    pieces: const {
      PlayerColor.red: [0, 10, -1, -1],
      PlayerColor.yellow: [5, -1, -1, -1],
    },
    currentPlayerIndex: 0,
    phase: TurnPhase.awaitingMove,
    lastRoll: 3,
  ),
  history: const [
    HistoryEntry(PlayerColor.yellow, 'Amarelo tirou 5 e andou 5 casas.'),
  ],
  lastRoll: 3,
  lastRollBy: PlayerColor.red,
);

void main() {
  test('a partida salva volta igual depois de virar JSON', () {
    final saved = midMove();
    final back = SavedGame.fromJson(
      jsonDecode(jsonEncode(saved.toJson())) as Map<String, Object?>,
    );
    expect(back.setup.seats, saved.setup.seats);
    expect(back.state.toJson(), saved.state.toJson());
    expect(back.history.single.text, 'Amarelo tirou 5 e andou 5 casas.');
    expect(back.lastRoll, 3);
    expect(back.lastRollBy, PlayerColor.red);
  });

  test('partida salva por um app antigo mantém as capturas', () {
    final json = midMove().toJson();
    (json['state']! as Map)
      ..remove('captures')
      ..remove('losses');
    json['captures'] = {'red': 2};
    final back = SavedGame.fromJson(json);
    expect(back.state.captures[PlayerColor.red], 2);
    expect(back.state.losses[PlayerColor.red], 0);
  });

  test('salvar, carregar e apagar', () async {
    final saves = GameSaves(MemoryStore());
    expect(saves.load(), isNull);
    await saves.save(midMove());
    expect(saves.load()!.state.lastRoll, 3);
    await saves.clear();
    expect(saves.hasSave, isFalse);
  });

  test('partida terminada ou dado estragado não viram "continuar"', () async {
    final store = MemoryStore({'ludo.savedGame': '{quebrado'});
    final saves = GameSaves(store);
    expect(saves.load(), isNull);

    final saved = midMove();
    await saves.save(
      SavedGame(
        setup: saved.setup,
        state: saved.state.copyWith(
          phase: TurnPhase.finished,
          winner: () => PlayerColor.red,
        ),
      ),
    );
    expect(store.read('ludo.savedGame'), isNull);
  });

  test('retomada no meio do turno espera a escolha da peça', () async {
    final saved = midMove();
    final controller = GameController(
      players: saved.setup.buildPlayers(botThinkTime: Duration.zero),
      initialState: saved.state,
      history: saved.history,
      lastRoll: saved.lastRoll,
      lastRollBy: saved.lastRollBy,
    )..start();
    await Future<void>.delayed(Duration.zero);

    expect(controller.canRoll, isFalse);
    expect(controller.selectableMoves, hasLength(2));
    expect(controller.history.single.color, PlayerColor.yellow);

    controller.pick(controller.selectableMoves.firstWhere((m) => m.from == 10));
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.pieces[PlayerColor.red], [0, 13, -1, -1]);
    expect(controller.history.first.text, 'Você tirou 3 e andou 3 casas.');
    controller.dispose();
  });

  test('o jogador volta a ser humano ou máquina conforme o setup', () {
    final players = midMove().setup.buildPlayers();
    expect(players.first, isA<HumanPlayer>());
    expect(players.last, isA<BotPlayer>());
  });
}
