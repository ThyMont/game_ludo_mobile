import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_features.dart';
import '../engine.dart';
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
import 'customize_screen.dart';
import 'feedback.dart';
import 'fit_page.dart';
import 'fonts.dart';
import 'home_art.dart';
import 'style/style_colors.dart';
import 'tutorial_screen.dart';
import 'update_notice.dart';

/// Tela inicial: escolha do modo de jogo.
///
/// O botão grande do meio abre a seleção de jogadores do jogo local. Ao lado
/// ficam a personalização e o Online (partida rápida e salas com amigos).
/// "Continuar partida" e "Voltar à partida online" só aparecem quando há
/// uma partida guardada. Na faixa de baixo, o que é menos usado.
///
/// O [SafeArea] desconta as barras do sistema (barra de status, barra de
/// navegação por gestos ou com os 3 botões, notch). A tela nunca rola: com
/// pouca altura ou letra grande, o conteúdo encolhe até caber.
///
/// Quando o servidor diz que esta versão não vale mais, o aviso para
/// atualizar toma o lugar da tela toda, também para quem só joga local. Uma
/// partida em andamento, por cima desta tela, não é interrompida.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.features = AppFeatures.current});

  /// Funções que ainda não existem e ficam ocultas.
  final AppFeatures features;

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
    final icons = HomeLook.of(context).dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        systemNavigationBarIconBrightness: icons,
        // No iOS vale o brilho do fundo, não o dos ícones.
        statusBarBrightness: icons == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      ),
      child: Scaffold(body: HomeBackdrop(child: _HomeMenu(features))),
    );
  }
}

class _HomeMenu extends StatefulWidget {
  const _HomeMenu(this.features);

  final AppFeatures features;

  @override
  State<_HomeMenu> createState() => _HomeMenuState();
}

class _HomeMenuState extends State<_HomeMenu> {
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

