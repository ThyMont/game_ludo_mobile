import 'dart:convert';
import 'dart:math' as math;

import '../engine.dart';
import '../storage/key_value_store.dart';

/// Classificação no fim da partida: quem tem mais peças no centro fica na
/// frente e, no empate, quem andou mais.
List<PlayerColor> standingsOf(GameState state) {
  int home(PlayerColor c) =>
      state.pieces[c]!.where((x) => x == finishedProgress).length;
  int walked(PlayerColor c) =>
      state.pieces[c]!.fold(0, (sum, x) => sum + math.max(0, x));
  return [...state.players]..sort((a, b) {
    final byHome = home(b).compareTo(home(a));
    return byHome != 0 ? byHome : walked(b).compareTo(walked(a));
  });
}

/// O que a pessoa fez numa partida, para calcular a pontuação.
class MatchResult {
  const MatchResult({
    required this.players,
    required this.placement,
    this.captures = 0,
    this.piecesHome = 0,
    this.resigned = false,
    this.online = false,
  });

  /// Monta o resultado de [you] a partir do estado final.
  factory MatchResult.of(
    GameState state,
    PlayerColor you, {
    int captures = 0,
    bool resigned = false,
    bool online = false,
  }) => MatchResult(
    players: state.players.length,
    placement: resigned
        ? state.players.length
        : standingsOf(state).indexOf(you) + 1,
    captures: captures,
    piecesHome: state.pieces[you]!.where((x) => x == finishedProgress).length,
    resigned: resigned,
    online: online,
  );

  /// Quantos jogadores tinha a partida (a pessoa e as máquinas).
  final int players;

  /// Colocação final, a partir de 1. Quem desiste fica em último.
  final int placement;
  final int captures;
  final int piecesHome;
  final bool resigned;

  /// Partida pela internet, contra outras pessoas.
  final bool online;

  bool get won => placement == 1 && !resigned;
}

/// Pontos (XP) de uma partida, separados para mostrar de onde vieram.
class MatchScore {
  const MatchScore({
    required this.placement,
    required this.captures,
    required this.piecesHome,
    required this.streak,
  });

  final int placement;
  final int captures;
  final int piecesHome;

  /// Extra pela sequência de vitórias.
  final int streak;

  int get total => placement + captures + piecesHome + streak;
}

/// Regras da pontuação.
abstract final class Scoring {
  /// Pontos pela colocação: 1º, 2º e 3º lugar (o último não ganha).
  static const placementPoints = [100, 50, 25];

  /// Vitória no mano a mano (contra uma máquina só, que é mais fácil).
  static const duelWin = 60;

  static const perCapture = 5;
  static const perPieceHome = 5;

  /// Cada vitória seguida antes desta soma 10% sobre a colocação, até 50%.
  static const streakStep = 0.1;
  static const streakMaxSteps = 5;

  static MatchScore score(MatchResult r, {int streakBefore = 0}) {
    final last = r.placement >= r.players;
    final placement = r.resigned || last
        ? 0
        : r.players == 2
        ? duelWin
        : placementPoints[r.placement - 1];
    final steps = r.won ? math.min(streakBefore, streakMaxSteps) : 0;
    return MatchScore(
      placement: placement,
      captures: r.captures * perCapture,
      piecesHome: r.piecesHome * perPieceHome,
      streak: (placement * steps * streakStep).round(),
    );
  }
}

/// Um nível de progressão, com o XP em que começa.
class Level {
  const Level(this.name, this.xp);
  final String name;
  final int xp;
}

/// Onde a pessoa está: nível, estrelas dentro dele e quanto falta.
class LevelProgress {
  const LevelProgress._({
    required this.index,
    required this.stars,
    required this.xp,
    required this.from,
    required this.to,
  });

  /// Os níveis, do primeiro ao último.
  static const levels = [
    Level('Iniciante', 0),
    Level('Aprendiz', 500),
    Level('Estrategista', 2000),
    Level('Mestre', 5000),
    Level('Lenda', 12000),
  ];

  /// Estrelas da Lenda (o último nível não tem um próximo para dividir).
  static const legendStars = [16000, 20000, 25000];

  static const maxStars = 3;

