import 'dart:math' as math;

import '../engine.dart';
import '../players.dart';

/// O que ocupa cada lugar (cor) numa partida local.
enum SeatType {
  human('Pessoa'),
  bot('Máquina'),
  empty('Vazio');

  const SeatType(this.label);
  final String label;

  SeatType get next => values[(index + 1) % values.length];
  SeatType get previous => values[(index - 1 + values.length) % values.length];
}

/// Configuração de uma partida local: um tipo para cada uma das 4 cores.
class LocalGameSetup {
  const LocalGameSetup(this.seats, {this.characters = const {}});

  /// Padrão: você no vermelho contra três máquinas.
  static const standard = LocalGameSetup({
    PlayerColor.red: SeatType.human,
    PlayerColor.green: SeatType.bot,
    PlayerColor.yellow: SeatType.bot,
    PlayerColor.blue: SeatType.bot,
  });

  /// Uma pessoa na cor [you] contra [opponents] máquinas (1 a 3). Com uma
  /// máquina, ela fica na cor do lado oposto do tabuleiro; com duas, no
  /// oposto e na cor seguinte à sua.
  factory LocalGameSetup.solo(PlayerColor you, {int opponents = 3}) {
    assert(opponents >= 1 && opponents <= 3);
    final colors = PlayerColor.values;
    final order = [2, 1, 3].take(opponents);
    return LocalGameSetup({
      for (final color in colors) color: SeatType.empty,
      you: SeatType.human,
      for (final k in order)
        colors[(you.index + k) % colors.length]: SeatType.bot,
    });
  }

  /// A cor da pessoa, quando há exatamente uma (o tabuleiro gira para ela).
  PlayerColor? get you {
    final humans = [
      for (final c in activeColors)
        if (seatOf(c) == SeatType.human) c,
    ];
    return humans.length == 1 ? humans.single : null;
  }

  /// Quantas máquinas há na partida.
  int get botCount =>
      activeColors.where((c) => seatOf(c) == SeatType.bot).length;

  /// Mínimo de lugares ocupados (de qualquer tipo) para começar.
  static const minPlayers = 2;

  final Map<PlayerColor, SeatType> seats;

  /// O personagem de cada cor. Quem não está aqui joga com o peão.
  final Map<PlayerColor, PieceCharacter> characters;

  static const _charactersKey = 'characters';

  Map<String, Object?> toJson() => {
    for (final e in seats.entries) e.key.name: e.value.name,
    if (characters.isNotEmpty)
      _charactersKey: {
        for (final e in characters.entries) e.key.name: e.value.name,
      },
  };

  factory LocalGameSetup.fromJson(Map<String, Object?> json) => LocalGameSetup(
    {
      for (final e in json.entries)
        if (e.key != _charactersKey)
          PlayerColor.values.byName(e.key): SeatType.values.byName(
            e.value as String,
          ),
    },
    characters: {
      for (final e in (json[_charactersKey] as Map? ?? const {}).entries)
        PlayerColor.values.byName(e.key as String): PieceCharacter.parse(
          e.value,
        ),
    },
  );

  SeatType seatOf(PlayerColor color) => seats[color] ?? SeatType.empty;

  LocalGameSetup withSeat(PlayerColor color, SeatType type) =>
      LocalGameSetup({...seats, color: type}, characters: characters);

  /// A mesma partida com a pessoa usando [mine].
  LocalGameSetup withCharacter(PieceCharacter mine) => LocalGameSetup(
    seats,
    characters: {
      ...characters,
      for (final c in activeColors)
        if (seatOf(c) == SeatType.human) c: mine,
    },
  );

  /// Sorteia um personagem diferente para cada máquina, sem repetir o da
  /// pessoa ([mine]).
  LocalGameSetup drawCharacters(PieceCharacter mine, [math.Random? random]) {
    final others = [
      for (final c in PieceCharacter.values)
        if (c != PieceCharacter.pin && c != mine) c,
    ]..shuffle(random);
    return LocalGameSetup(
      seats,
      characters: {
        for (final (i, c) in activeColors.indexed)
          c: seatOf(c) == SeatType.human ? mine : others[i],
      },
    );
  }

  /// Cores ocupadas, na ordem dos turnos (sentido horário).
  List<PlayerColor> get activeColors => [
    for (final color in PlayerColor.values)
      if (seatOf(color) != SeatType.empty) color,
  ];

  int get playerCount => activeColors.length;

  int get humanCount =>
      activeColors.where((c) => seatOf(c) == SeatType.human).length;

  bool get isValid => playerCount >= minPlayers;

  /// Nome mostrado na tela. Com uma única pessoa, ela é "Você"; nos outros
  /// casos cada lugar leva o nome da cor.
  String nameOf(PlayerColor color) =>
      seatOf(color) == SeatType.human && humanCount == 1
      ? 'Você'
      : colorName(color);

  /// Cria os jogadores da partida.
  List<Player> buildPlayers({
    Duration botThinkTime = const Duration(milliseconds: 600),
  }) {
    if (!isValid) {
      throw StateError(
        'A partida precisa de pelo menos $minPlayers jogadores.',
      );
    }
    return [
      for (final color in activeColors)
        if (seatOf(color) == SeatType.human)
          HumanPlayer(name: nameOf(color), color: color)
        else
          BotPlayer(name: nameOf(color), color: color, thinkTime: botThinkTime),
    ];
  }
}

String colorName(PlayerColor color) => switch (color) {
  PlayerColor.red => 'Vermelho',
  PlayerColor.green => 'Verde',
  PlayerColor.yellow => 'Amarelo',
  PlayerColor.blue => 'Azul',
};
