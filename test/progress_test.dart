import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';

void main() {
  group('pontuação', () {
    test('colocação, capturas, peças no centro', () {
      final s = Scoring.score(
        const MatchResult(players: 3, placement: 2, captures: 3, piecesHome: 2),
      );
      expect(s.placement, 50);
      expect(s.captures, 15);
      expect(s.piecesHome, 10);
      expect(s.total, 75);
    });

    test('último lugar não pontua; mano a mano vale 60', () {
      expect(
        Scoring.score(const MatchResult(players: 4, placement: 4)).placement,
        0,
      );
      expect(
        Scoring.score(const MatchResult(players: 4, placement: 3)).placement,
        25,
      );
      expect(
        Scoring.score(const MatchResult(players: 2, placement: 1)).placement,
        60,
      );
      expect(
        Scoring.score(const MatchResult(players: 2, placement: 2)).placement,
        0,
      );
    });

    test('sequência soma 10% por vitória seguida, até 50%', () {
      const win = MatchResult(players: 4, placement: 1);
      expect(Scoring.score(win, streakBefore: 2).streak, 20);
      expect(Scoring.score(win, streakBefore: 9).streak, 50);
      const second = MatchResult(players: 4, placement: 2);
      expect(Scoring.score(second, streakBefore: 3).streak, 0);
    });

    test('desistir é derrota e só fica com os bônus', () {
      final s = Scoring.score(
        const MatchResult(
          players: 4,
          placement: 4,
          captures: 2,
          resigned: true,
        ),
      );
      expect(s.placement, 0);
      expect(s.total, 10);
    });
  });

  group('níveis', () {
    test('nomes, estrelas e o que falta', () {
      expect(LevelProgress.of(0).name, 'Iniciante');
      expect(LevelProgress.of(0).stars, 0);
      expect(LevelProgress.of(125).stars, 1); // 1/4 do caminho até 500
      expect(LevelProgress.of(499).stars, 3);
      expect(LevelProgress.of(499).nextIsLevel, isTrue);
      expect(LevelProgress.of(499).remaining, 1);
      expect(LevelProgress.of(500).name, 'Aprendiz');
      expect(LevelProgress.of(500).stars, 0);
      expect(LevelProgress.of(5000).name, 'Mestre');
      expect(LevelProgress.of(12000).name, 'Lenda');
      expect(LevelProgress.of(16000).stars, 1);
      expect(LevelProgress.of(25000).isMax, isTrue);
      expect(LevelProgress.of(25000).fraction, 1);
    });
  });

  test('o resultado sai da classificação e das capturas', () {
    final state = GameState(
      players: const [PlayerColor.red, PlayerColor.green, PlayerColor.yellow],
      pieces: {
        PlayerColor.red: [57, 57, 57, 57].map((_) => finishedProgress).toList(),
        PlayerColor.green: [finishedProgress, 10, inBase, inBase],
        PlayerColor.yellow: [finishedProgress, 30, inBase, inBase],
      },
      currentPlayerIndex: 0,
      phase: TurnPhase.finished,
      captures: const {PlayerColor.yellow: 3, PlayerColor.green: 2},
    );
    expect(standingsOf(state), [
      PlayerColor.red,
      PlayerColor.yellow,
      PlayerColor.green,
    ]);
    final r = MatchResult.of(state, PlayerColor.green);
    expect(r.captures, 2);
    expect(r.placement, 3);
    expect(r.piecesHome, 1);
    expect(r.won, isFalse);
  });

  test('o progresso soma, guarda e volta ao abrir de novo', () {
    final store = MemoryStore();
    final progress = ProgressStore(store);
    final first = progress.record(
      const MatchResult(players: 3, placement: 1, captures: 2, piecesHome: 4),
      at: DateTime(2026, 12, 19),
    );
    expect(first.score.total, 100 + 10 + 20);
    expect(first.streak, 1);
    final second = progress.record(
      const MatchResult(players: 3, placement: 1, piecesHome: 4),
    );
    expect(second.score.streak, 10); // 2ª vitória seguida
    progress.record(
      const MatchResult(players: 2, placement: 2, resigned: true),
    );

    final again = ProgressStore(store).progress;
    expect(again.games, 3);
    expect(again.wins, 2);
    expect(again.resigns, 1);
    expect(again.streak, 0);
    expect(again.bestStreak, 2);
    expect(again.modes[2]!.games, 2);
    expect(again.modes[1]!.wins, 0);
    expect(again.history, hasLength(3));
    expect(again.history.first.at, DateTime(2026, 12, 19));
    expect(again.xp, first.score.total + second.score.total);
  });

  test('subir de nível aparece no resultado', () {
    final store = MemoryStore({'ludo.progress': '{"xp": 480}'});
    final outcome = ProgressStore(store)
        .record(const MatchResult(players: 3, placement: 1));
    expect(outcome.before.name, 'Iniciante');
    expect(outcome.after.name, 'Aprendiz');
    expect(outcome.leveledUp, isTrue);
  });
}
