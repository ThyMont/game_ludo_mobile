import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/main.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/tutorial/tutorial_strings.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/dice_view.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:ludo/ui/tutorial_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../game_screen_test.dart' show calmAnimations, usePhone;

const _invite = 'É a sua primeira partida?';

/// Joga o tutorial aberto até a tela final, conferindo o layout em cada
/// passo (texto cortado ou estourado vira erro do teste).
Future<void> _playAll(
  WidgetTester tester,
  Strings s, {
  VoidCallback? onStep,
}) async {
  final t = s.tutorial;
  for (var i = 0; i < 1500 && find.text(t.ready).evaluate().isEmpty; i++) {
    onStep?.call();
    final board = tester.widgetList<BoardView>(find.byType(BoardView)).last;
    Finder button(String label) => find.widgetWithText(FilledButton, label);
    if (button(t.nextRule).evaluate().isNotEmpty) {
      await tester.tap(button(t.nextRule));
    } else if (button(t.finish).evaluate().isNotEmpty) {
      await tester.tap(button(t.finish));
    } else if (button(s.rollDice).evaluate().isNotEmpty) {
      await tester.tap(button(s.rollDice));
    } else if (board.selectableMoves.isNotEmpty) {
      // A jogada da lição é sempre com a primeira peça.
      board.onPick(board.selectableMoves.first);
    }
    await tester.pump(const Duration(milliseconds: 150));
  }
  await tester.pumpAndSettle();
  expect(find.text(t.ready), findsOneWidget);
}