  factory LevelProgress.of(int xp) {
    var index = 0;
    while (index + 1 < levels.length && xp >= levels[index + 1].xp) {
      index++;
    }
    // Marcos dentro do nível: começo, 3 estrelas e o próximo nível.
    final start = levels[index].xp;
    final List<int> marks;
    if (index + 1 < levels.length) {
      final end = levels[index + 1].xp;
      marks = [
        start,
        for (var s = 1; s <= maxStars; s++)
          start + ((end - start) * s / (maxStars + 1)).round(),
        end,
      ];
    } else {
      marks = [start, ...legendStars];
    }
    var stars = 0;
    while (stars < maxStars && xp >= marks[stars + 1]) {
      stars++;
    }
    final top = stars + 1 >= marks.length;
    return LevelProgress._(
      index: index,
      stars: stars,
      xp: xp,
      from: marks[stars],
      to: top ? null : marks[stars + 1],
    );
  }

  final int index;
  final int stars;
  final int xp;

  /// XP do último marco alcançado e do próximo (null: chegou ao topo).
  final int from;
  final int? to;

  Level get level => levels[index];
  String get name => level.name;
  bool get isMax => to == null;

  /// Do último marco ao próximo, de 0 a 1.
  double get fraction => to == null ? 1 : (xp - from) / (to! - from);

  /// O próximo marco é um nível novo (e não só uma estrela)?
  bool get nextIsLevel => stars == maxStars && index + 1 < levels.length;

  /// Quanto falta para o próximo marco.
  int get remaining => to == null ? 0 : to! - xp;
}

/// Totais de uma modalidade (contra 1, 2 ou 3 máquinas).
class ModeStats {
  const ModeStats({this.games = 0, this.wins = 0});
  final int games;
  final int wins;

  ModeStats add({required bool won}) =>
      ModeStats(games: games + 1, wins: wins + (won ? 1 : 0));

  Map<String, Object?> toJson() => {'games': games, 'wins': wins};
  factory ModeStats.fromJson(Map<String, Object?> j) =>
      ModeStats(games: j['games'] as int? ?? 0, wins: j['wins'] as int? ?? 0);
}

/// Uma partida no histórico (guardado para recompensas futuras, inclusive
/// retroativas).
class MatchRecord {
  const MatchRecord({required this.at, required this.result, required this.xp});

  final DateTime at;
  final MatchResult result;
  final int xp;

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'players': result.players,
    'placement': result.placement,
    'captures': result.captures,
    'home': result.piecesHome,
    if (result.resigned) 'resigned': true,
    if (result.online) 'online': true,
    'xp': xp,
  };

  factory MatchRecord.fromJson(Map<String, Object?> j) => MatchRecord(
    at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime(2026),
    result: MatchResult(
      players: j['players'] as int? ?? 2,
      placement: j['placement'] as int? ?? 2,
      captures: j['captures'] as int? ?? 0,
      piecesHome: j['home'] as int? ?? 0,
      resigned: j['resigned'] as bool? ?? false,
      online: j['online'] as bool? ?? false,
    ),
    xp: j['xp'] as int? ?? 0,
  );
}

/// Progresso e estatísticas da pessoa no aparelho.
class PlayerProgress {
  const PlayerProgress({
    this.xp = 0,
    this.games = 0,
    this.wins = 0,
    this.resigns = 0,
    this.captures = 0,
    this.piecesHome = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.modes = const {},
    this.history = const [],
    this.tutorialDone = false,
  });

  /// Quantas partidas o histórico guarda.
  static const historyLimit = 200;

  final int xp;
  final int games;
  final int wins;
  final int resigns;
  final int captures;
  final int piecesHome;

  /// Vitórias seguidas agora e a maior sequência.
  final int streak;
  final int bestStreak;

  /// Totais por número de adversários (1, 2 ou 3 máquinas).
  final Map<int, ModeStats> modes;

  /// Partidas mais recentes por último.
  final List<MatchRecord> history;

  /// Já terminou o tutorial completo.
  final bool tutorialDone;

  int get losses => games - wins;
  double get winRate => games == 0 ? 0 : wins / games;
  LevelProgress get level => LevelProgress.of(xp);

