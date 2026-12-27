import 'board.dart';
import 'game_engine.dart';
import 'move.dart';

/// Conversão de movimentos e eventos para JSON, para enviar pela rede no
/// modo online. Fica no motor para o app e o servidor usarem o mesmo
/// formato.

Map<String, Object?> moveToJson(Move move) => {
  'color': move.color.name,
  'piece': move.pieceIndex,
  'from': move.from,
  'to': move.to,
  'captures': [
    for (final c in move.captures)
      {'color': c.color.name, 'piece': c.pieceIndex},
  ],
};

Move moveFromJson(Map<String, Object?> json) => Move(
  color: PlayerColor.values.byName(json['color'] as String),
  pieceIndex: json['piece'] as int,
  from: json['from'] as int,
  to: json['to'] as int,
  captures: [
    for (final c in (json['captures'] as List? ?? const []).cast<Map>())
      Capture(
        PlayerColor.values.byName(c['color'] as String),
        c['piece'] as int,
      ),
  ],
);

Map<String, Object?> eventToJson(GameEvent event) => switch (event) {
  DiceRolled(:final color, :final value) => {
    'type': 'diceRolled',
    'color': color.name,
    'value': value,
  },
  PieceMoved(:final move) => {'type': 'pieceMoved', 'move': moveToJson(move)},
  PieceCaptured(:final capture, :final by) => {
    'type': 'pieceCaptured',
    'color': capture.color.name,
    'piece': capture.pieceIndex,
    'by': by.name,
  },
  NoLegalMoves(:final color, :final value) => {
    'type': 'noLegalMoves',
    'color': color.name,
    'value': value,
  },
  TooManySixes(:final color) => {'type': 'tooManySixes', 'color': color.name},
  ExtraTurn(:final color) => {'type': 'extraTurn', 'color': color.name},
  TurnPassed(:final from, :final to) => {
    'type': 'turnPassed',
    'from': from.name,
    'to': to.name,
  },
  GameWon(:final color) => {'type': 'gameWon', 'color': color.name},
  SecondPlace(:final color) => {'type': 'secondPlace', 'color': color.name},
};

GameEvent eventFromJson(Map<String, Object?> json) {
  PlayerColor color(String key) =>
      PlayerColor.values.byName(json[key] as String);
  return switch (json['type']) {
    'diceRolled' => DiceRolled(color('color'), json['value'] as int),
    'pieceMoved' => PieceMoved(
      moveFromJson((json['move'] as Map).cast<String, Object?>()),
    ),
    'pieceCaptured' => PieceCaptured(
      Capture(color('color'), json['piece'] as int),
      by: color('by'),
    ),
    'noLegalMoves' => NoLegalMoves(color('color'), json['value'] as int),
    'tooManySixes' => TooManySixes(color('color')),
    'extraTurn' => ExtraTurn(color('color')),
    'turnPassed' => TurnPassed(from: color('from'), to: color('to')),
    'gameWon' => GameWon(color('color')),
    'secondPlace' => SecondPlace(color('color')),
    final type => throw FormatException('Evento desconhecido: $type'),
  };
}
