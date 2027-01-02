import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/brand/logo.dart';
import 'package:ludo/ui/profile_widgets.dart';
import 'package:ludo/ui/splash_screen.dart';
import 'package:material_ui/material_ui.dart';

const _question = 'Qual é a cor do seu peão?';

Future<void> _open(WidgetTester tester, KeyValueStore store) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(LudoApp(store: store, showSplash: true));
  await tester.pump(SplashScreen.duration);
  await tester.pumpAndSettle();
}

/// A cor marcada na pergunta.
PlayerColor _marked(WidgetTester tester) => tester
    .widgetList<PawnOption>(find.byType(PawnOption))
    .singleWhere((option) => option.selected)
    .color;

PlayerColor _colorIn(KeyValueStore store) => ProfileStore(store).profile.avatar;

void main() {
  // Com a letra de verdade: a dos testes é larga demais para medir a tela.
  setUpAll(() async {
    for (final font in ['Nunito', 'Fredoka']) {
      final bytes = File('assets/fonts/$font.ttf').readAsBytesSync();
      await (FontLoader(
        font,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  testWidgets('a primeira abertura pergunta a cor, uma vez só', (tester) async {
    final store = MemoryStore();
    await _open(tester, store);
    expect(find.text(_question), findsOneWidget);
    expect(find.text('Jogo local'), findsNothing);

    await tester.tap(find.text('Azul'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(find.text('Jogo local'), findsOneWidget);
    expect(_colorIn(store), PlayerColor.blue);

    // O convite do tutorial já vem na cor escolhida.
    await tester.tap(find.text('Jogo local'));
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<GameMascot>(find.byType(GameMascot)).last.color,
      PlayerColor.blue,
    );

    await _open(tester, store);
    expect(find.text(_question), findsNothing);
    expect(find.text('Jogo local'), findsOneWidget);
  });

  testWidgets('dá para seguir com a cor já marcada', (tester) async {
    final store = MemoryStore();
    await _open(tester, store);
    final marked = _marked(tester);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(find.text('Jogo local'), findsOneWidget);
    expect(_colorIn(store), marked);
    await _open(tester, store);
    expect(find.text(_question), findsNothing);
  });

  testWidgets('a cor já marcada é sorteada entre as quatro', (tester) async {
    // Com 80 sorteios, a chance de faltar uma cor é de uma em bilhões.
    final seen = <PlayerColor>{};
    for (var i = 0; i < 80; i++) {
      await _open(tester, MemoryStore());
      seen.add(_marked(tester));
    }
    expect(seen, PlayerColor.values.toSet());
  });

  testWidgets('fechar o app sem responder pergunta de novo', (tester) async {
    final store = MemoryStore();
    await _open(tester, store);
    await _open(tester, store);
    expect(find.text(_question), findsOneWidget);
  });

  group('não pergunta a quem atualizou o app e', () {
    testWidgets('já foi jogar', (tester) async {
      await _open(tester, MemoryStore({'ludo.tutorialSeen': 'true'}));
      expect(find.text(_question), findsNothing);
    });

    testWidgets('tem partida salva', (tester) async {
      final store = MemoryStore();
      await GameSaves(store).save(
        SavedGame(
          setup: LocalGameSetup.standard,
          state: GameState.initial(PlayerColor.values),
        ),
      );
      await _open(tester, store);
      expect(find.text(_question), findsNothing);
    });

    testWidgets('já mudou o perfil', (tester) async {
      final store = MemoryStore();
      ProfileStore(store).update(nickname: 'Ana');
      await _open(tester, store);
      expect(find.text(_question), findsNothing);
    });
  });

  for (final language in ['pt', 'en', 'es', 'fr']) {
    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(640, 360),
      Size(915, 412),
    ]) {
      testWidgets('cabe sem rolar: $language $size', (tester) async {
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = size * 2;
        addTearDown(tester.view.reset);
        await _open(
          tester,
          MemoryStore({'ludo.language': language, 'ludo.textSize': 'large'}),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
        for (final state in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        )) {
          expect(state.position.maxScrollExtent, moreOrLessEquals(0));
        }
      });
    }
  }
}
