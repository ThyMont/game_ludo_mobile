import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/audio/sound_effects.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/players.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_scope.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/board_geometry.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/characters/capture_scene.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

import 'game/game_controller_test.dart' show ScriptedDice;

GameState stateWith(Map<PlayerColor, List<int>> pieces) => GameState(
  players: const [PlayerColor.red, PlayerColor.yellow],
  pieces: pieces,
  currentPlayerIndex: 0,
  phase: TurnPhase.awaitingRoll,
);

class RecordingPlayer implements SoundPlayer {
  final played = <SoundEffect>[];
  @override
  void play(SoundEffect effect, BoardStyleId style, double volume) =>
      played.add(effect);

  @override
  Future<void> preload(BoardStyleId style) async {}
}

class _Host extends StatefulWidget {
  const _Host(this.initial, {super.key, this.sounds});
  final GameState initial;
  final SoundEffects? sounds;
  @override
  State<_Host> createState() => HostState();
}

class HostState extends State<_Host> {
  late GameState state = widget.initial;
  void show(GameState next) => setState(() => state = next);
  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      home: Center(
        child: SizedBox.square(
          dimension: 300,
          child: BoardView(
            state: state,
            selectableMoves: const [],
            onPick: (_) {},
          ),
        ),
      ),
    );
    final sounds = widget.sounds;
    if (sounds == null) return app;
    final store = MemoryStore();
    return AppScope(
      settings: AppSettings(store),
      saves: GameSaves(store),
      sounds: sounds,
      child: app,
    );
  }
}

/// As peças ficam em pé: o meio do corpo aparece um pouco acima do meio da
/// casa.
const standing = 0.3;

/// Centro da peça na tela, em casas do tabuleiro (300 px / 15 = 20 px).
Offset pieceCell(WidgetTester tester, PlayerColor color, int index) {
  final board = tester.getTopLeft(find.byType(BoardView));
  final piece = tester.getCenter(
    find.byKey(ValueKey('piece-${color.name}-$index')),
  );
  return (piece - board) / 20;
}

