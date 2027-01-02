import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../progress/profile.dart';
import '../progress/progress.dart';
import 'app_scope.dart';
import 'colors.dart';
import 'fit_page.dart';
import 'play_games_card.dart';
import 'profile_widgets.dart';
import 'progress_widgets.dart';
import 'style/style_backdrop.dart';
import 'fonts.dart';
import 'style/style_colors.dart';

/// Perfil: apelido e mascote, nível atual e estatísticas das partidas.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.progress});

  final PlayerProgress progress;

  static Widget _stack(List<Widget> cards) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, card) in cards.indexed) ...[
        if (i > 0) const SizedBox(height: 12),
        card,
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.maybeOf(context);
    final playGames = scope?.playGames;
    if (playGames == null) return _page(context, progress);
    // O progresso pode chegar da nuvem com esta tela aberta.
    return ListenableBuilder(
      listenable: playGames,
      builder: (context, _) =>
          _page(context, scope?.progress?.progress ?? progress),
    );
  }

  Widget _page(BuildContext context, PlayerProgress p) {
    final palette = context.palette;
    final accent = Theme.of(context).colorScheme.primary;
    final level = p.level;
    final s = context.s;
    final header = switch (AppScope.maybeOf(context)?.profile) {
      final store? => _ProfileHeader(store: store),
      null => null,
    };
    final levelCard = _Card(
      child: LevelBar(
        level: level,
        color: accent,
        ink: palette.ink,
        muted: palette.mutedInk,
        track: palette.gridLine,
      ),
    );
    final numbers = _Card(
      child: Wrap(
        runSpacing: isLandscape(context) ? 8 : 14,
        children: [
          _Stat(s.games, '${p.games}'),
          _Stat(s.wins, '${p.wins}'),
          _Stat(s.winRate, '${(p.winRate * 100).round()}%'),
          _Stat(s.currentStreak, '${p.streak}'),
          _Stat(s.bestStreak, '${p.bestStreak}'),
          _Stat(s.captures, '${p.captures}'),
          _Stat(s.piecesHome, '${p.piecesHome}'),
          _Stat(s.resigns, '${p.resigns}'),
        ],
      ),
    );
    final wide = isLandscape(context);
    final modes = _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(s.perMode),
          for (final n in [1, 2, 3])
            _ModeRow(
              label: s.vsBots(n),
              stats: p.modes[n] ?? const ModeStats(),
            ),
        ],
      ),
    );
    final levels = [
      for (final (i, l) in LevelProgress.levels.indexed)
        '${s.levelName(i)}: ${l.xp} XP',
    ];
    final rules = _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(s.howToEarnXp),
          _Rule(s.rulePlacement),
          _Rule(s.ruleDuel(Scoring.duelWin)),
          _Rule(s.rulePerPiece(Scoring.perCapture, Scoring.perPieceHome)),
          _Rule(s.ruleStreak),
          _Rule(s.ruleResign),
          const SizedBox(height: 8),
          _Title(s.levels),
          // Deitada, os níveis seguem na mesma linha, para caber maior.
          for (final text in wide ? [levels.join(' · ')] : levels) _Rule(text),
        ],
      ),
    );
    final cloud = switch (AppScope.maybeOf(context)?.playGames) {
      final games? => PlayGamesCard(service: games),
      null => null,
    };
    final backup = _Card(child: cloud ?? const _BackupSoon());
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      s.profileTitle,
                      style: TextStyle(
                        fontFamily: AppFonts.title,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: s.back,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: wide
                    ? FitPage(
                        minWidth: 840,
                        maxWidth: 980,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: SideBySide(
                          gap: 12,
                          flex: const [6, 5, 6],
                          [
                            _stack([?header, levelCard, modes]),
                            _stack([numbers, backup]),
                            rules,
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: _stack([
                              ?header,
                              levelCard,
                              if (cloud != null) backup,
                              numbers,
                              modes,
                              rules,
                              if (cloud == null) backup,
                            ]),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Onde não há Google Play Games: o backup na nuvem ainda vai chegar.
class _BackupSoon extends StatelessWidget {
  const _BackupSoon();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    return Row(
      children: [
        Icon(Icons.cloud_outlined, color: palette.mutedInk),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${s.backupTitle} · ${s.comingSoon}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: palette.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                s.backupBody,
                style: TextStyle(fontSize: 13, color: palette.mutedInk),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: EdgeInsets.all(isLandscape(context) ? 12 : 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.gridLine.withValues(alpha: 0.6)),
      ),
      child: child,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: Semantics(
        label: '$label: $value',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: palette.ink,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 13, color: palette.mutedInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: context.palette.mutedInk,
      ),
    ),
  );
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({required this.label, required this.stats});
  final String label;
  final ModeStats stats;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final summary = stats.games == 0
        ? context.s.noneYet
        : context.s.winsOf(
            stats.wins,
            stats.games,
            (stats.wins / stats.games * 100).round(),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: palette.ink)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              summary,
              textAlign: TextAlign.end,
              style: TextStyle(color: palette.mutedInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text(
      text,
      style: TextStyle(fontSize: 14, color: context.palette.ink),
    ),
  );
}

/// Mascote, apelido e botão de editar, no topo do perfil.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.store});

  final ProfileStore store;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final profile = store.profile;
        return _Card(
          child: Row(
            children: [
              ProfileAvatar(color: profile.avatar, size: 72),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Apelido comprido encolhe, em vez de ser cortado.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        displayName(s, profile),
                        style: TextStyle(
                          fontFamily: AppFonts.title,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: context.playerColor(profile.avatar),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            s.playsAs(profile.avatar),
                            style: TextStyle(
                              fontSize: 14,
                              color: palette.mutedInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.editProfile,
                onPressed: () => showEditProfile(context, store),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        );
      },
    );
  }
}
