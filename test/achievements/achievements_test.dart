import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/achievements/achievements.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';

Set<Achievement> _unlocked(PlayerProgress p) => {
  for (final a in Achievement.values)
    if (a.unlockedBy(p)) a,
};

void main() {
  late MemoryStore store;
  late ProgressStore progress;
  setUp(() {
    store = MemoryStore();
    progress = ProgressStore(store);
  });

  void play({
    int players = 4,
    int placement = 2,
    int captures = 0,
    int home = 0,
    bool resigned = false,
    bool online = false,
  }) => progress.record(
    MatchResult(
      players: players,
      placement: placement,
      captures: captures,
      piecesHome: home,
      resigned: resigned,
      online: online,
    ),
  );

  group('limites do Play Games', () {
    test('pontos em múltiplos de 5, até 200 cada e com folga nos 2.000', () {
      for (final a in Achievement.values) {
        expect(a.points % 5, 0, reason: a.name);
        expect(a.points, inInclusiveRange(5, 200), reason: a.name);
      }
      final total = Achievement.values.fold(0, (sum, a) => sum + a.points);
      expect(total, lessThanOrEqualTo(1000));
    });

    test('pelo menos 10 conquistas', () {
      expect(Achievement.values.length, greaterThanOrEqualTo(10));
    });
  });

  test('quem nunca jogou não tem nenhuma', () {
    expect(_unlocked(progress.progress), isEmpty);
  });

  test('desistir não conta como partida terminada', () {
    play(resigned: true, online: true, captures: 4);
    expect(_unlocked(progress.progress), {Achievement.firstCapture});
  });

  test('tutorial completo', () {
    progress.completeTutorial();
    expect(_unlocked(progress.progress), {Achievement.tutorial});
    play();
    expect(ProgressStore(store).progress.tutorialDone, isTrue);
  });

  test('partida online terminada, mesmo sem vencer', () {
    play();
    expect(_unlocked(progress.progress), {Achievement.firstMatch});
    play(online: true);
    expect(
      _unlocked(ProgressStore(store).progress),
      containsAll([Achievement.firstMatch, Achievement.firstOnline]),
    );
  });

  test('vitória na mesa cheia sem capturar ninguém', () {
    play(placement: 1, home: 4);
    expect(_unlocked(progress.progress), {
      Achievement.firstMatch,
      Achievement.firstHome,
      Achievement.firstWin,
      Achievement.fullTableWin,
      Achievement.peacefulWin,
    });
  });

  test('vitória no mano a mano não conta como mesa cheia', () {
    play(players: 2, placement: 1, captures: 1);
    expect(_unlocked(progress.progress), {
      Achievement.firstMatch,
      Achievement.firstCapture,
      Achievement.firstWin,
    });
  });

  test('capturas somam entre partidas, mas o Caçador é numa só', () {
    play(captures: 3);
    play(captures: 3);
    expect(Achievement.captures100.stepsOf(progress.progress), 6);
    expect(Achievement.hunter.unlockedBy(progress.progress), isFalse);
    play(captures: 4);
    expect(Achievement.hunter.unlockedBy(progress.progress), isTrue);
  });

  test('sequência continua valendo depois de perder', () {
    for (var i = 0; i < 3; i++) {
      play(placement: 1, captures: 1);
    }
    play();
    expect(Achievement.streak3.unlockedBy(progress.progress), isTrue);
    expect(Achievement.streak5.unlockedBy(progress.progress), isFalse);
  });

  test('progresso salvo por versões antigas vale e o avanço para na meta', () {
    final old = PlayerProgress.fromJson(
      (jsonDecode(
        '{"xp":12000,"games":140,"wins":60,"resigns":2,'
        '"captures":400,"home":300,"bestStreak":6}',
      ) as Map).cast<String, Object?>(),
    );
    expect(Achievement.captures100.stepsOf(old), 100);
    expect(
      _unlocked(old),
      containsAll([
        Achievement.matches25,
        Achievement.wins50,
        Achievement.streak5,
        Achievement.strategist,
        Achievement.legend,
      ]),
    );
  });
}
