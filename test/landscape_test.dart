import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/dice_view.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show calmAnimations;

/// Celular deitado (915×412).
void useLandscape(WidgetTester tester) {
  tester.view.devicePixelRatio = 2.625;
  tester.view.physicalSize = const Size(915, 412) * 2.625;
  addTearDown(tester.view.reset);
  calmAnimations(tester);
}

Future<void> startGame(WidgetTester tester) async {
  await tester.pumpWidget(LudoApp(store: MemoryStore()));
  await tester.tap(find.text('Jogo local'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Iniciar partida'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Iniciar partida'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('deitado: tabuleiro inclinado, jogadores nos cantos e dado', (
    tester,
  ) async {
    useLandscape(tester);
    await startGame(tester);

    final board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.tilt, greaterThan(0));
    expect(find.text('Você'), findsOneWidget);
    expect(find.text('Verde'), findsOneWidget);
    expect(find.text('Amarelo'), findsOneWidget);
    expect(find.text('Azul'), findsOneWidget);
    expect(find.text('ÚLTIMAS JOGADAS'), findsNothing);
    expect(find.text('Rolar dado'), findsOneWidget);
    expect(find.byTooltip('Configurações'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Você (vermelho) fica no canto de cima à esquerda, o dado à direita.
    final you = tester.getCenter(find.text('Você'));
    final dice = tester.getCenter(find.byType(DiceView));
    expect(you.dx, lessThan(200));
    expect(you.dy, lessThan(100));
    expect(dice.dx, greaterThan(700));
  });

  testWidgets('tocar no dado rola, como o botão', (tester) async {
    useLandscape(tester);
    await startGame(tester);
    expect(find.text('Rolar dado'), findsOneWidget);

    await tester.tap(find.byType(DiceView));
    await tester.pump();
    expect(find.text('Rolar dado'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('em pé, o tabuleiro continua reto', (tester) async {
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(412, 900) * 2.625;
    addTearDown(tester.view.reset);
    calmAnimations(tester);
    await startGame(tester);
    expect(tester.widget<BoardView>(find.byType(BoardView)).tilt, 0);
    expect(find.text('ÚLTIMAS JOGADAS'), findsOneWidget);
  });
}
