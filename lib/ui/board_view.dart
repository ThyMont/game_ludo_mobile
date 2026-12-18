import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../audio/sound_effects.dart';
import 'app_scope.dart';
import 'board_geometry.dart';
import 'board_painter.dart';
import 'colors.dart';

/// Tempos da animação das peças.
abstract final class PieceMotion {
  /// Um passo de casa em casa.
  static const step = Duration(milliseconds: 150);

  /// Saída da base até a casa de saída.
  static const leaveBase = Duration(milliseconds: 260);

  /// Peça capturada voltando para a base.
  static const capturedReturn = Duration(milliseconds: 380);

  /// Casas por onde a peça passa, em ordem, incluindo a de partida.
  static List<int> path(Move move) => move.leavesBase
      ? [inBase, move.to]
      : [for (var p = move.from; p <= move.to; p++) p];

  /// Tempo do trecho entre path[i] e path[i + 1].
  static Duration segment(Move move) => move.leavesBase ? leaveBase : step;

  /// Tempo total da animação do movimento (com a volta das capturadas).
  static Duration of(Move move) =>
      segment(move) * (path(move).length - 1) +
      (move.isCapture ? capturedReturn : Duration.zero);
}

/// Tabuleiro com as peças. Peças com movimento possível ficam destacadas
/// e chamam [onPick] ao serem tocadas.
///
/// Quando o estado muda por um movimento, a peça anda casa por casa, com um
/// pulinho em cada uma; se capturou alguém, a peça capturada volta para a
/// base depois que a outra chega.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.state,
    required this.selectableMoves,
    required this.onPick,
  });

  final GameState state;
  final List<Move> selectableMoves;
  final ValueChanged<Move> onPick;

  @override
  State<BoardView> createState() => _BoardViewState();
}

/// Movimento em andamento na tela.
class _Motion {
  _Motion(this.move, this.captured);

  final Move move;

  /// Peças capturadas e onde estavam (em casas) antes de voltar para a base.
  final Map<(PlayerColor, int), Offset> captured;

