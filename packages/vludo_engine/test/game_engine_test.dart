import 'dart:convert';

import 'package:vludo_engine/vludo_engine.dart';
import 'package:test/test.dart';

const engine = GameEngine();
const red = PlayerColor.red;
const green = PlayerColor.green;
const yellow = PlayerColor.yellow;

/// Monta um estado com as peças nas posições dadas (o resto fica na base).
GameState stateWith(
  Map<PlayerColor, List<int>> pieces, {
  List<PlayerColor> players = const [red, yellow],
  int current = 0,
  int consecutiveSixes = 0,
}) {
  return GameState(
    players: players,
    pieces: {
      for (final color in players)
        color: [
          ...?pieces[color],
          ...List.filled(
            piecesPerPlayer - (pieces[color]?.length ?? 0),
            inBase,
          ),
        ],
    },
    currentPlayerIndex: current,
    phase: TurnPhase.awaitingRoll,
    consecutiveSixes: consecutiveSixes,
  );
}

/// Rola [value] e aplica o movimento da peça [piece].
StepResult rollAndMove(GameState state, int value, int piece) {
  final rolled = engine.roll(state, value).state;
  final move = engine
      .legalMoves(rolled)
      .firstWhere((m) => m.pieceIndex == piece);
  return engine.applyMove(rolled, move);
}

