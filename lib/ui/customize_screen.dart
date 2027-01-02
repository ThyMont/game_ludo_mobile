import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../engine.dart';
import '../l10n/strings.dart';
import '../storage/key_value_store.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'board_painter.dart';
import 'board_view.dart';
import 'colors.dart';
import 'fit_page.dart';
import 'game_panel.dart';
import 'home_art.dart';
import 'still_paint.dart';
import 'style/board_style.dart';
import 'style/style_colors.dart';

/// Os temas na ordem em que aparecem: primeiro os grátis.
final _themes = [
  ...BoardStyleId.values.where((id) => !id.special),
  ...BoardStyleId.values.where((id) => id.special),
];

/// Personalizar: o tema em tamanho grande, com setas para passar de um para
/// outro, a lista de todos e claro ou escuro.
///
/// Passar os temas só mostra a prévia; o botão embaixo dela passa a usá-lo.
class CustomizeScreen extends StatefulWidget {
  const CustomizeScreen({super.key});

  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen> {
  /// Tema que a pessoa está vendo na prévia (null: mostra o em uso).
  BoardStyleId? _peek;

  void _use(AppSettings settings, BoardStyleId id) {
    settings.boardStyle = id;
    setState(() => _peek = null);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return Scaffold(
      body: HomeBackdrop(
        child: ColoredBox(
          color: panelVeil,
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => _panel(context, settings),
          ),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, AppSettings settings) {
    final wide = isLandscape(context);
    final shown = _peek ?? settings.boardStyle;
    final preview = _ThemePreview(
      id: shown,
      size: wide ? 146 : 196,
      inUse: shown == settings.boardStyle,
      locked: !settings.canUse(shown),
      onUse: () => _use(settings, shown),
      onStep: (step) => setState(
        () => _peek = _themes[(_themes.indexOf(shown) + step) % _themes.length],
      ),
    );
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        PanelGrid([
          for (final id in _themes)
            _ThemeTile(
              id: id,
              inUse: id == settings.boardStyle,
              locked: !settings.canUse(id),
              shown: id == shown,
              onTap: () => setState(() => _peek = id),
            ),
        ]),
        _SpecialNote(settings: settings),
        _ModePicker(settings: settings),
      ],
    );
    return GamePanel(
      title: context.s.customize,
      corner: PanelCorner.back,
      child: wide
          ? SideBySide(
              flex: const [5, 6],
              gap: 26,
              align: CrossAxisAlignment.center,
              [preview, list],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [preview, const PanelDivider(space: 10), list],
            ),
    );
  }
}

/// Preferências só para a prévia: valem o tema mostrado, mesmo fechado.
class _PreviewSettings extends AppSettings {
  _PreviewSettings(this._id) : super(MemoryStore());

  final BoardStyleId _id;

  @override
  BoardStyleId get boardStyle => _id;
}

/// Uma partida no meio, para as peças aparecerem em jogo.
final _scene = GameState(
  players: PlayerColor.values,
  pieces: {
    PlayerColor.red: [inBase, inBase, 4, 53],
    PlayerColor.green: [inBase, inBase, 7, 20],
    PlayerColor.yellow: [inBase, inBase, 3, 17],
    PlayerColor.blue: [inBase, inBase, 9, 52],
  },
  currentPlayerIndex: 2,
  phase: TurnPhase.awaitingRoll,
);

/// O tabuleiro do tema com uma partida no meio, entre as setas, e embaixo o
/// nome e o botão de usar. Arrastar para o lado também passa o tema.
class _ThemePreview extends StatefulWidget {
  const _ThemePreview({
    required this.id,
    required this.size,
    required this.inUse,
    required this.locked,
    required this.onUse,
    required this.onStep,
  });

  final BoardStyleId id;
  final double size;
  final bool inUse;
  final bool locked;
  final VoidCallback onUse;

  /// 1 mostra o próximo tema; -1, o anterior.
  final ValueChanged<int> onStep;

  @override
  State<_ThemePreview> createState() => _ThemePreviewState();
}

class _ThemePreviewState extends State<_ThemePreview> {
  late var _settings = _PreviewSettings(widget.id);