void main() {
  testWidgets('primeira vez: convida, ensina e segue para a partida', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    expect(find.text(_invite), findsOneWidget);

    await tester.tap(find.text('Aprender a jogar'));
    await tester.pumpAndSettle();
    await _playAll(tester, AppLanguage.pt.strings);
    await tester.tap(find.text('Vamos jogar'));
    await tester.pumpAndSettle();
    expect(find.text('Nova partida'), findsOneWidget);
    expect(store.read(tutorialSeenKey), 'true');
    expect(ProgressStore(store).progress.tutorialDone, isTrue);
  });

  testWidgets(
    '"Já sei jogar" vai direto para a partida e não volta a perguntar',
    (tester) async {
      usePhone(tester);
      await tester.pumpWidget(LudoApp(store: MemoryStore()));
      await tester.tap(find.text('Jogo local'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Já sei jogar'));
      await tester.pumpAndSettle();
      expect(find.text('Nova partida'), findsOneWidget);

      Navigator.of(tester.element(find.text('Nova partida'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jogo local'));
      await tester.pumpAndSettle();
      expect(find.text(_invite), findsNothing);
      expect(find.text('Nova partida'), findsOneWidget);
    },
  );

  testWidgets('"Pular" no meio da lição vai para a partida', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(LudoApp(store: MemoryStore()));
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprender a jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();
    expect(find.text('Nova partida'), findsOneWidget);
    // Nada da lição abandonada pode sobrar rodando.
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('quem já jogou não vê o convite', (tester) async {
    usePhone(tester);
    final store = MemoryStore({'ludo.progress': '{"games":3,"wins":1}'});
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    expect(find.text(_invite), findsNothing);
    expect(find.text('Nova partida'), findsOneWidget);
  });

  testWidgets('o "?" abre a lista, e cada regra abre só a sua lição', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(LudoApp(store: MemoryStore()));
    await tester.tap(find.byTooltip('Como jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tire 1 ou 6 para sair da base'));
    await tester.pumpAndSettle();
    expect(find.text('Pular'), findsNothing);
    await tester.tap(find.text('Rolar dado'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.byType(HowToPlayScreen), findsOneWidget);
    expect(find.byType(TutorialScreen), findsNothing);
  });

  for (final landscape in [false, true]) {
    final way = landscape ? 'deitado' : 'em pé';
    testWidgets('tocar no tabuleiro rola o dado ($way)', (tester) async {
      usePhone(tester);
      if (landscape) {
        tester.view.physicalSize = const Size(900, 412) * 2.625;
      }
      // Lição do 6: rola, escolhe a peça e rola de novo.
      await tester.pumpWidget(
        const MaterialApp(home: TutorialScreen(lesson: 2)),
      );
      await tester.pump();
      int rolls() => tester.widget<DiceView>(find.byType(DiceView)).rollId;
      BoardView board() => tester.widget<BoardView>(find.byType(BoardView));
      final center = tester.getCenter(find.byType(BoardView));
      Future<void> tapBoard() async {
        await tester.tapAt(center);
        await tester.pump();
      }

      // O toque que abriu a lição ainda não vale.
      await tapBoard();
      expect(rolls(), 0);

      await tester.pump(const Duration(milliseconds: 500));
      await tapBoard();
      expect(rolls(), 1);
      for (var i = 0; i < 40 && board().selectableMoves.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Escolhendo a peça, tocar no vazio não faz nada.
      expect(board().selectableMoves, isNotEmpty);
      await tapBoard();
      expect(rolls(), 1);
      expect(board().selectableMoves, isNotEmpty);

      // A peça anda com um toque nela; logo que a vez volta, um toque a mais
      // não rola.
      await tester.tap(find.bySemanticsLabel(RegExp('^Mover peça 1 ')));
      await tester.pump();
      final roll = find.widgetWithText(FilledButton, 'Rolar dado');
      for (var i = 0; i < 80 && roll.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(roll, findsOneWidget);
      await tapBoard();
      expect(rolls(), 1);
      await tester.pump(const Duration(milliseconds: 500));
      await tapBoard();
      expect(rolls(), 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('aberto no meio da partida, terminar volta para ela', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore({tutorialSeenKey: 'true'});
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Como jogar'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Como jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fazer o tutorial completo'));
    await tester.pumpAndSettle();
    await _playAll(tester, AppLanguage.pt.strings);
    await tester.tap(find.text('Vamos jogar'));
    await tester.pumpAndSettle();
    expect(find.byType(HowToPlayScreen), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('antes de rolar, o dado já está na cor da pessoa', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      LudoApp(store: MemoryStore({'ludo.themeMode': 'dark'})),
    );
    await tester.tap(find.byTooltip('Como jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tire 1 ou 6 para sair da base'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final dice = tester.widget<DiceView>(find.byType(DiceView));
    expect(dice.value, isNull);
    expect(dice.color, isNotNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  // Deitado, igual à partida: tabuleiro isométrico e nada de rolagem.
  for (final language in AppLanguage.values.where(
    (l) => l != AppLanguage.system,
  )) {
    for (final size in const [Size(827, 386), Size(640, 360)]) {
      testWidgets('deitado não rola: ${language.name}, ${size.width.toInt()}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = size * 2;
        addTearDown(tester.view.reset);
        calmAnimations(tester);
        final s = language.strings;
        await tester.pumpWidget(
          LudoApp(
            store: MemoryStore({
              'ludo.language': language.name,
              'ludo.textSize': 'large',
            }),
          ),
        );
        await tester.tap(find.byTooltip(s.howToPlay));
        await tester.pumpAndSettle();
        await tester.tap(find.text(s.tutorial.fullTutorial));
        await tester.pumpAndSettle();
        void fits() {
          for (final state in tester.stateList<ScrollableState>(
            find.descendant(
              of: find.byType(TutorialScreen),
              matching: find.byType(Scrollable),
            ),
          )) {
            expect(state.position.maxScrollExtent, lessThan(0.5));
          }
        }

        await _playAll(
          tester,
          s,
          onStep: () {
            final boards = find.byType(BoardView);
            if (boards.evaluate().isNotEmpty) {
              expect(tester.widget<BoardView>(boards).isometric, isTrue);
            }
            fits();
          },
        );
        fits();
      });
    }
  }

  // Cada idioma num tema e num tamanho diferente, sempre com letra grande.
  final cases = [
    (AppLanguage.pt, BoardStyleId.classic, const Size(360, 640)),
    (AppLanguage.en, BoardStyleId.wood, const Size(360, 640)),
    (AppLanguage.es, BoardStyleId.candy, const Size(360, 640)),
    (AppLanguage.fr, BoardStyleId.neon, const Size(360, 640)),
    (AppLanguage.fr, BoardStyleId.dogs, const Size(640, 360)),
    (AppLanguage.es, BoardStyleId.elements, const Size(640, 360)),
    (AppLanguage.pt, BoardStyleId.wood, const Size(800, 1280)),
  ];
  for (final (language, style, size) in cases) {
    testWidgets('cabe com letra grande: ${language.name}, ${style.name}, '
        '${size.width.toInt()}×${size.height.toInt()}', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      calmAnimations(tester);
      final s = language.strings;
      await tester.pumpWidget(
        LudoApp(
          store: MemoryStore({
            'ludo.language': language.name,
            'ludo.boardStyle': style.name,
            'ludo.textSize': 'large',
          }),
        ),
      );
      await tester.tap(find.byTooltip(s.howToPlay));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(s.tutorial.fullTutorial));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.tutorial.fullTutorial));
      await tester.pumpAndSettle();
      await _playAll(tester, s);
    });
  }
}