void main() {
  group('partida nova', () {
    test('todas as peças começam na base e o primeiro jogador rola', () {
      final state = engine.newGame([red, yellow]);
      expect(state.currentPlayer, red);
      expect(state.phase, TurnPhase.awaitingRoll);
      for (final color in [red, yellow]) {
        expect(state.pieces[color], everyElement(inBase));
      }
    });

    test('recusa menos de 2 jogadores e cores repetidas', () {
      expect(() => engine.newGame([red]), throwsArgumentError);
      expect(() => engine.newGame([red, red]), throwsArgumentError);
    });
  });

  group('saída da base', () {
    test('sem 1 nem 6 e tudo na base: não há movimento e a vez passa', () {
      final result = engine.roll(engine.newGame([red, yellow]), 4);
      expect(result.events.whereType<NoLegalMoves>(), hasLength(1));
      expect(result.state.currentPlayer, yellow);
      expect(result.state.phase, TurnPhase.awaitingRoll);
    });

    test('com 6, qualquer peça da base pode sair para a casa 0', () {
      final rolled = engine.roll(engine.newGame([red, yellow]), 6).state;
      final moves = engine.legalMoves(rolled);
      expect(moves, hasLength(4));
      expect(moves.every((m) => m.leavesBase && m.to == 0), isTrue);
    });

    test('com 1, a peça sai para a casa 0 e a vez passa', () {
      final rolled = engine.roll(engine.newGame([red, yellow]), 1).state;
      expect(engine.legalMoves(rolled), hasLength(4));

      final result = rollAndMove(engine.newGame([red, yellow]), 1, 0);
      expect(result.state.pieces[red]![0], 0);
      expect(result.state.currentPlayer, yellow);
      expect(result.events.whereType<ExtraTurn>(), isEmpty);
    });

    test('tirar 6 e mover dá outra jogada', () {
      final result = rollAndMove(engine.newGame([red, yellow]), 6, 0);
      expect(result.state.pieces[red]![0], 0);
      expect(result.state.currentPlayer, red);
      expect(result.events.whereType<ExtraTurn>(), hasLength(1));
    });

    test('a regra de saída é configurável', () {
      const onlySix = GameEngine(RuleSet(exitRolls: {6}));
      final result = onlySix.roll(onlySix.newGame([red, yellow]), 1);
      expect(result.events.whereType<NoLegalMoves>(), hasLength(1));
    });
  });

  group('movimento', () {
    test('a peça anda o valor do dado e a vez passa', () {
      final result = rollAndMove(
        stateWith({
          red: [10],
        }),
        4,
        0,
      );
      expect(result.state.pieces[red]![0], 14);
      expect(result.state.currentPlayer, yellow);
    });

    test('peça na base não anda com valor diferente de 1 e 6', () {
      final rolled = engine
          .roll(
            stateWith({
              red: [10],
            }),
            3,
          )
          .state;
      expect(engine.legalMoves(rolled).map((m) => m.pieceIndex), [0]);
    });

    test('só chega ao centro com o valor exato', () {
      final state = stateWith({
        red: [53],
      });
      final tooMuch = engine.roll(state, 4);
      expect(tooMuch.events.whereType<NoLegalMoves>(), hasLength(1));

      final exact = rollAndMove(state, 3, 0);
      expect(exact.state.pieces[red]![0], finishedProgress);
    });

    test('chegar ao centro dá outra jogada', () {
      final result = rollAndMove(
        stateWith({
          red: [53, 10],
        }),
        3,
        0,
      );
      expect(result.state.currentPlayer, red);
    });

    test('movimento fora da lista é recusado', () {
      final rolled = engine
          .roll(
            stateWith({
              red: [10],
            }),
            3,
          )
          .state;
      const fake = Move(color: red, pieceIndex: 0, from: 10, to: 20);
      expect(() => engine.applyMove(rolled, fake), throwsArgumentError);
    });

    test('não dá para rolar fora de hora', () {
      final rolled = engine
          .roll(
            stateWith({
              red: [10],
            }),
            3,
          )
          .state;
      expect(() => engine.roll(rolled, 2), throwsStateError);
    });
  });

  group('captura', () {
    // Vermelho sai na casa absoluta 0; amarelo, na 26.
    // Progresso 4 do amarelo = casa absoluta 30 = progresso 30 do vermelho.

    test('cair na casa de um adversário manda ele para a base', () {
      final state = stateWith({
        red: [27],
        yellow: [4],
      });
      final result = rollAndMove(state, 3, 0);
      expect(result.state.pieces[yellow]![0], inBase);
      expect(result.events.whereType<PieceCaptured>(), hasLength(1));
    });

    test('capturar dá outra jogada', () {
      final state = stateWith({
        red: [27],
        yellow: [4],
      });
      expect(rollAndMove(state, 3, 0).state.currentPlayer, red);
    });

    test('duas peças da mesma cor juntas ficam protegidas', () {
      final state = stateWith({
        red: [27],
        yellow: [4, 4],
      });
      final result = rollAndMove(state, 3, 0);
      expect(result.state.pieces[yellow]!.take(2), [4, 4]);
      expect(result.state.pieces[red]![0], 30);
      expect(result.events.whereType<PieceCaptured>(), isEmpty);
      expect(result.state.currentPlayer, yellow, reason: 'sem jogada extra');
    });

    test('a dupla protegida pode ser desligada pelas regras', () {
      const noPairs = GameEngine(RuleSet(pairsAreSafe: false));
      final rolled = noPairs
          .roll(
            stateWith({
              red: [27],
              yellow: [4, 4],
            }),
            3,
          )
          .state;
      final result = noPairs.applyMove(rolled, noPairs.legalMoves(rolled)[0]);
      expect(result.state.pieces[yellow]!.take(2), [inBase, inBase]);
    });

    test('não há captura na casa de saída de outra cor', () {
      // Progresso 26 do vermelho = casa 26 = saída do amarelo.
      final state = stateWith({
        red: [23],
        yellow: [0],
      });
      final result = rollAndMove(state, 3, 0);
      expect(result.state.pieces[yellow]![0], 0);
      expect(result.state.currentPlayer, yellow);
    });

    test('não há captura em casa estrela', () {
      // Casa 34 é estrela: progresso 8 do amarelo, 34 do vermelho.
      final state = stateWith({
        red: [31],
        yellow: [8],
      });
      final result = rollAndMove(state, 3, 0);
      expect(result.state.pieces[yellow]![0], 8);
    });

    test('estrelas podem deixar de ser seguras pelas regras', () {
      const noStars = GameEngine(RuleSet(starSquaresAreSafe: false));
      final rolled = noStars
          .roll(
            stateWith({
              red: [31],
              yellow: [8],
            }),
            3,
          )
          .state;
      expect(noStars.legalMoves(rolled).single.isCapture, isTrue);
    });

    test('peças da mesma cor podem dividir a casa', () {
      final result = rollAndMove(
        stateWith({
          red: [10, 13],
        }),
        3,
        0,
      );
      expect(result.state.pieces[red]!.take(2), [13, 13]);
    });

    test('na reta final ninguém é capturado', () {
      // Progresso 53 do vermelho já é reta final. Se fosse percurso comum,
      // seria a casa absoluta 1, onde está o amarelo (progresso 27).
      final state = stateWith({
        red: [49],
        yellow: [27],
      });
      final result = rollAndMove(state, 4, 0);
      expect(result.state.pieces[red]![0], 53);
      expect(result.state.pieces[yellow]![0], 27);
    });
  });

  group('seis seguidos', () {
    test('o terceiro 6 seguido faz perder a vez sem mover', () {
      var state = stateWith({
        red: [10],
      });
      state = rollAndMove(state, 6, 0).state;
      state = rollAndMove(state, 6, 0).state;
      expect(state.currentPlayer, red);
      expect(state.consecutiveSixes, 2);

      final third = engine.roll(state, 6);
      expect(third.events.whereType<TooManySixes>(), hasLength(1));
      expect(third.state.currentPlayer, yellow);
      expect(third.state.consecutiveSixes, 0);
      expect(third.state.pieces[red]![0], 22);
    });

    test('um valor diferente de 6 zera a contagem', () {
      var state = stateWith({
        red: [10, 30],
      });
      state = rollAndMove(state, 6, 0).state;
      state = engine.roll(state, 2).state;
      expect(state.consecutiveSixes, 0);
    });

    test('6 sem movimento possível ainda dá outra rolagem', () {
      // Única peça fora da base está a 2 casas do centro; as outras já
      // chegaram. Com 6 não há movimento, mas o jogador rola de novo.
      final state = stateWith({
        red: [54, finishedProgress, finishedProgress, finishedProgress],
      });
      final result = engine.roll(state, 6);
      expect(result.events.whereType<NoLegalMoves>(), hasLength(1));
      expect(result.state.currentPlayer, red);
      expect(result.state.phase, TurnPhase.awaitingRoll);
    });
  });

  group('fim de jogo', () {
    test('levar a última peça ao centro vence a partida', () {
      final state = stateWith({
        red: [finishedProgress, finishedProgress, finishedProgress, 55],
      });
      final result = rollAndMove(state, 1, 3);
      expect(result.state.isFinished, isTrue);
      expect(result.state.winner, red);
      expect(result.events.last, isA<GameWon>());
      expect(() => engine.roll(result.state, 3), throwsStateError);
    });

    test('com 3 jogadores a partida segue até o 2º lugar, sem o 1º', () {
      const f = finishedProgress;
      const players = [red, PlayerColor.green, yellow];
      GameState at(int turn, Map<PlayerColor, List<int>> pieces) => GameState(
        players: players,
        pieces: pieces,
        currentPlayerIndex: turn,
        phase: TurnPhase.awaitingRoll,
      );
      var state = at(0, {
        red: [f, f, f, 50],
        PlayerColor.green: [f, f, f, 55],
        yellow: [0, inBase, inBase, inBase],
      });
      // Nem o 6 dá outra jogada a quem terminou.
      final won = rollAndMove(state, 6, 3);
      expect(won.state.winner, red);
      expect(won.state.isFinished, isFalse);
      expect(won.state.currentPlayer, PlayerColor.green);
      expect(won.events.whereType<GameWon>(), hasLength(1));

      // A vez pula quem já terminou.
      state = engine.roll(won.state, 3).state;
      expect(state.currentPlayer, yellow);
      state = rollAndMove(state, 3, 0).state;
      expect(state.currentPlayer, PlayerColor.green);

      final end = rollAndMove(state, 1, 3);
      expect(end.state.isFinished, isTrue);
      expect(end.state.winner, red);
      expect(end.state.runnerUp, PlayerColor.green);
      expect(end.events.last, isA<SecondPlace>());
      expect(standingsOf(end.state), players);
      expect(
        GameState.fromJson(end.state.toJson()).toJson(),
        end.state.toJson(),
      );
    });

    test('com 2 jogadores acaba no 1º; o 2º é quem sobrou', () {
      final state = stateWith({
        red: [finishedProgress, finishedProgress, finishedProgress, 55],
      });
      expect(rollAndMove(state, 1, 3).state.runnerUp, yellow);
    });

    test('sem jogar pelo 2º lugar, acaba no 1º', () {
      const old = GameEngine(RuleSet(playForSecond: false));
      const f = finishedProgress;
      final state = GameState(
        players: PlayerColor.values,
        pieces: {
          for (final c in PlayerColor.values)
            c: c == red ? [f, f, f, 55] : [0, 1, 2, 3],
        },
        currentPlayerIndex: PlayerColor.values.indexOf(red),
        phase: TurnPhase.awaitingRoll,
      );
      final rolled = old.roll(state, 1).state;
      final end = old.applyMove(rolled, old.legalMoves(rolled).single).state;
      expect(end.isFinished, isTrue);
      expect(end.runnerUp, isNull);
    });
  });

  group('classificação', () {
    GameState table({
      Map<PlayerColor, List<int>> pieces = const {},
      Map<PlayerColor, int> captures = const {},
      Map<PlayerColor, int> losses = const {},
    }) => GameState(
      players: const [red, PlayerColor.green, yellow],
      pieces: {
        for (final c in const [red, PlayerColor.green, yellow])
          c: pieces[c] ?? List.filled(piecesPerPlayer, inBase),
      },
      currentPlayerIndex: 0,
      phase: TurnPhase.awaitingRoll,
      captures: captures,
      losses: losses,
    );

    test('peças no centro, depois capturas, depois menos perdidas', () {
      final state = table(
        pieces: {
          yellow: [finishedProgress, 0, 0, 0],
        },
        captures: {red: 3, PlayerColor.green: 3},
        losses: {red: 2, PlayerColor.green: 1},
      );
      expect(standingsOf(state), [yellow, PlayerColor.green, red]);
      expect(leaderOf(state), yellow);
      expect(placementOf(state, red), 3);
    });

    test('empatados dividem a colocação; empate na frente não tem líder', () {
      expect(leaderOf(table()), isNull);
      expect(placementOf(table(), yellow), 1);
      final state = table(captures: {red: 1});
      expect(leaderOf(state), red);
      expect(placementOf(state, PlayerColor.green), 2);
      expect(placementOf(state, yellow), 2);
    });

    test('capturar conta para quem captura e para quem perde a peça', () {
      final square = absoluteSquare(yellow, 5)!;
      final from = [
        for (var p = 0; p < 50; p++)
          if (absoluteSquare(red, p + 2) == square) p,
      ].single;
      final state = rollAndMove(
        stateWith({
          red: [from, inBase, inBase, inBase],
          yellow: [5, inBase, inBase, inBase],
        }),
        2,
        0,
      ).state;
      expect(state.captures, {red: 1, yellow: 0});
      expect(state.losses, {red: 0, yellow: 1});
    });
  });

  group('turnos', () {
    test('a vez segue a ordem dos jogadores e volta ao primeiro', () {
      var state = engine.newGame([red, green, yellow]);
      final order = <PlayerColor>[];
      for (var i = 0; i < 4; i++) {
        order.add(state.currentPlayer);
        state = engine.roll(state, 2).state;
      }
      expect(order, [red, green, yellow, red]);
    });
  });

  test('o estado vai e volta em JSON sem perder nada', () {
    final rolled = engine
        .roll(
          stateWith({
            red: [10],
            yellow: [4],
          }),
          6,
        )
        .state;
    final copy = GameState.fromJson(
      jsonDecode(jsonEncode(rolled.toJson())) as Map<String, Object?>,
    );
    expect(copy.toJson(), rolled.toJson());
  });
}
