import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/tutorial/lessons.dart';
import 'package:ludo/tutorial/tutorial_controller.dart';
import 'package:ludo/tutorial/tutorial_lesson.dart';
import 'package:ludo/tutorial/tutorial_strings.dart';
import 'package:ludo/l10n/strings.dart';

/// Joga a lição [lesson] até o fim, sempre com a jogada pedida.
Future<TutorialController> play(
  WidgetTester tester,
  int lesson,
  PlayerColor you, {
  void Function(TutorialController c)? each,
}) async {
  final c = TutorialController(
    lessons: tutorialLessons(AppLanguage.pt.strings.tutorial),
    you: you,
    lesson: lesson,
  );
  addTearDown(c.dispose);
  for (var i = 0; i < 400 && !c.isDone; i++) {
    if (c.canRoll) {
      c.roll();
    } else if (c.selectableMoves.isNotEmpty) {
      final want = (c.step as YourRoll).want;
      c.pick(c.selectableMoves.firstWhere((m) => want?.call(m) ?? true));
    }
    await tester.pump(const Duration(milliseconds: 100));
    each?.call(c);
  }
  expect(c.isDone, isTrue, reason: 'a lição $lesson não terminou');
  return c;
}

void main() {
  for (final you in PlayerColor.values) {
    group('lições batem com o motor (${you.name})', () {
      final rival = TutorialSeats(you).rival;

      testWidgets('caminho até o centro', (tester) async {
        final c = await play(tester, 0, you);
        expect(c.state.pieces[you]!.first, finishedProgress);
      });

      testWidgets('1 tira o peão da base, sem jogada extra', (tester) async {
        final c = await play(tester, 1, you);
        expect(c.state.pieces[you]!.where((p) => p == 0), hasLength(1));
        expect(c.state.currentPlayer, rival);
      });

      testWidgets('6 dá escolha e outra jogada', (tester) async {
        var again = false;
        await play(
          tester,
          2,
          you,
          each: (c) => again |=
              c.canRoll && c.rollId == 1 && c.state.currentPlayer == you,
        );
        expect(again, isTrue);
      });

      testWidgets('captura devolve o rival e dá outra jogada', (tester) async {
        final c = await play(tester, 3, you);
        expect(c.state.pieces[rival], everyElement(inBase));
        expect(c.state.currentPlayer, you);
      });

      testWidgets('na estrela ninguém é capturado', (tester) async {
        final c = await play(tester, 4, you);
        final squares = [
          for (final p in [you, rival])
            for (final x in c.state.pieces[p]!) ?absoluteSquare(p, x),
        ];
        expect(squares.where((s) => s == (you.startSquare + 8) % 52).length, 2);
      });

      testWidgets('dupla não é capturada', (tester) async {
        final c = await play(tester, 5, you);
        expect(c.state.pieces[you]!.where((p) => p == 18), hasLength(2));
        final r = c.state.pieces[rival]!.first;
        expect(absoluteSquare(rival, r), absoluteSquare(you, 18));
      });

      testWidgets('centro só com o número exato', (tester) async {
        var waited = false;
        final c = await play(
          tester,
          6,
          you,
          each: (c) => waited |=
              c.rollId == 1 &&
              c.canRoll &&
              c.state.pieces[you]!.contains(finishedProgress - 3),
        );
        expect(waited, isTrue);
        expect(
          c.state.pieces[you]!.where((p) => p == finishedProgress),
          hasLength(3),
        );
        expect(c.state.currentPlayer, you);
      });
    });
  }

  testWidgets('jogada fora da lição explica e volta', (tester) async {
    final c = TutorialController(
      lessons: tutorialLessons(AppLanguage.pt.strings.tutorial),
      you: PlayerColor.red,
      lesson: 3,
    );
    addTearDown(c.dispose);
    c.roll();
    await tester.pump(const Duration(seconds: 1));
    final before = c.state;
    c.pick(c.selectableMoves.firstWhere((m) => !m.isCapture));
    expect(c.text, contains('não captura'));
    await tester.pump(const Duration(seconds: 4));
    expect(c.state, before);
    expect(c.selectableMoves, hasLength(2));
  });
}
