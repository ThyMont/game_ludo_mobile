import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/players.dart';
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
}
