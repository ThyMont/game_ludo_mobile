import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../game/game_setup.dart';
import 'app_scope.dart';
import 'brand/logo.dart';
import 'game_screen.dart';
import 'local_setup_sheet.dart';
import 'settings_sheet.dart';
import 'stats_screen.dart';
import 'profile_widgets.dart';
import 'progress_widgets.dart';
import '../progress/profile.dart';
import '../progress/progress.dart';
import 'colors.dart';
import 'style/style_backdrop.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// "Continuar partida" aparece quando há uma partida salva. "Jogo local" abre
/// a seleção de jogadores; "Online" fica visível, mas desabilitado, para
/// marcar o espaço reservado na arquitetura. No canto, as configurações.
///
/// O [SafeArea] desconta as barras do sistema (barra de status, barra de
/// navegação por gestos ou com os 3 botões, notch). O scroll garante que nada
/// fique cortado em telas baixas ou no modo paisagem.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: Stack(
            children: [
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 48).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: _MenuDeModos(),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(top: 4, right: 4, child: SettingsButton()),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuDeModos extends StatefulWidget {
  @override
  State<_MenuDeModos> createState() => _MenuDeModosState();
}

class _MenuDeModosState extends State<_MenuDeModos> {
  /// Última configuração usada, para abrir a janela já como estava.
  LocalGameSetup? _setup;

  Future<void> _play(GameScreen screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    // Ao voltar, a partida salva pode ter mudado (ou acabado).
    if (mounted) setState(() {});
  }

  Future<void> _openLocal(LocalGameSetup initial) async {
    final setup = await showLocalSetupSheet(context, initial: initial);
    if (setup == null || !mounted) return;
    setState(() => _setup = setup);
    final saves = AppScope.of(context).saves;
    await _play(GameScreen(setup: setup, saves: saves));
  }

  @override
  Widget build(BuildContext context) {
    final saves = AppScope.of(context).saves;
    final saved = saves.load();
    final initial = _setup ?? saved?.setup ?? LocalGameSetup.standard;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: GameMascot(size: 130)),
        const SizedBox(height: 10),
        const GameWordmark(),
        const SizedBox(height: 18),
        if (AppScope.of(context).progress case final progress?)
          _LevelChip(
            progress: progress.progress,
            profile: AppScope.of(context).profile,
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StatsScreen(progress: progress.progress),
                ),
              );
              if (mounted) setState(() {});
            },
          ),
        const SizedBox(height: 22),
        if (saved != null) ...[
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => _play(GameScreen(resume: saved, saves: saves)),
              icon: const Icon(Icons.play_arrow),
              label: Text(context.s.continueGame),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          height: 52,
          child: saved == null
              ? FilledButton(
                  onPressed: () => _openLocal(initial),
                  child: Text(context.s.localGame),
                )
              : FilledButton.tonal(
                  onPressed: () => _openLocal(initial),
                  child: Text(context.s.localGame),
                ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: null,
            child: Text(context.s.onlineSoon),
          ),
        ),
      ],
    );
  }
}

/// Nível atual na tela inicial; um toque abre as estatísticas.
class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.progress, required this.onTap, this.profile});

  final PlayerProgress progress;
  final ProfileStore? profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final store = profile;
    if (store == null) return _build(context, null);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => _build(context, store.profile),
    );
  }

  Widget _build(BuildContext context, PlayerProfile? me) {
    final palette = context.palette;
    final level = progress.level;
    final accent = Theme.of(context).colorScheme.primary;
    final s = context.s;
    final name = s.levelName(level.index);
    return Center(
      child: Semantics(
        button: true,
        label:
            '${me == null ? '' : '${displayName(s, me)}. '}'
            '${s.levelSummary(name, level.stars, LevelProgress.maxStars, level.xp)} '
            '${s.seeProgress}',
        child: ExcludeSemantics(
          child: Material(
            color: palette.surface.withValues(alpha: 0.9),
            shape: StadiumBorder(
              side: BorderSide(color: palette.gridLine.withValues(alpha: 0.7)),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.fromLTRB(me == null ? 16 : 6, 6, 10, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (me != null) ...[
                      ProfileAvatar(color: me.avatar, size: 32),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          displayName(s, me),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: palette.ink,
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 18,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: palette.gridLine,
                      ),
                    ],
                    Text(
                      name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    LevelStars(
                      stars: level.stars,
                      color: accent,
                      empty: palette.mutedInk,
                      size: 16,
                    ),
                    if (me == null) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${level.xp} XP',
                        style: TextStyle(fontSize: 13, color: palette.mutedInk),
                      ),
                    ],
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: palette.mutedInk,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