void main() {
  test('o caminho passa por todas as casas', () {
    const walk = Move(color: PlayerColor.red, pieceIndex: 0, from: 48, to: 53);
    expect(PieceMotion.path(walk), [48, 49, 50, 51, 52, 53]);
    expect(PieceMotion.of(walk), PieceMotion.step * 5 + PieceMotion.settle);

    const leave = Move(color: PlayerColor.red, pieceIndex: 0, from: -1, to: 0);
    expect(PieceMotion.path(leave), [-1, 0]);
    expect(PieceMotion.of(leave), PieceMotion.leaveBase + PieceMotion.settle);

    const capture = Move(
      color: PlayerColor.red,
      pieceIndex: 0,
      from: 0,
      to: 2,
      captures: [Capture(PlayerColor.yellow, 0)],
    );
    expect(
      PieceMotion.of(capture),
      PieceMotion.step + CaptureTiming.pin.duration,
      reason: 'o último passo já é do ataque',
    );
    expect(
      PieceMotion.of(capture, PieceCharacter.frog),
      CaptureTiming.frog.duration,
      reason: 'o sapo ataca de duas casas',
    );

    const finish = Move(
      color: PlayerColor.red,
      pieceIndex: 0,
      from: 54,
      to: 56,
    );
    expect(finish.finishes, isTrue);
    expect(
      PieceMotion.of(finish),
      PieceMotion.step * 2 + PieceMotion.finishGlow,
    );
  });

  testWidgets('a peça anda casa por casa até o destino', (tester) async {
    await tester.pumpWidget(
      _Host(
        stateWith({
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: [-1, -1, -1, -1],
        }),
      ),
    );
    final host = tester.state<HostState>(find.byType(_Host));
    host.show(
      stateWith({
        PlayerColor.red: [3, -1, -1, -1],
        PlayerColor.yellow: [-1, -1, -1, -1],
      }),
    );
    await tester.pump();

    Offset cell(int progress) =>
        BoardGeometry.pieceCenter(PlayerColor.red, 0, progress);

    // Meio do segundo passo: entre as casas 1 e 2, no alto do pulinho.
    await tester.pump(PieceMotion.step * 1.5);
    final mid = pieceCell(tester, PlayerColor.red, 0);
    final expected = Offset.lerp(cell(1), cell(2), 0.5)!;
    expect(mid.dx, closeTo(expected.dx, 0.05));
    expect(mid.dy, lessThan(expected.dy - 0.2));

    await tester.pumpAndSettle();
    final end = pieceCell(tester, PlayerColor.red, 0);
    expect(end.dx, closeTo(cell(3).dx, 0.01));
    expect(end.dy, closeTo(cell(3).dy, standing));
  });

  testWidgets('a capturada espera a outra chegar e volta para a base', (
    tester,
  ) async {
    // Amarelo na casa absoluta 2 = progresso 2 do vermelho.
    final yellowAt = (2 - PlayerColor.yellow.startSquare) % trackLength;
    await tester.pumpWidget(
      _Host(
        stateWith({
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: [yellowAt, -1, -1, -1],
        }),
      ),
    );
    final host = tester.state<HostState>(find.byType(_Host));
    host.show(
      stateWith({
        PlayerColor.red: [2, -1, -1, -1],
        PlayerColor.yellow: [-1, -1, -1, -1],
      }),
    );
    await tester.pump();

    final square = BoardGeometry.pieceCenter(PlayerColor.yellow, 0, yellowAt);
    await tester.pump(PieceMotion.step);
    var yellow = pieceCell(tester, PlayerColor.yellow, 0);
    expect(yellow.dx, closeTo(square.dx, 0.01), reason: 'ainda na casa');

    await tester.pumpAndSettle();
    yellow = pieceCell(tester, PlayerColor.yellow, 0);
    final base = BoardGeometry.pieceCenter(PlayerColor.yellow, 0, inBase);
    expect(yellow.dx, closeTo(base.dx, 0.01));
    expect(yellow.dy, closeTo(base.dy, standing));
  });

  test('a partida espera a animação antes da próxima jogada', () async {
    final controller = GameController(
      dice: ScriptedDice([6, 1, 1]),
      moveAnimation: (_) => const Duration(milliseconds: 200),
      players: [
        BotPlayer(name: 'A', color: PlayerColor.red, thinkTime: Duration.zero),
        BotPlayer(
          name: 'B',
          color: PlayerColor.yellow,
          thinkTime: Duration.zero,
        ),
      ],
    )..start();

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.history, hasLength(1)); // só saiu da base
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(controller.history.length, greaterThan(1));
    controller.dispose();
  });

  group('sons do movimento', () {
    Future<List<SoundEffect>> playMove(
      WidgetTester tester,
      Map<PlayerColor, List<int>> before,
      Map<PlayerColor, List<int>> after, {
      bool enabled = true,
    }) async {
      final player = RecordingPlayer();
      final settings = AppSettings(MemoryStore())..sounds = enabled;
      await tester.pumpWidget(
        _Host(
          stateWith(before),
          key: UniqueKey(),
          sounds: SoundEffects(settings, player),
        ),
      );
      tester.state<HostState>(find.byType(_Host)).show(stateWith(after));
      await tester.pumpAndSettle();
      return player.played;
    }

    const empty = [-1, -1, -1, -1];

    testWidgets('um som por casa percorrida', (tester) async {
      final played = await playMove(
        tester,
        {
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
        {
          PlayerColor.red: [3, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
      );
      expect(played, [SoundEffect.step, SoundEffect.step, SoundEffect.step]);
    });

    testWidgets('saída da base', (tester) async {
      final played = await playMove(
        tester,
        {PlayerColor.red: empty, PlayerColor.yellow: empty},
        {
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
      );
      expect(played, [SoundEffect.leave]);
    });

    testWidgets('captura e chegada ao centro', (tester) async {
      final yellowAt = (2 - PlayerColor.yellow.startSquare) % trackLength;
      var played = await playMove(
        tester,
        {
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: [yellowAt, -1, -1, -1],
        },
        {
          PlayerColor.red: [2, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
      );
      expect(played, [SoundEffect.step, SoundEffect.capture]);

      played = await playMove(
        tester,
        {
          PlayerColor.red: [54, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
        {
          PlayerColor.red: [56, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
      );
      expect(played, [SoundEffect.step, SoundEffect.finish]);
    });

    testWidgets('com os efeitos desligados, silêncio', (tester) async {
      final played = await playMove(
        tester,
        {
          PlayerColor.red: [0, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
        {
          PlayerColor.red: [3, -1, -1, -1],
          PlayerColor.yellow: empty,
        },
        enabled: false,
      );
      expect(played, isEmpty);
    });
  });
}
