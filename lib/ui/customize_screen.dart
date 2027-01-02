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
import 'fonts.dart';
import 'still_paint.dart';
import 'style/board_style.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';

/// Personalizar: em cima, o tema em tamanho grande; embaixo, claro ou
/// escuro e a lista.
/// Tocar num tema mostra a prévia; o botão da prévia passa a usá-lo.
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
      body: StyleBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) {
              final shown = _peek ?? settings.boardStyle;
              final preview = _ThemePreview(
                id: shown,
                inUse: shown == settings.boardStyle,
                locked: !settings.canUse(shown),
                onUse: () => _use(settings, shown),
              );
              final list = _ThemeList(
                settings: settings,
                shown: shown,
                onTap: (id) => setState(() => _peek = id),
              );
              return Column(
                children: [
                  // Deitada, claro e escuro ficam na barra do título, e os
                  // temas ganham a altura.
                  _Header(
                    title: context.s.customize,
                    trailing: isLandscape(context)
                        ? _ModePicker(settings: settings)
                        : null,
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => c.maxWidth > c.maxHeight * 1.15
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      4,
                                      8,
                                      16,
                                    ),
                                    child: preview,
                                  ),
                                ),
                                Expanded(
                                  child: FitPage(
                                    padding: const EdgeInsets.fromLTRB(
                                      8,
                                      4,
                                      16,
                                      16,
                                    ),
                                    child: list,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    12,
                                  ),
                                  child: SizedBox(
                                    height: (c.maxHeight * 0.44).clamp(
                                      200,
                                      400,
                                    ),
                                    child: preview,
                                  ),
                                ),
                                Expanded(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      20,
                                    ),
                                    child: list,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppFonts.title,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: context.s.back,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.chevron_left),
            ),
          ),
          if (trailing case final trailing?)
            Positioned.fill(
              right: 12,
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.38,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: trailing,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Moldura da prévia, com a faixa de nome embaixo.
class _PreviewFrame extends StatelessWidget {
  const _PreviewFrame({
    required this.scene,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final Widget scene;
  final String title;
  final String subtitle;
  final Widget status;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.gridLine),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: scene),
            Container(
              color: palette.surface,
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              child: LayoutBuilder(
                builder: (context, c) => Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppFonts.title,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Com letra grande, a situação encolhe em vez de espremer
                    // o nome.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth * 0.42),
                      child: FittedBox(fit: BoxFit.scaleDown, child: status),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fg = palette.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: palette.baseSlot,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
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

class _ThemePreview extends StatefulWidget {
  const _ThemePreview({
    required this.id,
    required this.inUse,
    required this.locked,
    required this.onUse,
  });

  final BoardStyleId id;
  final bool inUse;
  final bool locked;
  final VoidCallback onUse;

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
    final app = AppScope.of(context);
    final palette = context.palette;
    final id = widget.id;
    return _PreviewFrame(
      title: context.s.styleLabel(id),
      subtitle: context.s.styleAbout(id),
      status: widget.inUse
          ? _Status(Icons.check, context.s.inUse)
          : !widget.locked
          ? FilledButton(
              onPressed: widget.onUse,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(88, 44),
              ),
              child: Text(context.s.useTheme),
            )
          : _Status(Icons.lock_outline, context.s.comingSoon),
      scene: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: AppScope(
          key: ValueKey(id),
          settings: _settings,
          saves: app.saves,
          sounds: app.sounds,
          child: BoardStyleScope(
            settings: _settings,
            child: ColoredBox(
              color: palette.background,
              child: StyleBackdrop(
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      child: BoardView(
                        state: _scene,
                        selectableMoves: const [],
                        onPick: (_) {},
                        isometric: isLandscape(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeList extends StatelessWidget {
  const _ThemeList({
    required this.settings,
    required this.shown,
    required this.onTap,
  });

  final AppSettings settings;
  final BoardStyleId shown;
  final ValueChanged<BoardStyleId> onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    const all = BoardStyleId.values;
    // Deitada, os três temas de cada grupo cabem numa linha.
    final wide = isLandscape(context);
    Widget grid(Iterable<BoardStyleId> ids) => _Grid(columns: wide ? 3 : 2, [
      for (final id in ids)
        _ThemeTile(
          id: id,
          inUse: id == settings.boardStyle,
          locked: !settings.canUse(id),
          shown: id == shown,
          stacked: wide,
          onTap: () => onTap(id),
        ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!wide) ...[
          _ModePicker(settings: settings),
          const SizedBox(height: 14),
        ],
        grid(all.where((id) => !id.special)),
        const SizedBox(height: 16),
        _SectionNote(
          title: s.specialThemes,
          note: settings.phase == ReleasePhase.beta
              ? s.specialThemesBeta
              : settings.isTester
              ? s.specialThemesTester
              : s.specialThemesLocked,
        ),
        const SizedBox(height: 8),
        grid(all.where((id) => id.special)),
      ],
    );
  }
}

/// Claro, escuro ou como o celular estiver. A prévia muda na hora.
class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Semantics(
      container: true,
      label: s.theme,
      child: SegmentedButton<ThemeMode>(
        style: SegmentedButton.styleFrom(
          backgroundColor: context.palette.surface.withValues(alpha: 0.92),
        ),
        segments: [
          for (final mode in ThemeMode.values)
            ButtonSegment(
              value: mode,
              icon: Icon(mode.icon),
              label: Text(
                s.themeLabel(mode),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        selected: {settings.themeMode},
        showSelectedIcon: false,
        onSelectionChanged: (s) => settings.themeMode = s.first,
      ),
    );
  }
}

class _SectionNote extends StatelessWidget {
  const _SectionNote({required this.title, required this.note});

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 20, color: palette.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  note,
                  style: TextStyle(fontSize: 13, color: palette.mutedInk),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid(this.children, {required this.columns});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = i; k < i + columns; k++) ...[
                  if (k > i) const SizedBox(width: 10),
                  Expanded(
                    child: k < children.length ? children[k] : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Item da lista: miniatura, nome e situação.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.thumb,
    required this.label,
    required this.status,
    required this.selected,
    required this.outlined,
    this.locked = false,
    this.stacked = false,
    this.onTap,
  });

  /// Miniatura em cima do nome, em vez de ao lado.
  final bool stacked;

  final Widget thumb;
  final String label;
  final String status;
  final bool selected;

  /// Está na prévia (o em uso também está, menos quando se espia outro).
  final bool outlined;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final picture = SizedBox.square(
      dimension: 60,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(opacity: locked ? 0.55 : 1, child: thumb),
          if (locked)
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xD91B1F2A),
                ),
                child: Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.lock, size: 18, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
    final texts = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          status,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : null,
            color: palette.mutedInk,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $status',
      excludeSemantics: true,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: outlined ? palette.accent : palette.gridLine,
            width: outlined ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: stacked
                ? Column(children: [picture, const SizedBox(height: 6), texts])
                : Row(
                    children: [
                      picture,
                      const SizedBox(width: 10),
                      Expanded(child: texts),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.id,
    required this.inUse,
    required this.shown,
    required this.locked,
    required this.stacked,
    required this.onTap,
  });

  final BoardStyleId id;
  final bool stacked;
  final bool inUse;
  final bool shown;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return _Tile(
      label: s.styleLabel(id),
      status: inUse
          ? s.inUse
          : locked
          ? s.comingSoon
          : id.special
          ? s.specialTheme
          : s.freeTheme,
      selected: inUse,
      outlined: shown,
      locked: locked,
      stacked: stacked,
      onTap: onTap,
      thumb: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: RepaintBoundary(
          child: StillPaint(
            painter: BoardPainter(boardStyleFor(id), context.palette),
          ),
        ),
      ),
    );
  }
}