  late final List<int> path = PieceMotion.path(move);
  late final Duration total = PieceMotion.of(move);
  late final double walkEnd =
      (PieceMotion.segment(move) * (path.length - 1)).inMicroseconds /
      total.inMicroseconds;
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this)
    ..addListener(() {
      _playSounds();
      setState(() {});
    })
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _motion = null);
    });

  _Motion? _motion;

  /// Quantos passos da animação atual já tocaram som.
  int _soundedSteps = 0;
  bool _soundedCapture = false;

  /// Toca um som a cada casa em que a peça pousa e, no fim, o da captura
  /// ou da chegada ao centro.
  void _playSounds() {
    final motion = _motion;
    final sounds = AppScope.maybeOf(context)?.sounds;
    if (motion == null || sounds == null) return;
    final move = motion.move;
    final segments = motion.path.length - 1;
    final walk = (_anim.value / motion.walkEnd).clamp(0.0, 1.0);
    final landed = (walk * segments + 1e-6).floor().clamp(0, segments);
    while (_soundedSteps < landed) {
      _soundedSteps++;
      final last = _soundedSteps == segments;
      sounds.play(
        move.leavesBase
            ? SoundEffect.leave
            : last && move.finishes
            ? SoundEffect.finish
            : SoundEffect.step,
      );
    }
    if (walk >= 1 && move.isCapture && !_soundedCapture) {
      _soundedCapture = true;
      sounds.play(SoundEffect.capture);
    }
  }

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    final motion = _detectMove(old.state, widget.state);
    if (motion != null) {
      _motion = motion;
      _soundedSteps = 0;
      _soundedCapture = false;
      _anim
        ..duration = motion.total
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Descobre qual peça andou comparando os dois estados. Só reconhece um
  /// movimento de verdade (uma peça avançou); um reinício ou uma partida
  /// carregada não animam.
  _Motion? _detectMove(GameState before, GameState after) {
    if (!listEquals(before.players, after.players)) return null;
    Move? move;
    final captured = <(PlayerColor, int), Offset>{};
    for (final color in after.players) {
      final was = before.pieces[color]!;
      final now = after.pieces[color]!;
      for (var i = 0; i < now.length; i++) {
        if (was[i] == now[i]) continue;
        if (now[i] > was[i]) {
          if (move != null) return null; // mais de uma andou: não é jogada
          move = Move(color: color, pieceIndex: i, from: was[i], to: now[i]);
        } else if (now[i] == inBase) {
          captured[(color, i)] = BoardGeometry.pieceCenter(color, i, was[i]);
        } else {
          return null;
        }
      }
    }
    if (move == null) return null;
    final withCaptures = Move(
      color: move.color,
      pieceIndex: move.pieceIndex,
      from: move.from,
      to: move.to,
      captures: [for (final (c, i) in captured.keys) Capture(c, i)],
    );
    return _Motion(withCaptures, captured);
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cell = constraints.maxWidth / BoardGeometry.gridSize;
          final pieces = _layoutPieces();
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: BoardPainter(context.palette)),
                ),
                for (final piece in pieces) _positioned(piece, cell),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Aplica a animação em andamento à peça, se ela fizer parte dela.
  void _animate(_PieceLayout piece) {
    final motion = _motion;
    if (motion == null) return;
    final t = _anim.value;
    final key = (piece.color, piece.index);
    final move = motion.move;

    if (piece.color == move.color && piece.index == move.pieceIndex) {
      piece.animating = true;
      final walk = (t / motion.walkEnd).clamp(0.0, 1.0);
      final segments = motion.path.length - 1;
      final pos = walk * segments;
      final i = math.min(pos.floor(), segments - 1);
      final local = pos - i;
      Offset at(int progress) =>
          BoardGeometry.pieceCenter(piece.color, piece.index, progress);
      final from = at(motion.path[i]);
      final to = at(motion.path[i + 1]);
      // Cada passo acelera e freia, e a peça dá um pulinho no meio.
      final eased = Curves.easeInOut.transform(local);
      final hop = math.sin(math.pi * local);
      piece.center = Offset.lerp(from, to, eased)!;
      piece.shift = Offset(0, -0.28 * hop);
      piece.scale = 1 + 0.14 * hop;
      piece.lifted = walk < 1;
      return;
    }

    final start = motion.captured[key];
    if (start != null) {
      piece.animating = true;
      final back = motion.walkEnd >= 1
          ? 1.0
          : ((t - motion.walkEnd) / (1 - motion.walkEnd)).clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(back);
      final hop = math.sin(math.pi * back);
      piece.center = Offset.lerp(start, piece.center, eased)!;
      piece.shift = Offset(0, -0.6 * hop);
      piece.scale = 1 + 0.2 * hop;
      piece.lifted = back > 0 && back < 1;
    }
  }

  Widget _positioned(_PieceLayout piece, double cell) {
    // Peça selecionável ganha uma área de toque de pelo menos 44 px.
    final box = piece.move != null ? math.max(44.0, cell) : cell;
    final center = (piece.center + piece.shift) * cell;
    return AnimatedPositioned(
      key: ValueKey('piece-${piece.color.name}-${piece.index}'),
      // Durante a animação a posição é calculada a cada quadro; fora dela,
      // só ajustes pequenos (peças se espalhando numa casa) são suavizados.
      duration: piece.animating
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      left: center.dx - box / 2,
      top: center.dy - box / 2,
      width: box,
      height: box,
      child: _PieceWidget(
        color: piece.color,
        index: piece.index,
        diameter: cell * 0.82 * piece.scale,
        lifted: piece.lifted,
        move: piece.move,
        onPick: widget.onPick,
      ),
    );
  }

  List<_PieceLayout> _layoutPieces() {
    final state = widget.state;
    final selectableMoves = widget.selectableMoves;
    final layouts = <_PieceLayout>[];
    final byCell = <Offset, List<_PieceLayout>>{};
    for (final color in state.players) {
      final progresses = state.pieces[color]!;
      for (var i = 0; i < progresses.length; i++) {
        final move = selectableMoves
            .where((m) => m.color == color && m.pieceIndex == i)
            .firstOrNull;
        final layout = _PieceLayout(
          color: color,
          index: i,
          center: BoardGeometry.pieceCenter(color, i, progresses[i]),
          move: move,
        );
        layouts.add(layout);
        if (progresses[i] != inBase) {
          byCell.putIfAbsent(layout.center, () => []).add(layout);
        }
      }
    }
    // Várias peças na mesma casa: diminui e espalha um pouco.
    const offsets = [
      Offset(-0.18, -0.18),
      Offset(0.18, 0.18),
      Offset(0.18, -0.18),
      Offset(-0.18, 0.18),
    ];
    for (final group in byCell.values) {
      if (group.length < 2) continue;
      for (var i = 0; i < group.length; i++) {
        group[i].shift = offsets[i % offsets.length];
        group[i].scale = 0.72;
      }
    }
    for (final layout in layouts) {
      _animate(layout);
    }
    // Peças selecionáveis e em movimento por cima das outras.
    int rank(_PieceLayout p) => p.animating ? 2 : (p.move != null ? 1 : 0);
    layouts.sort((a, b) => rank(a) - rank(b));
    return layouts;
  }
}

class _PieceLayout {
  _PieceLayout({
    required this.color,
    required this.index,
    required this.center,
    this.move,
  });

  final PlayerColor color;
  final int index;
  Offset center;
  final Move? move;
  Offset shift = Offset.zero;
  double scale = 1;
  bool animating = false;

  /// No ar (ganha sombra maior).
  bool lifted = false;
}

class _PieceWidget extends StatelessWidget {
  const _PieceWidget({
    required this.color,
    required this.index,
    required this.diameter,
    required this.move,
    required this.onPick,
    this.lifted = false,
  });

  final bool lifted;

  final PlayerColor color;
  final int index;
  final double diameter;
  final Move? move;
  final ValueChanged<Move> onPick;

  @override
  Widget build(BuildContext context) {
    final selectable = move != null;
    final palette = context.palette;
    final disc = Center(
      child: SizedBox.square(
        dimension: diameter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.color,
            shape: BoxShape.circle,
            border: Border.all(color: palette.pieceBorder, width: 2.5),
            boxShadow: selectable
                ? [
                    BoxShadow(color: palette.ink, spreadRadius: 2.5),
                    BoxShadow(
                      color: palette.ink.withValues(alpha: 0.18),
                      spreadRadius: 5,
                    ),
                  ]
                : [
                    BoxShadow(color: palette.shadow, spreadRadius: 1),
                    if (lifted)
                      BoxShadow(
                        color: palette.shadow,
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                  ],
          ),
        ),
      ),
    );
    if (!selectable) return IgnorePointer(child: disc);
    return Semantics(
      button: true,
      label: 'Mover peça ${index + 1} (${color.label})',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onPick(move!),
        child: disc,
      ),
    );
  }
}
