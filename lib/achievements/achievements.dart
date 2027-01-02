import '../progress/progress.dart';

/// O que uma conquista olha para saber quanto a pessoa já fez.
typedef AchievementCount = int Function(PlayerProgress progress);

/// As conquistas do V-Ludo.
///
/// Todas saem do que o aparelho já guarda ([PlayerProgress]), então valem
/// também para as partidas jogadas antes de elas existirem. Este arquivo não
/// conhece o Google Play Games: na web, no iPhone ou sem login, nada aqui
/// muda o jogo.
///
/// Depois de publicadas no Play Console, não mudar o significado de uma
/// conquista nem reaproveitar o nome dela.
enum Achievement {
  tutorial(points: 10, goal: 1, count: _tutorial),
  firstHome(points: 10, goal: 1, count: _piecesHome),
  firstMatch(points: 10, goal: 1, count: _finished),
  firstCapture(points: 10, goal: 1, count: _captures),
  firstWin(points: 20, goal: 1, count: _wins),
  firstOnline(points: 20, goal: 1, count: _onlineFinished),
  fullTableWin(points: 25, goal: 1, count: _fullTableWins),
  hunter(points: 30, goal: 1, count: _hunterMatches),
  peacefulWin(points: 30, goal: 1, count: _peacefulWins),
  streak3(points: 30, goal: 1, count: _streak3),
  streak5(points: 75, goal: 1, count: _streak5),
  matches25(points: 40, goal: 25, count: _finished, incremental: true),
  captures100(points: 50, goal: 100, count: _captures, incremental: true),
  wins50(points: 100, goal: 50, count: _wins, incremental: true),
  strategist(points: 40, goal: 1, count: _reachedStrategist),
  legend(points: 150, goal: 1, count: _reachedLegend);

  const Achievement({
    required this.points,
    required this.goal,
    required this.count,
    this.incremental = false,
  });

  /// Pontos no Play Games: múltiplos de 5, até 200 cada e 2.000 no total.
  final int points;

  /// Quanto [count] precisa alcançar.
  final int goal;
  final AchievementCount count;

  /// Mostra uma barra de avanço (ex.: 40 de 100 capturas).
  final bool incremental;

  /// Quanto a pessoa já fez, sem passar da meta.
  int stepsOf(PlayerProgress progress) => count(progress).clamp(0, goal);

  bool unlockedBy(PlayerProgress progress) => count(progress) >= goal;

  /// Capturas numa partida só para ganhar [hunter].
  static const hunterCaptures = 4;
}

int _tutorial(PlayerProgress p) => p.tutorialDone ? 1 : 0;
int _piecesHome(PlayerProgress p) => p.piecesHome;
int _finished(PlayerProgress p) => p.games - p.resigns;
int _captures(PlayerProgress p) => p.captures;
int _wins(PlayerProgress p) => p.wins;
int _fullTableWins(PlayerProgress p) => p.modes[3]?.wins ?? 0;
int _streak3(PlayerProgress p) => p.bestStreak >= 3 ? 1 : 0;
int _streak5(PlayerProgress p) => p.bestStreak >= 5 ? 1 : 0;
int _reachedStrategist(PlayerProgress p) => p.level.index >= 2 ? 1 : 0;
int _reachedLegend(PlayerProgress p) => p.level.index >= 4 ? 1 : 0;

// Estas olham cada partida, no histórico (as últimas 200). Uma vez
// desbloqueada no Play Games, a conquista não se perde quando a partida sai
// do histórico.
int _matches(PlayerProgress p, bool Function(MatchResult) test) =>
    p.history.where((m) => !m.result.resigned && test(m.result)).length;

int _onlineFinished(PlayerProgress p) => _matches(p, (r) => r.online);
int _hunterMatches(PlayerProgress p) =>
    _matches(p, (r) => r.captures >= Achievement.hunterCaptures);
int _peacefulWins(PlayerProgress p) =>
    _matches(p, (r) => r.won && r.captures == 0);
