import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'board_geometry.dart';
import 'board_painter.dart';
import 'colors.dart';

/// Tabuleiro com as peças. Peças com movimento possível ficam destacadas
/// e chamam [onPick] ao serem tocadas.
class BoardView extends StatelessWidget {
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

  Widget _positioned(_PieceLayout piece, double cell) {
    // Peça selecionável ganha uma área de toque de pelo menos 44 px.
    final box = piece.move != null ? math.max(44.0, cell) : cell;
    final center = (piece.center + piece.shift) * cell;
    return AnimatedPositioned(
      key: ValueKey('piece-${piece.color.name}-${piece.index}'),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      left: center.dx - box / 2,
      top: center.dy - box / 2,
      width: box,
      height: box,
      child: _PieceWidget(
        color: piece.color,
        index: piece.index,
        diameter: cell * 0.82 * piece.scale,
        move: piece.move,
        onPick: onPick,
      ),
    );
  }

  List<_PieceLayout> _layoutPieces() {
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
    // Peças selecionáveis por cima das outras.
    layouts.sort((a, b) => (a.move != null ? 1 : 0) - (b.move != null ? 1 : 0));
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
  final Offset center;
  final Move? move;
  Offset shift = Offset.zero;
  double scale = 1;
}

class _PieceWidget extends StatelessWidget {
  const _PieceWidget({
    required this.color,
    required this.index,
    required this.diameter,
    required this.move,
    required this.onPick,
  });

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
                : [BoxShadow(color: palette.shadow, spreadRadius: 1)],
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
