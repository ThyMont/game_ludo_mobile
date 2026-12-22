import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/strings.dart';
import '../storage/key_value_store.dart';
import 'app_scope.dart';
import 'app_settings.dart';
import 'board_painter.dart';
import 'board_view.dart';
import 'colors.dart';
import 'dice_view.dart';
import 'fonts.dart';
import 'style/board_style.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';

/// O que dá para personalizar. Cada categoria vira uma aba; com uma só, as
/// abas nem aparecem.
enum CustomizeCategory {
  themes('Temas', Icons.palette_outlined),
  dice('Dados', Icons.casino_outlined);

  const CustomizeCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Protótipo: mostra como ficam as abas quando houver dados.
final showDiceTab = ValueNotifier(false);

String _about(BoardStyleId id) => switch (id) {
  BoardStyleId.classic => 'O ludo de sempre, com relevo',
  BoardStyleId.wood => 'Tabuleiro entalhado e pegadas pelo caminho',
  BoardStyleId.neon => 'Luzes que deixam rastro no escuro',
  BoardStyleId.candy => 'Confeitos por onde a peça passa',
  BoardStyleId.elements => 'Fogo, terra, ar e água',
  BoardStyleId.dogs => 'Cada cor é um cachorro',
};

/// Personalizar: em cima, o tema em tamanho grande; embaixo, a lista.
/// Tocar num tema mostra a prévia; o botão da prévia passa a usá-lo.
class CustomizeScreen extends StatefulWidget {
  const CustomizeScreen({super.key});

  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen> {
  var _category = CustomizeCategory.themes;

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
            listenable: Listenable.merge([settings, showDiceTab]),
            builder: (context, _) {
              final categories = [
                CustomizeCategory.themes,
                if (showDiceTab.value) CustomizeCategory.dice,
              ];
              final category = categories.contains(_category)
                  ? _category
                  : CustomizeCategory.themes;
              final shown = _peek ?? settings.boardStyle;
              final themes = category == CustomizeCategory.themes;
              final preview = themes
                  ? _ThemePreview(
                      id: shown,
                      inUse: shown == settings.boardStyle,
                      onUse: () => _use(settings, shown),
                    )
                  : const _DicePreview();
              final list = themes
                  ? _ThemeList(
                      inUse: settings.boardStyle,
                      shown: shown,
                      onTap: (id) => setState(() => _peek = id),
                    )
                  : const _DiceList();
              return Column(
                children: [
                  _Header(title: 'Personalizar'),
                  if (categories.length > 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: SegmentedButton<CustomizeCategory>(
                        segments: [
                          for (final c in categories)
                            ButtonSegment(
                              value: c,
                              icon: Icon(c.icon),
                              label: Text(c.label),
                            ),
                        ],
                        selected: {category},
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          backgroundColor: context.palette.surface,
                        ),
                        onSelectionChanged: (v) =>
                            setState(() => _category = v.first),
                      ),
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
                                  child: SingleChildScrollView(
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
  const _Header({required this.title});

  final String title;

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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: AppFonts.title,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: palette.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  status,
                ],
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
    required this.onUse,
  });

  final BoardStyleId id;
  final bool inUse;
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
      subtitle: _about(id),
      status: widget.inUse
          ? _Status(Icons.check, context.s.inUse)
          : id.available
          ? FilledButton(
              onPressed: widget.onUse,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(88, 44),
              ),
              child: const Text('Usar'),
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
                        tilt: 0.62,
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
    required this.inUse,
    required this.shown,
    required this.onTap,
  });

  final BoardStyleId inUse;
  final BoardStyleId shown;
  final ValueChanged<BoardStyleId> onTap;

  @override
  Widget build(BuildContext context) {
    final beta = releasePhase.value == ReleasePhase.beta;
    final listed = BoardStyleId.values.where((id) => id.listed);
    Widget grid(Iterable<BoardStyleId> ids) => _TwoColumns([
      for (final id in ids)
        _ThemeTile(
          id: id,
          inUse: id == inUse,
          shown: id == shown,
          onTap: () => onTap(id),
        ),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        grid(listed.where((id) => !id.special)),
        const SizedBox(height: 16),
        _SectionNote(
          title: 'Temas especiais',
          note: beta
              ? 'Um presente para quem testa o jogo: são seus, mesmo depois do lançamento.'
              : 'Estão quase chegando. Toque para dar uma espiada.',
        ),
        const SizedBox(height: 8),
        grid(listed.where((id) => id.special)),
      ],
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

class _TwoColumns extends StatelessWidget {
  const _TwoColumns(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: children[i]),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < children.length
                      ? children[i + 1]
                      : const SizedBox(),
                ),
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
    this.onTap,
  });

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
            child: Row(
              children: [
                SizedBox.square(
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
                              child: Icon(
                                Icons.lock,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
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
                  ),
                ),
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
    required this.onTap,
  });

  final BoardStyleId id;
  final bool inUse;
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return _Tile(
      label: s.styleLabel(id),
      status: inUse
          ? s.inUse
          : id.locked
          ? s.comingSoon
          : id.special
          ? 'Especial'
          : 'Grátis',
      selected: inUse,
      outlined: shown,
      locked: id.locked,
      onTap: onTap,
      thumb: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: BoardPainter(boardStyleFor(id), context.palette),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Só no protótipo: como a aba de dados se encaixaria.

class _DicePreview extends StatelessWidget {
  const _DicePreview();

  @override
  Widget build(BuildContext context) {
    return _PreviewFrame(
      title: 'Dado do tema',
      subtitle: 'Acompanha as cores do tema em uso',
      status: _Status(Icons.check, context.s.inUse),
      scene: ColoredBox(
        color: context.palette.background,
        child: StyleBackdrop(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  for (final (i, c) in PlayerColor.values.indexed)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: DiceView(value: i + 3, color: c, size: 62),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiceList extends StatelessWidget {
  const _DiceList();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return _TwoColumns([
      _Tile(
        thumb: const Center(
          child: DiceView(value: 5, color: PlayerColor.yellow, size: 46),
        ),
        label: 'Do tema',
        status: s.inUse,
        selected: true,
        outlined: true,
      ),
      _Tile(
        thumb: const Center(child: DiceView(value: 6, color: null, size: 46)),
        label: 'Exemplo',
        status: s.comingSoon,
        selected: false,
        outlined: false,
        locked: true,
      ),
    ]);
  }
}
