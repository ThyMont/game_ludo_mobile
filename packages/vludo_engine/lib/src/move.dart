import 'board.dart';

/// Peça capturada por um movimento.
class Capture {
  const Capture(this.color, this.pieceIndex);

  final PlayerColor color;
  final int pieceIndex;

  @override
  bool operator ==(Object other) =>
      other is Capture &&
      other.color == color &&
      other.pieceIndex == pieceIndex;

  @override
  int get hashCode => Object.hash(color, pieceIndex);

  @override
  String toString() => 'Capture(${color.name}#$pieceIndex)';
}

/// Um movimento válido: qual peça, de onde para onde, e quem ela captura.
class Move {
  const Move({
    required this.color,
    required this.pieceIndex,
    required this.from,
    required this.to,
    this.captures = const [],
  });

  final PlayerColor color;
  final int pieceIndex;
  final int from;
  final int to;
  final List<Capture> captures;

  bool get leavesBase => from == inBase;
  bool get finishes => to == finishedProgress;
  bool get isCapture => captures.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.color == color &&
      other.pieceIndex == pieceIndex &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(color, pieceIndex, from, to);

  @override
  String toString() =>
      'Move(${color.name}#$pieceIndex $from→$to${isCapture ? ' x$captures' : ''})';
}