  @override
  void didUpdateWidget(_ThemePreview old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _settings = _PreviewSettings(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    final id = widget.id;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (drag) {
        final speed = drag.primaryVelocity ?? 0;
        if (speed.abs() > 100) widget.onStep(speed < 0 ? 1 : -1);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 12,
            children: [
              PanelRoundButton(
                tooltip: s.previousTheme,
                icon: Icons.chevron_left_rounded,
                onTap: () => widget.onStep(-1),
              ),
              _board(context),
              PanelRoundButton(
                tooltip: s.nextTheme,
                icon: Icons.chevron_right_rounded,
                onTap: () => widget.onStep(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: PanelLabel(s.styleLabel(id), size: 21, title: true),
          ),
          PanelLabel(s.styleAbout(id), size: 14, color: palette.mutedInk),
          const SizedBox(height: 8),
          _status(context),
        ],
      ),
    );
  }

  Widget _board(BuildContext context) {
    final app = AppScope.of(context);
    final palette = context.palette;
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: panelRim(context), width: 4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x590F143C),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: AppScope(
          key: ValueKey(widget.id),
          settings: _settings,
          saves: app.saves,
          sounds: app.sounds,
          child: BoardStyleScope(
            settings: _settings,
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: BoardView(
                  state: _scene,
                  selectableMoves: const [],
                  onPick: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _status(BuildContext context) {
    final s = context.s;
    final usable = !widget.inUse && !widget.locked;
    final green = PlayerColor.green;
    final ink = usable ? context.onPlayerColor(green) : panelOnTint(context);
    final box = Container(
      width: 190,
      height: 48,
      padding: EdgeInsets.fromLTRB(12, 0, 12, usable ? 5 : 0),
      decoration: usable
          ? homeButtonBox(
              context.playerColor(green),
              radius: 17,
              rim: panelRim(context),
            )
          : BoxDecoration(
              color: panelTint(context),
              borderRadius: BorderRadius.circular(17),
            ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 7,
        children: [
          if (!usable)
            Icon(
              widget.inUse ? Icons.check_rounded : Icons.lock_outline_rounded,
              size: 21,
              color: ink,
            ),
          Flexible(
            child: PanelLabel(
              widget.inUse
                  ? s.inUse
                  : usable
                  ? s.useTheme
                  : s.comingSoon,
              size: 18,
              title: true,
              color: ink,
            ),
          ),
        ],
      ),
    );
    return usable
        ? HomeTap(
            label: s.useTheme,
            radius: 17,
            onTap: widget.onUse,
            child: box,
          )
        : box;
  }
}

/// Por que os temas com estrela são diferentes.
class _SpecialNote extends StatelessWidget {
  const _SpecialNote({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 7,
      children: [
        const _Badge(Icons.star_rounded),
        Flexible(
          child: Text(
            settings.phase == ReleasePhase.beta
                ? s.specialThemesBeta
                : settings.isTester
                ? s.specialThemesTester
                : s.specialThemesLocked,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.25,
              color: context.palette.mutedInk,
            ),
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(
    this.icon, {
    this.color = const Color(0xFFFFC93C),
    this.ink = const Color(0xFF4A3200),
  });

  final IconData icon;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: panelRim(context), width: 2),
    ),
    child: Icon(icon, size: 14, color: ink),
  );
}

/// Claro, escuro ou como o celular estiver. A prévia muda na hora.
class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    return Semantics(
      container: true,
      label: s.theme,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: palette.disabledButton,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            for (final mode in ThemeMode.values)
              Expanded(child: _mode(context, mode)),
          ],
        ),
      ),
    );
  }

  Widget _mode(BuildContext context, ThemeMode mode) {
    final palette = context.palette;
    final label = context.s.themeLabel(mode);
    final on = settings.themeMode == mode;
    final ink = on ? Colors.white : palette.disabledText;
    return Semantics(
      selected: on,
      child: HomeTap(
        label: label,
        radius: 12,
        onTap: () => settings.themeMode = mode,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: on ? palette.accent : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(mode.icon, size: 20, color: ink),
              Flexible(
                child: PanelLabel(
                  label,
                  size: 14,
                  weight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Item da lista: miniatura e nome, com a situação num selo.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.id,
    required this.inUse,
    required this.shown,
    required this.locked,
    required this.onTap,
  });

  final BoardStyleId id;
  final bool inUse;

  /// Está na prévia (o em uso também está, menos quando se espia outro).
  final bool shown;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = context.palette;
    final name = s.styleLabel(id);
    final status = inUse
        ? s.inUse
        : locked
        ? s.comingSoon
        : id.special
        ? s.specialTheme
        : s.freeTheme;
    return Semantics(
      selected: inUse,
      child: HomeTap(
        label: '$name, $status',
        radius: 18,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            SizedBox(
              width: 76,
              height: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: shown ? palette.accent : panelRim(context),
                        width: 3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x400F143C),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Opacity(
                        opacity: locked ? 0.55 : 1,
                        child: RepaintBoundary(
                          child: StillPaint(
                            painter: BoardPainter(boardStyleFor(id), palette),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (locked)
                    const CircleAvatar(
                      radius: 15,
                      backgroundColor: Color(0xD91B1F2A),
                      child: Icon(Icons.lock, size: 17, color: Colors.white),
                    ),
                  if (id.special)
                    const Positioned(
                      right: 0,
                      top: 0,
                      child: _Badge(Icons.star_rounded),
                    ),
                  if (inUse)
                    const Positioned(
                      bottom: 0,
                      child: _Badge(
                        Icons.check_rounded,
                        color: Color(0xFF268350),
                        ink: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
            PanelLabel(name, size: 14, weight: FontWeight.w800),
          ],
        ),
      ),
    );
  }
}
