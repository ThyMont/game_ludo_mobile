import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/strings.dart';
import '../progress/profile.dart';
import 'app_scope.dart';
import 'board_geometry.dart';
import 'board_view.dart';
import 'characters/piece_art.dart';
import 'colors.dart';
import 'fit_page.dart';
import 'preview_frame.dart';
import 'style/board_style.dart';
import 'style/style_backdrop.dart';

/// Escolha do personagem: em cima, a captura dele no tabuleiro, repetindo;
/// embaixo, a lista. Tocar num personagem mostra a prévia; o botão da prévia
/// passa a usá-lo.
class CharactersScreen extends StatefulWidget {
  const CharactersScreen({super.key});

  @override
  State<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends State<CharactersScreen> {
  /// O personagem na prévia (null: o em uso).
  PieceCharacter? _peek;

  void _use(ProfileStore store, PieceCharacter character) {
    store.update(character: character);
    setState(() => _peek = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = AppScope.of(context).profile!;
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final me = store.profile;
              final shown = _peek ?? me.character;
              final preview = PreviewFrame(
                title: s.characterName(shown),
                subtitle: '${s.captureName(shown)}: ${s.captureAbout(shown)}',
                status: shown == me.character
                    ? StatusPill(Icons.check, s.inUse)
                    : FilledButton(
                        onPressed: () => _use(store, shown),
                        style: FilledButton.styleFrom(
                          backgroundColor: context.palette.accent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(88, 44),
                        ),
                        child: Text(s.useTheme),
                      ),
                scene: ColoredBox(
                  color: context.palette.background,
                  child: StyleBackdrop(
                    child: ExcludeSemantics(
                      child: IgnorePointer(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(
                            child: CaptureDemo(
                              key: ValueKey((shown, me.avatar)),
                              character: shown,
                              color: me.avatar,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              final list = _CharacterGrid(
                color: me.avatar,
                inUse: me.character,
                shown: shown,
                onTap: (character) => setState(() => _peek = character),
              );
              return Column(
                children: [
                  ScreenHeader(title: s.characters),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => c.maxWidth > c.maxHeight * 1.15
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 5,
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
                                  flex: 4,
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
                                    height: (c.maxHeight * 0.52).clamp(
                                      220,
                                      520,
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

/// Um tabuleiro em que o personagem captura uma peça, de novo e de novo.
class CaptureDemo extends StatefulWidget {
  const CaptureDemo({super.key, required this.character, required this.color});

  final PieceCharacter character;
  final PlayerColor color;

  @override
  State<CaptureDemo> createState() => _CaptureDemoState();
}

class _CaptureDemoState extends State<CaptureDemo> {
  static const _from = 17;
  static const _to = 20;

  bool _captured = false;
  Timer? _timer;

  late final PlayerColor _rival =
      PlayerColor.values[(widget.color.index + 2) % PlayerColor.values.length];

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next() {
    final capture = Move(
      color: widget.color,
      pieceIndex: 3,
      from: _from,
      to: _to,
      captures: [Capture(_rival, 0)],
    );
    _timer = Timer(
      _captured
          ? PieceMotion.of(capture, widget.character) +
                PieceMotion.dizzy +
                const Duration(milliseconds: 700)
          : const Duration(milliseconds: 900),
      () {
        if (!mounted) return;
        setState(() => _captured = !_captured);
        _next();
      },
    );
  }

  GameState get _state {
    final square = absoluteSquare(widget.color, _to)!;
    return GameState(
      players: PlayerColor.values,
      pieces: {
        for (final color in PlayerColor.values)
          color: color == widget.color
              ? [inBase, inBase, 3, _captured ? _to : _from]
              : color == _rival
              ? [
                  _captured
                      ? inBase
                      : (square - color.startSquare) % trackLength,
                  inBase,
                  inBase,
                  inBase,
                ]
              : const [inBase, inBase, inBase, inBase],
      },
      currentPlayerIndex: widget.color.index,
      phase: TurnPhase.awaitingRoll,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BoardView(
      state: _state,
      selectableMoves: const [],
      onPick: (_) {},
      isometric: isLandscape(context),
      quarterTurns: BoardGeometry.quarterTurnsFor(widget.color),
      characters: {widget.color: widget.character},
      silent: true,
    );
  }
}

class _CharacterGrid extends StatelessWidget {
  const _CharacterGrid({
    required this.color,
    required this.inUse,
    required this.shown,
    required this.onTap,
  });

  final PlayerColor color;
  final PieceCharacter inUse;
  final PieceCharacter shown;
  final ValueChanged<PieceCharacter> onTap;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    const all = PieceCharacter.values;
    return Column(
      spacing: 10,
      children: [
        for (var i = 0; i < all.length; i += _columns)
          Row(
            spacing: 10,
            children: [
              for (final character in all.skip(i).take(_columns))
                Expanded(
                  child: _CharacterTile(
                    character: character,
                    color: color,
                    inUse: character == inUse,
                    shown: character == shown,
                    onTap: () => onTap(character),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _CharacterTile extends StatelessWidget {
  const _CharacterTile({
    required this.character,
    required this.color,
    required this.inUse,
    required this.shown,
    required this.onTap,
  });

  final PieceCharacter character;
  final PlayerColor color;
  final bool inUse;
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    final name = s.characterName(character);
    final style = boardStyleFor(AppScope.of(context).settings.boardStyle);
    return Semantics(
      button: true,
      selected: inUse,
      label: inUse ? '$name, ${s.inUse}' : name,
      excludeSemantics: true,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: shown ? palette.accent : palette.gridLine,
            width: shown ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                child: Column(
                  children: [
                    SizedBox(
                      height: 76,
                      child: Align(
                        alignment: const Alignment(0, 1),
                        child: StandingPiece(
                          character: character,
                          color: color,
                          style: style,
                          width: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: MediaQuery.textScalerOf(context).scale(20),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (inUse)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(
                    Icons.check_circle,
                    size: 20,
                    color: palette.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
