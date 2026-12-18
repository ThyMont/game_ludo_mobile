import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/main.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'game/game_controller_test.dart' show ScriptedDice;

Widget gameApp(List<int> rolls) => MaterialApp(
  home: GameScreen(
    createController: () => createVsBotGame(
      dice: ScriptedDice(rolls),
      botThinkTime: const Duration(milliseconds: 10),
    ),
  ),
);

void main() {
  testWidgets('a tela inicial abre a partida', (tester) async {
    await tester.pumpWidget(const LudoApp());
    await tester.tap(find.text('Jogar contra a máquina'));
    await tester.pumpAndSettle();
    expect(find.text('Contra a máquina'), findsOneWidget);
    expect(find.text('Rolar dado'), findsOneWidget);
    // Sai da tela para encerrar a partida.
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
  });

  testWidgets('rolar, escolher a peça e ver a máquina jogar', (tester) async {
    // Você: 6 (sai sozinha), 6 (escolhe), 2 (anda sozinha). Máquina: 1.
    await tester.pumpWidget(gameApp([6, 6, 2, 1]));
    await tester.pump();

    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    expect(find.text('Escolha uma peça'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Mover peça')), findsNWidgets(4));

    await tester.tap(find.bySemanticsLabel('Mover peça 1 (vermelho)'));
    await tester.pump();
    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    // Vez da máquina (tira 1, não pode sair da base) e volta para você.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text('Máquina tirou 1 e não pôde mover.'), findsOneWidget);
    expect(find.text('Você tirou 2 e andou 2 casas.'), findsOneWidget);
    expect(find.text('Rolar dado'), findsOneWidget);
  });

  testWidgets('tabuleiro e dado ficam acima da barra de 3 botões', (
    tester,
  ) async {
    const densidade = 2.75;
    const tela = Size(360, 690); // celular pequeno
    tester.view.devicePixelRatio = densidade;
    tester.view.physicalSize = tela * densidade;
    const padding = FakeViewPadding(
      top: 24 * densidade,
      bottom: 48 * densidade,
    );
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(gameApp([1]));
    await tester.pump();
    expect(tester.takeException(), isNull);

    final baseLivre = tela.height - 48;
    expect(
      tester.getRect(find.text('Rolar dado')).bottom,
      lessThanOrEqualTo(baseLivre),
    );
    expect(
      tester.getRect(find.byType(FilledButton)).bottom,
      lessThanOrEqualTo(baseLivre),
    );
    expect(
      tester.getRect(find.text('Contra a máquina')).top,
      greaterThanOrEqualTo(24),
    );
  });
}
