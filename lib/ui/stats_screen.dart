import 'package:material_ui/material_ui.dart';

import '../progress/progress.dart';
import 'colors.dart';
import 'progress_widgets.dart';
import 'style/style_backdrop.dart';

/// Nível atual e estatísticas das partidas contra a máquina.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.progress});

  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = Theme.of(context).colorScheme.primary;
    final p = progress;
    final level = p.level;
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
                    const Text(
                      'Seu progresso',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Card(
                            child: LevelBar(
                              level: level,
                              color: accent,
                              ink: palette.ink,
                              muted: palette.mutedInk,
                              track: palette.gridLine,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _Card(
                            child: Wrap(
                              runSpacing: 14,
                              children: [
                                _Stat('Partidas', '${p.games}'),
                                _Stat('Vitórias', '${p.wins}'),
                                _Stat(
                                  'Aproveitamento',
                                  '${(p.winRate * 100).round()}%',
                                ),
                                _Stat('Sequência atual', '${p.streak}'),
                                _Stat('Melhor sequência', '${p.bestStreak}'),
                                _Stat('Capturas', '${p.captures}'),
                                _Stat('Peças no centro', '${p.piecesHome}'),
                                _Stat('Desistências', '${p.resigns}'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _Title('Por partida'),
                                for (final n in [1, 2, 3])
                                  _ModeRow(
                                    label: n == 1
                                        ? 'Contra 1 máquina'
                                        : 'Contra $n máquinas',
                                    stats: p.modes[n] ?? const ModeStats(),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _Title('Como ganhar XP'),
                                const _Rule(
                                  '1º lugar: 100 · 2º: 50 · 3º: 25 '
                                  '(o último não pontua)',
                                ),
                                const _Rule(
                                  'Vitória contra 1 máquina: '
                                  '${Scoring.duelWin}',
                                ),
                                const _Rule(
                                  'Cada captura: +${Scoring.perCapture} · '
                                  'cada peça no centro: '
                                  '+${Scoring.perPieceHome}',
                                ),
                                const _Rule(
                                  'Vitórias seguidas: +10% cada, até +50%',
                                ),
                                const _Rule('Desistir conta como derrota'),
                                const SizedBox(height: 8),
                                _Title('Níveis'),
                                for (final l in LevelProgress.levels)
                                  _Rule('${l.name}: ${l.xp} XP'),
                              ],
                            ),
                          ),
                        ],
                      ),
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

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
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
        ? 'nenhuma ainda'
        : '${stats.wins} de ${stats.games}  ·  '
              '${(stats.wins / stats.games * 100).round()}%';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: palette.ink)),
          ),
          Text(summary, style: TextStyle(color: palette.mutedInk)),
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