  Future<void> _openStats(PlayerProgress progress) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => StatsScreen(progress: progress)),
    );
    if (mounted) setState(() {});
  }

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final s = context.s;
    final look = HomeLook.of(context);
    final saves = scope.saves;
    final saved = saves.load();
    // Abre sempre na cor preferida; da última partida, só o número de
    // máquinas.
    final last = _setup ?? saved?.setup ?? LocalGameSetup.standard;
    final preferred = scope.profile?.profile.avatar;
    final initial = preferred == null
        ? last
        : LocalGameSetup.solo(preferred, opponents: last.botCount.clamp(1, 3));
    final store = scope.store;
    final onlineSaved = store != null && OnlineClient.hasSavedSession(store);
    final progress = scope.progress?.progress;

    final play = _PlayButton(onTap: () => _openLocal(initial));
    final customize = _SideButton(
      label: s.customize,
      color: PlayerColor.red,
      icon: Icons.palette_rounded,
      onTap: () => _open(const CustomizeScreen()),
    );
    final online = _SideButton(
      label: s.online.title,
      color: PlayerColor.green,
      icon: Icons.public_rounded,
      onTap: _openOnline,
    );
    // Sem tela ainda: ficam ocultos (ver AppFeatures).
    final characters = widget.features.characters
        ? _SideButton(label: s.characters, color: PlayerColor.blue)
        : null;
    final shop = widget.features.shop
        ? _SideButton(
            label: s.shop,
            color: PlayerColor.yellow,
            icon: Icons.storefront_rounded,
          )
        : null;
    final resume = [
      if (saved != null)
        _ResumeButton(
          label: s.continueGame,
          onTap: () => _play(GameScreen(resume: saved, saves: saves)),
        ),
      if (onlineSaved)
        _ResumeButton(label: s.online.backToMatch, onTap: _openOnline),
    ];
    final notice = scope.server?.down ?? false
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 18, color: look.ink),
              const SizedBox(width: 6),
              Text(s.online.serverDown, style: TextStyle(color: look.ink)),
            ],
          )
        : null;
    final chip = progress == null
        ? null
        : _LevelChip(
            progress: progress,
            profile: scope.profile,
            onTap: () => _openStats(progress),
          );
    final dock = [
      if (progress != null)
        _DockButton(
          label: s.homeProgress,
          icon: Icons.bar_chart_rounded,
          onTap: () => _openStats(progress),
        ),
      _DockButton(
        label: s.howToPlay,
        icon: Icons.menu_book_rounded,
        onTap: () => _open(const HowToPlayScreen()),
      ),
      _DockButton(
        label: s.homeFeedback,
        tooltip: s.feedback,
        icon: Icons.mail_rounded,
        onTap: () => sendFeedback(context),
      ),
      _DockButton(
        label: s.homeSettings,
        tooltip: s.settings,
        icon: Icons.settings_rounded,
        onTap: () => showSettingsSheet(context, scope.settings),
      ),
    ];
    final version = scope.version == null
        ? null
        : Text(
            s.versionLabel(scope.version!),
            style: TextStyle(
              fontSize: 11,
              color: look.ink.withValues(alpha: 0.75),
            ),
          );

    return isLandscape(context)
        ? _wide(
            chip: chip,
            row: [?characters, customize, play, online, ?shop],
            resume: resume,
            notice: notice,
            dock: dock,
            version: version,
          )
        : _tall(
            chip: chip,
            modes: [customize, play, online],
            characters: characters,
            shop: shop,
            resume: resume,
            notice: notice,
            dock: dock,
            version: version,
          );
  }

  Widget _tall({
    required Widget? chip,
    required List<Widget> modes,
    required Widget? characters,
    required Widget? shop,
    required List<Widget> resume,
    required Widget? notice,
    required List<Widget> dock,
    required Widget? version,
  }) {
    final resumeColumn = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: resume,
    );
    return Column(
      children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: chip,
                  ),
                  Expanded(
                    child: _Fit(
                      // No tablet, os botões crescem junto com a tela.
                      maxWidth:
                          352 *
                          (MediaQuery.sizeOf(context).width / 412).clamp(
                            1.0,
                            1.6,
                          ),
                      child: SizedBox(
                        width: 352,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 16),
                            const GameWordmark(size: 68),
                            const SizedBox(height: 48),
                            _ModeRow(modes),
                            if (characters != null || shop != null) ...[
                              const SizedBox(height: 28),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  characters ??
                                      const SizedBox(width: _SideButton.width),
                                  Expanded(child: _Fit(child: resumeColumn)),
                                  shop ??
                                      const SizedBox(width: _SideButton.width),
                                ],
                              ),
                            ] else if (resume.isNotEmpty) ...[
                              const SizedBox(height: 36),
                              _Fit(child: resumeColumn),
                            ],
                            if (notice != null) ...[
                              const SizedBox(height: 16),
                              _Fit(child: notice),
                            ],
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: HomeParade.height,
                    child: HomeParade(wide: false),
                  ),
                ],
              ),
            ),
          ),
        ),
        _Dock(items: dock, version: version, tall: true),
      ],
    );
  }

  Widget _wide({
    required Widget? chip,
    required List<Widget> row,
    required List<Widget> resume,
    required Widget? notice,
    required List<Widget> dock,
    required Widget? version,
  }) {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: HomeParade.height,
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: HomeParade(wide: true),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    children: [
                      // O nome fica no meio da tela, e o perfil cabe no que
                      // sobra à esquerda.
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: chip,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: GameWordmark(size: 52),
                          ),
                          const Spacer(),
                        ],
                      ),
                      Expanded(
                        child: _Fit(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: 6),
                              _ModeRow(row, gap: 14, playSize: 108),
                              if (resume.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 14,
                                  children: resume,
                                ),
                              ],
                              if (notice != null) ...[
                                const SizedBox(height: 8),
                                notice,
                              ],
                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _Dock(items: dock, version: version, tall: false),
      ],
    );
  }
}

/// Encolhe [child] até caber no espaço que há. Com [maxWidth], também
/// aumenta até essa largura, se a altura deixar.
class _Fit extends StatelessWidget {
  const _Fit({required this.child, this.maxWidth});

  final double? maxWidth;

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: SizedBox(
      width: maxWidth,
      child: FittedBox(
        fit: maxWidth == null ? BoxFit.scaleDown : BoxFit.contain,
        child: child,
      ),
    ),
  );
}

/// Os botões do meio, com os quadrados na altura do centro do maior.
class _ModeRow extends StatelessWidget {
  const _ModeRow(this.children, {this.gap = 8, this.playSize = 136});

  final List<Widget> children;
  final double gap;
  final double playSize;

  @override
  Widget build(BuildContext context) => _PlaySize(
    size: playSize,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap,
      children: [
        for (final child in children)
          Padding(
            padding: EdgeInsets.only(
              top: child is _PlayButton
                  ? 0
                  : (playSize * _PlayButton.aspect - _SideButton.box) / 2,
            ),
            child: child,
          ),
      ],
    ),
  );
}

class _PlaySize extends InheritedWidget {
  const _PlaySize({required this.size, required super.child});

  final double size;

  @override
  bool updateShouldNotify(_PlaySize old) => old.size != size;
}

