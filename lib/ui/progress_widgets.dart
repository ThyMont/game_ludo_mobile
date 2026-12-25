import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../progress/progress.dart';
import 'fonts.dart';

/// Três estrelas do nível: cheias as conquistadas.
class LevelStars extends StatelessWidget {
  const LevelStars({
    super.key,
    required this.stars,
    required this.color,
    required this.empty,
    this.size = 18,
  });

  final int stars;
  final Color color;
  final Color empty;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < LevelProgress.maxStars; i++)
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i < stars ? color : empty,
          ),
      ],
    ),
  );
}

/// Nome do nível, estrelas e a barra até o próximo marco. Com [from], a
/// barra enche a partir desse ponto (fim de partida).
class LevelBar extends StatelessWidget {
  const LevelBar({
    super.key,
    required this.level,
    required this.color,
    required this.ink,
    required this.muted,
    required this.track,
    this.from,
  });

  final LevelProgress level;
  final Color color;
  final Color ink;
  final Color muted;
  final Color track;

  /// Onde a barra começa a animação (0 a 1), ou null para não animar.
  final double? from;

  @override
  Widget build(BuildContext context) {
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final s = context.s;
    final name = s.levelName(level.index);
    final next = level.isMax
        ? s.maxLevel
        : level.nextIsLevel
        ? s.xpToLevel(level.remaining, s.levelName(level.index + 1))
        : s.xpToStar(level.remaining);
    return Semantics(
      label:
          '${s.levelSummary(name, level.stars, LevelProgress.maxStars, level.xp)} '
          '$next',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      LevelStars(
                        stars: level.stars,
                        color: color,
                        empty: muted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${level.xp} XP',
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: calm ? level.fraction : (from ?? level.fraction),
                  end: level.fraction,
                ),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 10,
                  color: color,
                  backgroundColor: track,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(next, style: TextStyle(fontSize: 12, color: muted)),
          ],
        ),
      ),
    );
  }
}

/// Pontos ganhos na partida e a barra de nível, para a tela de fim.
class MatchXpPanel extends StatelessWidget {
  const MatchXpPanel({
    super.key,
    required this.outcome,
    required this.color,
    required this.ink,
    required this.muted,
    required this.track,
  });

  final MatchOutcome outcome;
  final Color color;
  final Color ink;
  final Color muted;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final t = context.s;
    final s = outcome.score;
    final parts = [
      if (s.placement > 0) t.placementXp(s.placement),
      if (s.captures > 0) t.capturesXp(s.captures),
      if (s.piecesHome > 0) t.piecesHomeXp(s.piecesHome),
      if (s.streak > 0) t.streakXp(outcome.streak, s.streak),
    ];
    final before = outcome.before;
    final after = outcome.after;
    // A barra enche a partir de onde estava, se continua no mesmo marco.
    final sameMark = before.index == after.index && before.stars == after.stars;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '+${s.total} XP',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppFonts.title,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        if (parts.isNotEmpty)
          Text(
            parts.join('  ·  '),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: muted),
          ),
        if (outcome.leveledUp || outcome.gainedStar) ...[
          const SizedBox(height: 8),
          Text(
            outcome.leveledUp
                ? t.newLevel(t.levelName(after.index))
                : t.newStar(t.levelName(after.index)),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
        const SizedBox(height: 10),
        LevelBar(
          level: after,
          from: sameMark ? before.fraction : 0,
          color: color,
          ink: ink,
          muted: muted,
          track: track,
        ),
      ],
    );
  }
}
