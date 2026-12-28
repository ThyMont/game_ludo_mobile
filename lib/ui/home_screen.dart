import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../game/game_setup.dart';
import 'app_scope.dart';
import 'brand/logo.dart';
import 'game_screen.dart';
import 'online_screen.dart';
import '../online/invites.dart';
import '../online/online_client.dart';
import '../online/online_strings.dart';
import 'local_setup_sheet.dart';
import 'settings_sheet.dart';
import 'stats_screen.dart';
import 'profile_widgets.dart';
import 'progress_widgets.dart';
import '../progress/profile.dart';
import '../progress/progress.dart';
import 'colors.dart';
import 'characters_screen.dart';
import 'customize_screen.dart';
import 'fit_page.dart';
import 'style/style_backdrop.dart';
import 'tutorial_screen.dart';
import 'update_notice.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// "Continuar partida" aparece quando há uma partida salva. "Jogo local" abre
/// a seleção de jogadores; "Online" abre a partida rápida e as salas com
/// amigos (ou volta à partida online em andamento). No canto, as
/// configurações.
///
/// O [SafeArea] desconta as barras do sistema (barra de status, barra de
/// navegação por gestos ou com os 3 botões, notch). Deitada, a tela mostra o
/// jogo de um lado e os botões do outro, sem rolar.
///
/// Quando o servidor diz que esta versão não vale mais, o aviso para
/// atualizar toma o lugar da tela toda, também para quem só joga local. Uma
/// partida em andamento, por cima desta tela, não é interrompida.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final server = AppScope.of(context).server;
    if (server == null) return _home(context);
    return ListenableBuilder(
      listenable: server,
      builder: (context, _) =>
          server.updateRequired ? const UpdateRequiredScreen() : _home(context),
    );
  }

  Widget _home(BuildContext context) {
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: Stack(
            children: [
              if (isLandscape(context))
                FitPage(
                  minWidth: 640,
                  maxWidth: 820,
                  padding: const EdgeInsets.fromLTRB(56, 12, 56, 12),
                  child: _MenuDeModos(),
                )
              else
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
              Positioned(
                top: 4,
                left: 4,
                child: IconButton(
                  tooltip: context.s.howToPlay,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HowToPlayScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.help_outline),
                ),
              ),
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
  /// Última configuração usada, para lembrar o número de máquinas.
  LocalGameSetup? _setup;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final invites = AppScope.of(context).invites;
    if (invites != _invites) {
      _invites?.removeListener(_onInvite);
      _invites = invites?..addListener(_onInvite);
      // Convite que abriu o app: espera a tela aparecer.
      WidgetsBinding.instance.addPostFrameCallback((_) => _onInvite());
    }
  }

  Invites? _invites;
  bool _online = false;

  /// Chegou um convite: vai direto para o Online, de onde a pessoa estiver
  /// (a partida local fica salva). Já no Online, a própria tela cuida dele.
  void _onInvite() {
    if (!mounted || _online || _invites?.code == null) return;
    final home = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == home);
    unawaited(_showOnline());
  }

  @override
  void dispose() {
    _invites?.removeListener(_onInvite);
    super.dispose();
  }

  Future<void> _play(GameScreen screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    // Ao voltar, a partida salva pode ter mudado (ou acabado).
    if (mounted) setState(() {});
  }

  Future<void> _openLocal(LocalGameSetup initial) async {
    await offerTutorial(context);
    if (!mounted) return;
    final setup = await showLocalSetupSheet(context, initial: initial);
    if (setup == null || !mounted) return;
    setState(() => _setup = setup);
    final saves = AppScope.of(context).saves;
    await _play(GameScreen(setup: setup, saves: saves));
  }

  Future<void> _openOnline() async {
    await offerTutorial(context);
    if (!mounted) return;
    await _showOnline();
  }

  Future<void> _showOnline() async {
    _online = true;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const OnlineScreen()));
    _online = false;
    if (!mounted) return;
    setState(() {});
    unawaited(AppScope.peek(context)?.server?.check());
  }

  @override
  Widget build(BuildContext context) {
    final saves = AppScope.of(context).saves;
    final saved = saves.load();
    // Abre sempre na cor preferida; da última partida, só o número de
    // máquinas.
    final last = _setup ?? saved?.setup ?? LocalGameSetup.standard;
    final preferred = AppScope.of(context).profile?.profile.avatar;
    final initial = preferred == null
        ? last
        : LocalGameSetup.solo(preferred, opponents: last.botCount.clamp(1, 3));
    final store = AppScope.of(context).store;
    final onlineSaved = store != null && OnlineClient.hasSavedSession(store);
    final brand = Column(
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
      ],
    );
    final modes = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          child: OutlinedButton.icon(
            onPressed: _openOnline,
            icon: Icon(onlineSaved ? Icons.play_arrow : Icons.public),
            label: Text(
              onlineSaved
                  ? context.s.online.backToMatch
                  : context.s.online.title,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SmallButton(
                icon: Icons.palette_outlined,
                label: context.s.customize,
                screen: const CustomizeScreen(),
              ),
            ),
            if (AppScope.of(context).profile != null)
              Expanded(
                child: _SmallButton(
                  icon: Icons.emoji_people,
                  label: context.s.characters,
                  screen: const CharactersScreen(),
                ),
              ),
          ],
        ),
        if (AppScope.of(context).server?.down ?? false) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off, size: 18, color: context.palette.mutedInk),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.s.online.serverDown,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.palette.mutedInk),
                ),
              ),
            ],
          ),
        ],
        if (AppScope.of(context).version case final version?) ...[
          const SizedBox(height: 12),
          Text(
            context.s.versionLabel(version),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: context.palette.mutedInk),
          ),
        ],
      ],
    );
    if (isLandscape(context)) {
      return SideBySide(
        [brand, modes],
        gap: 40,
        align: CrossAxisAlignment.center,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [brand, const SizedBox(height: 22), modes],
    );
  }
}

/// Botão discreto que abre [screen].
class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.icon,
    required this.label,
    required this.screen,
  });

  final IconData icon;
  final String label;
  final Widget screen;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: TextButton.icon(
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => screen)),
      icon: Icon(icon),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    ),
  );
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
                        flex: 3,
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
                    // Nível comprido com letra grande encolhe em vez de
                    // estourar a linha.
                    Flexible(
                      flex: 2,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                          ),
                        ),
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
