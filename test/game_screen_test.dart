import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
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

/// Sai da partida local pela porta, deixando ela salva.
Future<void> saveAndLeave(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Sair da partida'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('Salvar e sair'));
}

/// Desliga as animações repetidas (o pulso das peças jogáveis), como o
/// "remover animações" do sistema, para o pumpAndSettle terminar.
void calmAnimations(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('nova partida: escolhe a cor, a disputa decide quem começa', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      LudoApp(store: MemoryStore({'ludo.tutorialSeen': 'true'})),
    );
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    expect(find.text('Nova partida'), findsOneWidget);
    expect(
      find.text(
        'Você (Vermelho) contra Verde, Amarelo e Azul.\n'
        'Todos rolam o dado: quem tirar mais começa.',
      ),
      findsOneWidget,
    );

    // Azul contra 1 máquina: ela fica na cor oposta (verde).
    await tester.tap(find.bySemanticsLabel('Azul'));
    await tester.tap(find.byTooltip('1 máquina'));
    await tester.pump();
    expect(
      find.text(
        'Você (Azul) contra Verde.\n'
        'Todos rolam o dado: quem tirar mais começa.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Iniciar partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Quem começa?'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Quem começa?'), findsNothing);
    // No cartão e na base de cada um no tabuleiro.
    expect(find.textContaining(RegExp(r'^\S+ \S+ \d\d$')), findsNWidgets(2));
    expect(find.text('Verde'), findsNWidgets(2));
    // Quem começou já jogou (a máquina joga sozinha); agora é a sua vez.
    expect(find.text('Rolar dado'), findsOneWidget);

    // Seu cartão fica embaixo à direita, como a sua base no tabuleiro.
    final you = tester.getCenter(
      find.textContaining(RegExp(r'^\S+ \S+ \d\d$')).first,
    );
    final rival = tester.getCenter(find.text('Verde').first);
    expect(you.dx, greaterThan(rival.dx));
    expect(you.dy, greaterThan(rival.dy));
    await saveAndLeave(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('rolar, escolher a peça e ver a máquina jogar', (tester) async {
    usePhone(tester);
    // Você: 6 (sai sozinha), 6 (escolhe), 2 (anda sozinha). Amarelo: 3.
    await tester.pumpWidget(gameApp([6, 6, 2, 3], setup: vsOneBot));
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
    // Vez da máquina (tira 3, não pode sair da base) e volta para você.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    final state = tester.widget<BoardView>(find.byType(BoardView)).state;
    // Saiu com 6, andou 6 e depois 2.
    expect(state.pieces[PlayerColor.red], [8, inBase, inBase, inBase]);
    expect(state.pieces[PlayerColor.yellow]!.every((p) => p == inBase), isTrue);
    expect(state.currentPlayer, PlayerColor.red);
    expect(find.text('Rolar dado'), findsOneWidget);
  });

  testWidgets('com 3 máquinas, cada uma joga na sua vez', (tester) async {
    usePhone(tester);
    // Todos tiram 2 e ninguém tem peça fora da base: a vez dá a volta.
    await tester.pumpWidget(gameApp([2]));
    await tester.pump();
    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    // Depois das 3 máquinas, a vez volta para você.
    final state = tester.widget<BoardView>(find.byType(BoardView)).state;
    expect(state.currentPlayer, PlayerColor.red);
    expect(state.lastRoll, isNull);
    expect(find.text('Rolar dado'), findsOneWidget);
  });

  testWidgets('o dado acompanha a cor de quem está na vez', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(gameApp([3], setup: vsOneBot));
    await tester.pump();
    // Antes da primeira rolagem, a cor de quem vai rolar.
    expect(
      tester.widget<DiceView>(find.byType(DiceView)).color,
      PlayerColor.red,
    );

    await tester.tap(find.text('Rolar dado'));
    await tester.pump();
    expect(
      tester.widget<DiceView>(find.byType(DiceView)).color,
      PlayerColor.red,
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    // A máquina (amarelo) rolou por último, mas a vez já voltou para a pessoa.
    expect(find.text('Rolar dado'), findsOneWidget);
    final back = tester.widget<DiceView>(find.byType(DiceView));
    expect(back.value, 3);
    expect(back.color, PlayerColor.red);
    expect(back.waiting, isTrue);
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

    await tester.pumpWidget(gameApp([2]));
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
    await tester.pumpWidget(gameApp([3, 2], setup: vsOneBot));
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

  for (final landscape in [false, true]) {
    final way = landscape ? 'deitado' : 'em pé';
    testWidgets('tocar em qualquer lugar rola o dado ($way)', (tester) async {
      usePhone(tester);
      if (landscape) {
        tester.view.physicalSize = const Size(900, 412) * 2.625;
      }
      await tester.pumpWidget(gameApp([6, 6, 2, 3], setup: vsOneBot));
      await tester.pump();
      GameState state() =>
          tester.widget<BoardView>(find.byType(BoardView)).state;
      List<int> mine() => state().pieces[PlayerColor.red]!;
      final board = tester.getCenter(find.byType(BoardView));

      // Logo que a vez chega o toque ainda não vale.
      await tester.tapAt(board);
      await tester.pump();
      expect(mine(), everyElement(inBase));

      // Nem o que erra por pouco os botões de cima.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(
        tester.getTopRight(find.byTooltip('Sair da partida')) +
            const Offset(4, 20),
      );
      await tester.pump();
      expect(mine(), everyElement(inBase));

      // No tabuleiro: sai 6 e a peça sai da base sozinha.
      await tester.tapAt(board);
      await tester.pump();
      expect(mine(), [0, inBase, inBase, inBase]);

      // Fora do tabuleiro: outro 6, agora com peças para escolher.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(
        landscape ? const Offset(300, 405) : const Offset(5, 450),
      );
      await tester.pump();
      expect(find.text('Escolha uma peça'), findsOneWidget);

      // Escolhendo a peça, o toque no vazio não faz nada.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(board);
      await tester.pump();
      expect(find.text('Escolha uma peça'), findsOneWidget);

      // Um toque só na peça não rola o dado seguinte.
      await tester.tap(find.bySemanticsLabel('Mover peça 1 (vermelho)'));
      await tester.pump();
      await tester.tapAt(board);
      await tester.pump();
      expect(mine(), [6, inBase, inBase, inBase]);
      expect(find.text('Rolar dado'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
