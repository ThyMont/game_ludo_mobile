import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/crown.dart';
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
  await tester.pumpWidget(
    LudoApp(store: MemoryStore({'ludo.tutorialSeen': 'true'})),
  );
  await tester.tap(find.text('Jogo local'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Iniciar partida'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Iniciar partida'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('deitado: tabuleiro isométrico, jogadores nos cantos e dado', (
    tester,
  ) async {
    useLandscape(tester);
    await startGame(tester);

    final board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.isometric, isTrue);
    expect(find.textContaining(RegExp(r'^\S+ \S+ \d\d$')), findsOneWidget);
    expect(find.text('Verde'), findsOneWidget);
    expect(find.text('Amarelo'), findsOneWidget);
    expect(find.text('Azul'), findsOneWidget);
    expect(find.text('ÚLTIMAS JOGADAS'), findsNothing);
    expect(find.text('Rolar dado'), findsOneWidget);
    expect(find.byTooltip('Configurações'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Você fica no canto de baixo à direita, perto do dado.
    final you = tester.getCenter(
      find.textContaining(RegExp(r'^\S+ \S+ \d\d$')),
    );
    final dice = tester.getCenter(find.byType(DiceView));
    expect(you.dx, greaterThan(700));
    expect(you.dy, greaterThan(300));
    expect(dice.dx, greaterThan(700));
  });

  testWidgets('em pé, os cartões têm o mesmo desenho do modo deitado', (
    tester,
  ) async {
    useLandscape(tester);
    await startGame(tester);
    // Tamanho do círculo e posição dele em relação ao nome, por jogador.
    Future<List<(Size, Offset)>> look() async {
      await tester.pumpAndSettle();
      expect(find.byType(Crowned), findsNWidgets(4));
      return [
        for (final name in ['Verde', 'Amarelo', 'Azul'])
          () {
            final circle = find.descendant(
              of: find
                  .ancestor(of: find.text(name), matching: find.byType(Row))
                  .first,
              matching: find.byType(Crowned),
            );
            return (
              tester.getSize(circle),
              // Em pé, o nome aparece de novo na base do tabuleiro.
              tester.getCenter(circle) -
                  tester.getCenter(find.text(name).first),
            );
          }(),
      ];
    }

    final landscape = await look();
    tester.view.physicalSize = const Size(412, 900) * 2.625;
    final portrait = await look();
    for (final (i, (size, offset)) in portrait.indexed) {
      expect(size, landscape[i].$1);
      expect(offset.dx, moreOrLessEquals(landscape[i].$2.dx, epsilon: 2));
      expect(offset.dy, moreOrLessEquals(landscape[i].$2.dy, epsilon: 2));
    }
    // O círculo fica do lado de fora: à esquerda no Verde, à direita no Azul.
    expect(portrait[0].$2.dx, isNegative);
    expect(portrait[2].$2.dx, isPositive);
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
    expect(tester.widget<BoardView>(find.byType(BoardView)).isometric, isFalse);
    expect(find.text('ÚLTIMAS JOGADAS'), findsNothing);
  });
}
