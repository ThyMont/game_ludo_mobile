import 'board.dart';

/// Em que ponto do turno a partida está.
enum TurnPhase { awaitingRoll, awaitingMove, finished }

/// Foto imutável da partida. Todo o motor recebe um estado e devolve outro,
/// sem efeitos colaterais, o que permite testar, desfazer, salvar e, no
/// futuro, sincronizar pela rede.
class GameState {
  GameState({
    required List<PlayerColor> players,
    required Map<PlayerColor, List<int>> pieces,
    required this.currentPlayerIndex,
    required this.phase,
    this.lastRoll,
    this.consecutiveSixes = 0,
    this.winner,
  }) : players = List.unmodifiable(players),
       pieces = Map.unmodifiable({
         for (final entry in pieces.entries)
           entry.key: List<int>.unmodifiable(entry.value),
       });

  /// Partida nova: todas as peças na base, o primeiro jogador rola o dado.
  factory GameState.initial(List<PlayerColor> players) {
    if (players.length < 2 || players.length > 4) {
      throw ArgumentError('Uma partida tem de 2 a 4 jogadores.');
    }
    if (players.toSet().length != players.length) {
      throw ArgumentError('Cada jogador precisa de uma cor diferente.');
    }
    return GameState(
      players: players,
      pieces: {
        for (final color in players)
          color: List.filled(piecesPerPlayer, inBase),
      },
      currentPlayerIndex: 0,
      phase: TurnPhase.awaitingRoll,
    );
  }

  /// Cores na ordem dos turnos.
  final List<PlayerColor> players;

  /// Progresso de cada peça, por cor (ver `board.dart`).
  final Map<PlayerColor, List<int>> pieces;

  final int currentPlayerIndex;
  final TurnPhase phase;

  /// Último valor do dado; definido enquanto se espera o movimento.
  final int? lastRoll;

  /// Quantos 6 seguidos o jogador da vez já tirou neste turno.
  final int consecutiveSixes;

  final PlayerColor? winner;

  PlayerColor get currentPlayer => players[currentPlayerIndex];

  bool get isFinished => phase == TurnPhase.finished;

  bool hasWon(PlayerColor color) =>
      pieces[color]!.every((progress) => progress == finishedProgress);

  GameState copyWith({
    Map<PlayerColor, List<int>>? pieces,
    int? currentPlayerIndex,
    TurnPhase? phase,
    int? Function()? lastRoll,
    int? consecutiveSixes,
    PlayerColor? Function()? winner,
  }) {
    return GameState(
      players: players,
      pieces: pieces ?? this.pieces,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      phase: phase ?? this.phase,
      lastRoll: lastRoll != null ? lastRoll() : this.lastRoll,
      consecutiveSixes: consecutiveSixes ?? this.consecutiveSixes,
      winner: winner != null ? winner() : this.winner,
    );
  }

  Map<String, Object?> toJson() => {
    'players': [for (final p in players) p.name],
    'pieces': {for (final entry in pieces.entries) entry.key.name: entry.value},
    'currentPlayerIndex': currentPlayerIndex,
    'phase': phase.name,
    'lastRoll': lastRoll,
    'consecutiveSixes': consecutiveSixes,
    'winner': winner?.name,
  };

  factory GameState.fromJson(Map<String, Object?> json) {
    final pieces = (json['pieces'] as Map).map(
      (key, value) => MapEntry(PlayerColor.values.byName(key as String), [
        for (final p in value as List) p as int,
      ]),
    );
    final winner = json['winner'] as String?;
    return GameState(
      players: [
        for (final p in json['players'] as List)
          PlayerColor.values.byName(p as String),
      ],
      pieces: pieces,
      currentPlayerIndex: json['currentPlayerIndex'] as int,
      phase: TurnPhase.values.byName(json['phase'] as String),
      lastRoll: json['lastRoll'] as int?,
      consecutiveSixes: json['consecutiveSixes'] as int,
      winner: winner == null ? null : PlayerColor.values.byName(winner),
    );
  }
}
