import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/main.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/dice_view.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'game/game_controller_test.dart' show ScriptedDice;

/// Você (vermelho) contra uma máquina (amarelo).
const vsOneBot = LocalGameSetup({
  PlayerColor.red: SeatType.human,
  PlayerColor.green: SeatType.empty,
  PlayerColor.yellow: SeatType.bot,
  PlayerColor.blue: SeatType.empty,
});

Widget gameApp(
  List<int> rolls, {
  LocalGameSetup setup = LocalGameSetup.standard,
}) => MaterialApp(
  home: GameScreen(
    createController: () => createLocalGame(
      setup,
      dice: ScriptedDice(rolls),
      botThinkTime: const Duration(milliseconds: 10),
    ),
  ),
);

/// Celular comum em retrato (412×900), com espaço para 3 linhas de histórico.
void usePhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 2.625;
  tester.view.physicalSize = const Size(412, 900) * 2.625;
  addTearDown(tester.view.reset);
  calmAnimations(tester);
}

/// Desliga as animações repetidas (o pulso das peças jogáveis), como o
/// "remover animações" do sistema, para o pumpAndSettle terminar.
void calmAnimations(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('jogo local abre a seleção e inicia com o padrão', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(const LudoApp());
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha quem joga em cada cor.'), findsOneWidget);
    expect(find.text('4 jogadores'), findsOneWidget);

    await tester.tap(find.text('Iniciar partida'));
    await tester.pumpAndSettle();
    for (final name in ['Você', 'Verde', 'Amarelo', 'Azul']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Rolar dado'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
  });

  testWidgets('a seleção exige 2 jogadores e aceita várias pessoas', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(const LudoApp());
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();

    // Máquina → Vazio em verde, amarelo e azul.
    for (final color in ['Verde', 'Amarelo', 'Azul']) {
      await tester.tap(find.byTooltip('$color: próxima opção'));
      await tester.pump();
    }
    expect(find.text('Escolha pelo menos 2 jogadores.'), findsOneWidget);
    final start = find.ancestor(
      of: find.text('Iniciar partida'),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(start).onPressed, isNull);

    // Vazio → Pessoa no azul: duas pessoas, cada uma com o nome da cor.
    await tester.tap(find.byTooltip('Azul: próxima opção'));
    await tester.pump();
    expect(find.text('2 jogadores'), findsOneWidget);
    await tester.tap(find.text('Iniciar partida'));
    await tester.pumpAndSettle();
    expect(find.text('Vermelho'), findsOneWidget);
    expect(find.text('Azul'), findsOneWidget);
    expect(find.text('Vez do Vermelho: role o dado.'), findsOneWidget);

    // O dado aqui é aleatório: rola até sair algo sem 6 (com 6 o Vermelho
    // joga de novo) e a vez passa para o Azul, no mesmo aparelho.
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Rolar dado'));
      await tester.pumpAndSettle();
      if (find.text('Vez do Azul: role o dado.').evaluate().isNotEmpty) break;
      // Depois de um 6 pode ser preciso escolher a peça.
      final pieces = find.bySemanticsLabel(RegExp('Mover peça'));
      if (pieces.evaluate().isNotEmpty) {
        await tester.tap(pieces.first);
        await tester.pumpAndSettle();
        if (find.text('Vez do Azul: role o dado.').evaluate().isNotEmpty) {
          break;
        }
      }
    }
    expect(find.text('Vez do Azul: role o dado.'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar ao menu'));
    await tester.pumpAndSettle();
  });

  testWidgets('rolar, escolher a peça e ver a máquina jogar', (tester) async {
    usePhone(tester);
    // Você: 6 (sai sozinha), 6 (escolhe), 2 (anda sozinha). Amarelo: 1.
    await tester.pumpWidget(gameApp([6, 6, 2, 1], setup: vsOneBot));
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
    expect(find.text('Amarelo tirou 1 e não pôde mover.'), findsOneWidget);
    expect(find.text('Você tirou 2 e andou 2 casas.'), findsOneWidget);
    expect(find.text('Rolar dado'), findsOneWidget);
  });

  testWidgets('com 3 máquinas, cada uma joga na sua vez', (tester) async {
    usePhone(tester);
    // Todos tiram 1 e ninguém tem peça fora da base: a vez dá a volta.
    await tester.pumpWidget(gameApp([1]));
    await tester.pump();
    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text('Azul tirou 1 e não pôde mover.'), findsOneWidget);
    expect(find.text('Amarelo tirou 1 e não pôde mover.'), findsOneWidget);
    expect(find.text('Verde tirou 1 e não pôde mover.'), findsOneWidget);
    expect(find.text('Rolar dado'), findsOneWidget);
  });

  testWidgets('o dado fica com a cor de quem rolou', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(gameApp([3], setup: vsOneBot));
    await tester.pump();
    expect(tester.widget<DiceView>(find.byType(DiceView)).color, isNull);

    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    expect(
      tester.widget<DiceView>(find.byType(DiceView)).color,
      PlayerColor.red,
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    // A máquina (amarelo) rolou por último.
    expect(
      tester.widget<DiceView>(find.byType(DiceView)).color,
      PlayerColor.yellow,
    );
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

    // Com 4 jogadores o tabuleiro encolhe, mas continua jogável.
    final board = tester.getSize(find.byType(BoardView));
    expect(board.width, greaterThan(240));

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
      tester.getRect(find.text('Jogo local')).top,
      greaterThanOrEqualTo(24),
    );
  });

  testWidgets('depois de rolar, o botão mostra que o jogo está trabalhando', (
    tester,
  ) async {
    usePhone(tester);
    // Você tira 3 (sem peça fora, não move); a máquina pensa em seguida.
    await tester.pumpWidget(gameApp([3, 1], setup: vsOneBot));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Aguarde'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Rolar dado'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
