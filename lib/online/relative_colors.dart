import '../engine.dart';

/// Cores relativas do modo online.
///
/// O servidor dá a cada pessoa um lugar (uma cor) na sala. Na tela, porém,
/// cada um se vê na própria cor preferida: todas as cores giram [shift]
/// posições, na ordem em volta do tabuleiro. Como o giro mantém a ordem de
/// jogada, os lados opostos e as casas seguras, as regras não mudam e o
/// servidor não precisa saber disso.
class RelativeColors {
  const RelativeColors._(this.shift);

  /// Cores como o servidor manda.
  static const none = RelativeColors._(0);

  /// Quem senta em [seat] (cor do servidor) aparece em [preferred].
  factory RelativeColors.forSeat(PlayerColor seat, PlayerColor preferred) =>
      RelativeColors._((preferred.index - seat.index) % _count);

  static final int _count = PlayerColor.values.length;

  final int shift;

  /// A cor na tela de quem o servidor chama de [server].
  PlayerColor color(PlayerColor server) =>
      PlayerColor.values[(server.index + shift) % _count];

  GameState state(GameState s) => GameState(
    players: [for (final c in s.players) color(c)],
    pieces: {for (final e in s.pieces.entries) color(e.key): e.value},
    currentPlayerIndex: s.currentPlayerIndex,
    phase: s.phase,
    lastRoll: s.lastRoll,
    consecutiveSixes: s.consecutiveSixes,
    winner: _maybe(s.winner),
    runnerUp: _maybe(s.runnerUp),
    captures: {for (final e in s.captures.entries) color(e.key): e.value},
    losses: {for (final e in s.losses.entries) color(e.key): e.value},
  );

  PlayerColor? _maybe(PlayerColor? c) => c == null ? null : color(c);

  Move move(Move m) => Move(
    color: color(m.color),
    pieceIndex: m.pieceIndex,
    from: m.from,
    to: m.to,
    captures: [for (final c in m.captures) _capture(c)],
  );

  Capture _capture(Capture c) => Capture(color(c.color), c.pieceIndex);

  GameEvent event(GameEvent e) => switch (e) {
    DiceRolled(color: final c, :final value) => DiceRolled(color(c), value),
    PieceMoved(move: final m) => PieceMoved(move(m)),
    PieceCaptured(:final capture, :final by) => PieceCaptured(
      _capture(capture),
      by: color(by),
    ),
    NoLegalMoves(color: final c, :final value) => NoLegalMoves(color(c), value),
    TooManySixes(color: final c) => TooManySixes(color(c)),
    ExtraTurn(color: final c) => ExtraTurn(color(c)),
    TurnPassed(:final from, :final to) => TurnPassed(
      from: color(from),
      to: color(to),
    ),
    GameWon(color: final c) => GameWon(color(c)),
    SecondPlace(color: final c) => SecondPlace(color(c)),
  };
}