  PlayerProgress _with(MatchResult r, MatchScore score, DateTime at) {
    final opponents = r.players - 1;
    final streakNow = r.won ? streak + 1 : 0;
    return PlayerProgress(
      xp: xp + score.total,
      games: games + 1,
      wins: wins + (r.won ? 1 : 0),
      resigns: resigns + (r.resigned ? 1 : 0),
      captures: captures + r.captures,
      piecesHome: piecesHome + r.piecesHome,
      streak: streakNow,
      bestStreak: math.max(bestStreak, streakNow),
      modes: {
        ...modes,
        opponents: (modes[opponents] ?? const ModeStats()).add(won: r.won),
      },
      history: [
        ...history.skip(math.max(0, history.length - historyLimit + 1)),
        MatchRecord(at: at, result: r, xp: score.total),
      ],
      tutorialDone: tutorialDone,
    );
  }

  PlayerProgress _withTutorial() => PlayerProgress(
    xp: xp,
    games: games,
    wins: wins,
    resigns: resigns,
    captures: captures,
    piecesHome: piecesHome,
    streak: streak,
    bestStreak: bestStreak,
    modes: modes,
    history: history,
    tutorialDone: true,
  );

  Map<String, Object?> toJson() => {
    'version': 1,
    'xp': xp,
    'games': games,
    'wins': wins,
    'resigns': resigns,
    'captures': captures,
    'home': piecesHome,
    'streak': streak,
    'bestStreak': bestStreak,
    'modes': {for (final e in modes.entries) '${e.key}': e.value.toJson()},
    'history': [for (final m in history) m.toJson()],
    if (tutorialDone) 'tutorial': true,
  };

  factory PlayerProgress.fromJson(Map<String, Object?> j) => PlayerProgress(
    xp: j['xp'] as int? ?? 0,
    games: j['games'] as int? ?? 0,
    wins: j['wins'] as int? ?? 0,
    resigns: j['resigns'] as int? ?? 0,
    captures: j['captures'] as int? ?? 0,
    piecesHome: j['home'] as int? ?? 0,
    streak: j['streak'] as int? ?? 0,
    bestStreak: j['bestStreak'] as int? ?? 0,
    modes: {
      for (final e in (j['modes'] as Map? ?? {}).entries)
        int.parse(e.key as String): ModeStats.fromJson(
          (e.value as Map).cast<String, Object?>(),
        ),
    },
    history: [
      for (final m in j['history'] as List? ?? const [])
        MatchRecord.fromJson((m as Map).cast<String, Object?>()),
    ],
    tutorialDone: j['tutorial'] as bool? ?? false,
  );
}

/// O resultado de registrar uma partida: os pontos e o nível antes e depois.
class MatchOutcome {
  const MatchOutcome({
    required this.score,
    required this.before,
    required this.after,
    required this.streak,
  });

  final MatchScore score;
  final LevelProgress before;
  final LevelProgress after;

  /// Vitórias seguidas depois desta partida.
  final int streak;

  bool get leveledUp => after.index > before.index;
  bool get gainedStar => !leveledUp && after.stars > before.stars;
}

/// Guarda o progresso no aparelho.
class ProgressStore {
  ProgressStore(this._store) : _progress = _load(_store);

  static const _key = 'ludo.progress';
  final KeyValueStore _store;
  PlayerProgress _progress;

  PlayerProgress get progress => _progress;

  /// Avisa que a pessoa terminou uma partida ou o tutorial.
  void Function()? onChanged;

  static PlayerProgress _load(KeyValueStore store) {
    final raw = store.read(_key);
    if (raw == null) return const PlayerProgress();
    try {
      return PlayerProgress.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } on Object {
      return const PlayerProgress();
    }
  }

  /// Troca todo o progresso (ao restaurar um backup).
  void replace(PlayerProgress progress) {
    _progress = progress;
    _store.write(_key, jsonEncode(progress.toJson()));
  }

  /// Marca que a pessoa terminou o tutorial completo.
  void completeTutorial() {
    if (_progress.tutorialDone) return;
    replace(_progress._withTutorial());
    onChanged?.call();
  }

  /// Soma a partida ao progresso e salva.
  MatchOutcome record(MatchResult result, {DateTime? at}) {
    final before = _progress;
    final score = Scoring.score(result, streakBefore: before.streak);
    _progress = before._with(result, score, at ?? DateTime.now());
    _store.write(_key, jsonEncode(_progress.toJson()));
    onChanged?.call();
    return MatchOutcome(
      score: score,
      before: before.level,
      after: _progress.level,
      streak: _progress.streak,
    );
  }
}
