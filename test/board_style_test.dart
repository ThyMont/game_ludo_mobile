import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/app_settings.dart';
import 'package:ludo/ui/board_view.dart';
import 'package:ludo/ui/style/board_style.dart';
import 'package:material_ui/material_ui.dart';

import 'game_screen_test.dart' show usePhone;
import 'piece_motion_test.dart' show stateWith;

Widget _board(List<Move> moves) => MaterialApp(
  home: Center(
    child: SizedBox.square(
      dimension: 300,
      child: BoardView(
        state: stateWith({
          PlayerColor.red: [10, -1, -1, -1],
          PlayerColor.yellow: [-1, -1, -1, -1],
        }),
        selectableMoves: moves,
        onPick: (_) {},
      ),
    ),
  ),
);

const _move = Move(color: PlayerColor.red, pieceIndex: 0, from: 10, to: 14);

void main() {
  test('só estilos prontos são aceitos e guardados', () {
    final store = MemoryStore();
    final settings = AppSettings(store);
    expect(settings.boardStyle, BoardStyleId.classic);

    settings.boardStyle = BoardStyleId.candy;
    expect(settings.boardStyle, BoardStyleId.classic);

    store.write('ludo.boardStyle', 'candy');
    expect(AppSettings(store).boardStyle, BoardStyleId.classic);
    store.write('ludo.boardStyle', 'neon');
    expect(AppSettings(store).boardStyle, BoardStyleId.neon);
    store.write('ludo.boardStyle', 'wood');
    expect(AppSettings(store).boardStyle, BoardStyleId.wood);
    store.write('ludo.boardStyle', 'lixo');
    expect(AppSettings(store).boardStyle, BoardStyleId.classic);
  });

  testWidgets('configurações mostram os 4 estilos, Doce em breve', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    expect(find.text('ESTILO DO TABULEIRO'), findsOneWidget);
    for (final id in BoardStyleId.values) {
      expect(find.text(id.label), findsOneWidget);
    }
    expect(find.text('Em uso'), findsOneWidget);
    expect(find.text('Em breve'), findsNWidgets(2)); // Doce e Música

    // Tocar num estilo em breve não muda nada.
    await tester.tap(find.text('Doce'));
    await tester.pumpAndSettle();
    expect(find.text('Em uso'), findsOneWidget);
    expect(store.read('ludo.boardStyle'), isNull);

    // Madeira e Neon já podem ser escolhidos e ficam guardados.
    await tester.tap(find.text('Madeira'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.boardStyle'), 'wood');
    await tester.tap(find.text('Neon'));
    await tester.pumpAndSettle();
    expect(store.read('ludo.boardStyle'), 'neon');
  });

  testWidgets('a peça jogável pulsa e para quando não há escolha', (
    tester,
  ) async {
    await tester.pumpWidget(_board(const []));
    expect(tester.hasRunningAnimations, isFalse, reason: 'sem escolha');
    await tester.pumpWidget(_board(const [_move]));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(_board(const []));
    // A área de toque da peça volta ao tamanho normal em 200 ms.
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('com "remover animações" o anel fica parado', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_board(const [_move]));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('segurar a peça mostra a casa de destino', (tester) async {
    await tester.pumpWidget(_board(const [_move]));
    final piece = find.byKey(const ValueKey('piece-red-0'));
    final gesture = await tester.startGesture(tester.getCenter(piece));
    await tester.pump(const Duration(milliseconds: 600));

    final dynamic state = tester.state(find.byType(BoardView));
    expect(state.previewMove, _move);

    await gesture.up();
    await tester.pump();
    expect(state.previewMove, isNull);
  });

  test('cada estilo tem fundo próprio para o tema claro e o escuro', () {
    final wood = boardStyleFor(BoardStyleId.wood);
    final dark = wood.background(Brightness.dark);
    final light = wood.background(Brightness.light);
    expect(dark, isNotNull);
    expect(light, isNotNull);
    expect(dark!.shouldRepaint(light!), isTrue);
    final neon = boardStyleFor(BoardStyleId.neon);
    expect(neon.background(Brightness.light), isNotNull);
    final classic = boardStyleFor(BoardStyleId.classic);
    final classicDark = classic.background(Brightness.dark);
    expect(classicDark, isNotNull);
    expect(
      classicDark!.shouldRepaint(classic.background(Brightness.light)!),
      isTrue,
    );
  });
}