/// O botão grande do jogo local.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onTap});

  final VoidCallback onTap;

  static const aspect = 208 / 200;

  @override
  Widget build(BuildContext context) {
    final size = context.dependOnInheritedWidgetOfExactType<_PlaySize>()!.size;
    final label = context.s.localGame;
    return HomeTap(
      label: label,
      radius: size * 0.27,
      onTap: onTap,
      child: SizedBox(
        width: size + 16,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.27),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4D000000),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: CustomPaint(
                size: Size(size, size * aspect),
                painter: PlayBoardPainter(
                  frame: mascotDisc(context),
                  colors: [
                    for (final c in const [
                      PlayerColor.green,
                      PlayerColor.yellow,
                      PlayerColor.red,
                      PlayerColor.blue,
                    ])
                      context.playerColor(c),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _HomeLabel(label, size: 19),
          ],
        ),
      ),
    );
  }
}

/// Botão quadrado ao lado do principal. Sem [icon], o dos personagens; sem
/// [onTap], desligado.
class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.color,
    this.icon,
    this.onTap,
  });

  final String label;
  final PlayerColor color;
  final IconData? icon;
  final VoidCallback? onTap;

  static const box = 64.0;
  static const width = 92.0;

  @override
  Widget build(BuildContext context) {
    final ink = context.onPlayerColor(color);
    return HomeTap(
      label: label,
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: box,
              height: box,
              padding: const EdgeInsets.only(bottom: 5),
              alignment: Alignment.center,
              decoration: homeButtonBox(
                context.playerColor(color),
                radius: 20,
                rim: mascotDisc(context),
              ),
              child: icon == null
                  ? CharacterIcon(size: 32, color: ink)
                  : Icon(icon, size: 32, color: ink),
            ),
            const SizedBox(height: 7),
            _HomeLabel(label, size: 14),
          ],
        ),
      ),
    );
  }
}

/// Nome embaixo de um botão, numa linha só.
class _HomeLabel extends StatelessWidget {
  const _HomeLabel(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontFamily: AppFonts.title,
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: HomeLook.of(context).ink,
      ),
    ),
  );
}

/// Volta a uma partida guardada.
class _ResumeButton extends StatelessWidget {
  const _ResumeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Escuro em todos os temas: o branco some no amarelo da Madeira.
    const ink = Color(0xFF1B1F2A);
    return HomeTap(
      label: label,
      radius: 24,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.fromLTRB(14, 4, 20, 8),
        decoration: homeButtonBox(
          context.playerColor(PlayerColor.yellow),
          radius: 24,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_arrow_rounded, size: 26, color: ink),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A faixa de baixo, que continua por trás da barra de navegação.
class _Dock extends StatelessWidget {
  const _Dock({required this.items, required this.version, required this.tall});

  final List<Widget> items;
  final Widget? version;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final look = HomeLook.of(context);
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 92),
              child: item,
            ),
          ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.panel,
        border: Border(top: BorderSide(color: look.line, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: tall
              ? const EdgeInsets.fromLTRB(12, 14, 12, 10)
              : const EdgeInsets.fromLTRB(12, 7, 12, 7),
          child: tall
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    row,
                    if (version case final version?) ...[
                      const SizedBox(height: 8),
                      version,
                    ],
                  ],
                )
              : Row(
                  children: [
                    const Expanded(child: SizedBox()),
                    Expanded(flex: 4, child: row),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: version == null ? null : _Fit(child: version!),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final String? tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = HomeLook.of(context);
    return HomeTap(
      label: tooltip ?? label,
      tooltip: tooltip ?? label,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: 84,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: look.ink.withValues(alpha: 0.12),
                  border: Border.all(
                    color: look.ink.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Icon(icon, size: 24, color: look.ink),
              ),
              const SizedBox(height: 4),
              _HomeLabel(label, size: 13),
            ],
          ),
        ),
      ),
    );
  }
}

/// Perfil e nível atual, no canto; um toque abre as estatísticas.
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
    final look = HomeLook.of(context);
    final level = progress.level;
    final s = context.s;
    final name = s.levelName(level.index);
    return HomeTap(
      label:
          '${me == null ? '' : '${displayName(s, me)}. '}'
          '${s.levelSummary(name, level.stars, LevelProgress.maxStars, level.xp)} '
          '${s.seeProgress}',
      radius: 26,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: EdgeInsets.fromLTRB(me == null ? 16 : 5, 4, 16, 4),
        decoration: BoxDecoration(
          color: look.panel,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: look.line.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (me != null) ...[
              ProfileAvatar(color: me.avatar, size: 38),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (me != null)
                    Text(
                      displayName(s, me),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: look.ink,
                      ),
                    ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: look.ink,
                          ),
                        ),
                        const SizedBox(width: 5),
                        LevelStars(
                          stars: level.stars,
                          color: look.gold,
                          empty: look.ink.withValues(alpha: 0.6),
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
