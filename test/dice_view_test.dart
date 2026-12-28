import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/players.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/dice_view.dart';
import 'package:material_ui/material_ui.dart';

import 'game/game_controller_test.dart' show ScriptedDice;

/// Pontos visíveis na face do dado.
int visiblePips(WidgetTester tester) => tester
    .widgetList<Container>(
      find.descendant(
        of: find.byType(GridView),
        matching: find.byType(Container),
      ),
    )
    .where((c) {
      final d = c.decoration;
      return d is BoxDecoration && d.color != Colors.transparent;
    })
    .length;

Widget dice(int? value, int rollId) => MaterialApp(
  home: Center(
    child: DiceView(value: value, color: PlayerColor.red, rollId: rollId),
  ),
);

void main() {
  testWidgets('antes de rolar já parece um dado', (tester) async {
    await tester.pumpWidget(dice(null, 0));
    expect(visiblePips(tester), greaterThan(0));
  });

  testWidgets('o dado gira, troca de face e para no valor', (tester) async {
    await tester.pumpWidget(dice(null, 0));
    await tester.pumpWidget(dice(4, 1));

    final faces = <int>{};
    final angles = <double>[];
    for (var i = 0; i < 8; i++) {
      await tester.pump(DiceView.rollDuration ~/ 10);
      faces.add(visiblePips(tester));
      // Seno do ângulo de rotação (só o Transform.rotate tem valor aqui).
      final sines = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(DiceView),
              matching: find.byType(Transform),
            ),
          )
          .map((t) => t.transform.storage[1]);
      angles.add(sines.fold(0.0, (a, b) => a + b));
    }
    expect(faces.length, greaterThan(1), reason: 'passa por outras faces');
    expect(angles.toSet().length, greaterThan(1), reason: 'gira');

    await tester.pumpAndSettle();
    expect(visiblePips(tester), 4);
  });

  testWidgets('mesmo valor de novo também gira', (tester) async {
    await tester.pumpWidget(dice(4, 1));
    await tester.pumpWidget(dice(4, 2));
    await tester.pump(DiceView.rollDuration ~/ 4);
    expect(visiblePips(tester), isNot(4));
    await tester.pumpAndSettle();
    expect(visiblePips(tester), 4);
  });

  test('a partida espera o dado parar antes de aplicar a jogada', () async {
    final human = HumanPlayer(name: 'Você', color: PlayerColor.red);
    final controller = GameController(
      dice: ScriptedDice([3]),
      rollAnimation: const Duration(milliseconds: 100),
      players: [
        human,
        BotPlayer(
          name: 'B',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();
    await Future<void>.delayed(Duration.zero);

    controller.roll();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.lastRoll, 3);
    expect(controller.rollCount, 1);
    expect(controller.history, isEmpty, reason: 'dado ainda girando');

    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(controller.history.last.text, 'Você tirou 3 e não pôde mover.');
    controller.dispose();
  });

  test('na vez da pessoa o dado já é da cor dela, até o servidor sortear '
      'e depois', () async {
    final server = Completer<int>();
    final controller = GameController(
      lastRoll: 4,
      lastRollBy: PlayerColor.yellow,
      rollSource: (_) => server.future,
      rollAnimation: const Duration(milliseconds: 20),
      players: [
        HumanPlayer(name: 'Você', color: PlayerColor.red),
        BotPlayer(name: 'B', color: PlayerColor.yellow),
      ],
    )..start();
    await Future<void>.delayed(Duration.zero);
    expect(controller.canRoll, isTrue);
    expect(controller.diceColor, PlayerColor.red);
    expect(controller.awaitingYourRoll, isTrue);

    controller.roll();
    await Future<void>.delayed(Duration.zero);
    expect(controller.canRoll, isFalse);
    expect(controller.diceColor, PlayerColor.red, reason: 'servidor sorteando');

    server.complete(3);
    await Future<void>.delayed(Duration.zero);
    expect(controller.lastRoll, 3);
    expect(controller.awaitingYourRoll, isFalse, reason: 'pontos acesos');
    expect(controller.diceColor, PlayerColor.red);

    // Sem jogada, a vez passa: o 3 continua com a cor de quem o tirou.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.state.currentPlayer, PlayerColor.yellow);
    expect(controller.diceColor, PlayerColor.red);
    controller.dispose();
  });

  testWidgets('na tela, o dado muda de cor quando chega a vez da pessoa', (
    tester,
  ) async {
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
    const setup = LocalGameSetup.standard;
    final you = setup.buildPlayers().firstWhere((p) => p.isLocalHuman).color;
    final before = PlayerColor.values.firstWhere((c) => c != you);
    await GameSaves(store).save(
      SavedGame(
        setup: setup,
        state: GameState(
          players: PlayerColor.values,
          pieces: {
            for (final c in PlayerColor.values)
              c: const [10, inBase, inBase, inBase],
          },
          currentPlayerIndex: PlayerColor.values.indexOf(you),
          phase: TurnPhase.awaitingRoll,
        ),
        lastRoll: 4,
        lastRollBy: before,
      ),
    );
    await tester.pumpWidget(LudoApp(store: store));
    await tester.pump(const Duration(seconds: 1));
    final resume = find.text('Continuar partida');
    await tester.ensureVisible(resume);
    await tester.tap(resume);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final die = tester.widget<DiceView>(find.byType(DiceView));
    expect(die.value, 4);
    expect(die.color, you);
    expect(die.waiting, isTrue);
    expect(die.onTap, isNotNull);
  });
}
