import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/players.dart';
import 'package:ludo/progress/progress.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show calmAnimations, usePhone;

void main() {
  for (final won in [true, false]) {
    testWidgets(won ? 'vitória com classificação' : 'derrota com revanche', (
      tester,
    ) async {
      usePhone(tester);
      calmAnimations(tester);
      await tester.pumpWidget(MaterialApp(home: EndPreviewScreen(won: won)));
      await tester.pumpAndSettle();
      expect(
        find.text(won ? 'Você venceu!' : 'Amarelo venceu'),
        findsOneWidget,
      );
      expect(find.text(won ? 'Jogar de novo' : 'Revanche'), findsOneWidget);
      expect(find.text('1º'), findsOneWidget);
      expect(find.text('4/4 no centro'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });
  }

  testWidgets('mostra o XP ganho e o novo nível', (tester) async {
    usePhone(tester);
    calmAnimations(tester);
    const score = MatchScore(
      placement: 100,
      captures: 15,
      piecesHome: 20,
      streak: 0,
    );
    final outcome = MatchOutcome(
      score: score,
      before: LevelProgress.of(420),
      after: LevelProgress.of(420 + score.total),
      streak: 1,
    );
    await tester.pumpWidget(
      MaterialApp(home: EndPreviewScreen(won: true, outcome: outcome)),
    );
    await tester.pumpAndSettle();
    expect(find.text('+135 XP'), findsOneWidget);
    expect(find.textContaining('Novo nível: Aprendiz'), findsOneWidget);
  });
}

/// Tela de fim montada sem jogar uma partida: Você (vermelho) contra 3
/// máquinas, vencendo ou perdendo para o Amarelo.
class EndPreviewScreen extends StatelessWidget {
  const EndPreviewScreen({super.key, required this.won, this.outcome});

  final bool won;
  final MatchOutcome? outcome;

  @override
  Widget build(BuildContext context) {
    final players = <Player>[
      HumanPlayer(name: 'Você', color: PlayerColor.red),
      BotPlayer(name: 'Verde', color: PlayerColor.green),
      BotPlayer(name: 'Amarelo', color: PlayerColor.yellow),
      BotPlayer(name: 'Azul', color: PlayerColor.blue),
    ];
    const f = finishedProgress;
    final state = GameState.initial([for (final p in players) p.color])
        .copyWith(
          pieces: won
              ? {
                  PlayerColor.red: [f, f, f, f],
                  PlayerColor.green: [f, f, 30, 12],
                  PlayerColor.yellow: [f, 40, inBase, inBase],
                  PlayerColor.blue: [22, 5, inBase, inBase],
                }
              : {
                  PlayerColor.red: [f, f, 44, inBase],
                  PlayerColor.green: [f, 18, inBase, inBase],
                  PlayerColor.yellow: [f, f, f, f],
                  PlayerColor.blue: [f, f, f, 20],
                },
        );
    final winner = players[won ? 0 : 2];
    return Scaffold(
      body: Center(
        child: Stack(
          children: [
            EndOverlay(
              winner: winner,
              players: players,
              state: state,
              outcome: outcome,
              onPlayAgain: () => Navigator.of(context).maybePop(),
              onMenu: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
