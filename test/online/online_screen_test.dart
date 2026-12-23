import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/l10n/nicknames.dart';
import 'package:ludo/l10n/strings.dart';
import 'package:ludo/main.dart';
import 'package:ludo/progress/profile.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/online_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

/// Da tela inicial até a partida rápida, com o servidor de verdade.
void main() {
  testWidgets('Online > Partida rápida abre a partida com 4 jogadores', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.75;
    tester.view.physicalSize = const Size(392, 850) * 2.75;
    addTearDown(tester.view.reset);

    final server = (await tester.runAsync(
      () => io.serve(
        buildHandler(
          Lobby(
            random: Random(5),
            queueFill: const Duration(milliseconds: 30),
            botNames: const ['Lulu', 'Biel', 'Duda'],
            timings: const RoomTimings(botDelay: Duration(seconds: 30)),
          ),
        ),
        InternetAddress.loopbackIPv4,
        0,
      ),
    ))!;
    addTearDown(() => server.close(force: true));
    final store = MemoryStore({
      'ludo.tutorialSeen': 'true',
      'ludo.online.server': 'ws://127.0.0.1:${server.port}/ws',
    });

    Future<void> wait(bool Function() done) async {
      for (var i = 0; i < 200 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
    }

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Online'));
    await settle();
    expect(find.byType(OnlineScreen), findsOneWidget);

    // Na primeira vez pergunta o nome, já com o apelido automático.
    expect(find.text('Como quer ser chamado?'), findsOneWidget);
    final field = find.byKey(const ValueKey('askNameField'));
    final auto = ProfileStore(store).profile.id;
    expect(
      tester.widget<TextField>(field).controller!.text,
      autoNickname(AppLanguage.pt, auto),
    );
    await tester.enterText(field, 'Thy');
    await tester.tap(find.text('Pronto'));
    await settle();
    expect(find.text('Como quer ser chamado?'), findsNothing);
    expect(ProfileStore(store).profile.nickname, 'Thy');
    expect(store.read('ludo.online.named'), '1');

    await wait(() => find.text('Partida rápida').evaluate().isNotEmpty);
    expect(find.text('Sala com amigos'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Partida rápida'));
    await wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(GameScreen), findsOneWidget);
    // Os bots aparecem com nome de gente.
    for (final name in ['Lulu', 'Biel', 'Duda']) {
      // No cartão do jogador e na base dele no tabuleiro.
      expect(find.text(name), findsNWidgets(2));
    }
    expect(store.read('ludo.online.session'), isNotNull);

    // Sair pela bandeira: na partida rápida avisa que conta como derrota.
    await tester.tap(find.byTooltip('Desistir da partida'));
    await settle();
    expect(find.textContaining('conta como derrota'), findsOneWidget);
    await tester.tap(find.text('Sair'));
    await settle();
    expect(find.byType(GameScreen), findsNothing);
    expect(store.read('ludo.online.session'), isNull);
    // Volta ao menu e não pode haver nada pendente.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
  });

  testWidgets('sem servidor, a tela Online só avisa que está indisponível', (
    tester,
  ) async {
    final store = MemoryStore({
      'ludo.tutorialSeen': 'true',
      'ludo.online.server': 'ws://127.0.0.1:9/ws',
      'ludo.online.named': '1',
    });
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Online'));
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (find.text('Servidor indisponível no momento').evaluate().isNotEmpty) {
        break;
      }
    }
    expect(find.text('Servidor indisponível no momento'), findsOneWidget);
    // Nada de campo de endereço nem botões: só o aviso.
    Finder inScreen(Type type) => find.descendant(
      of: find.byType(OnlineScreen),
      matching: find.byType(type),
    );
    expect(inScreen(TextField), findsNothing);
    expect(inScreen(FilledButton), findsNothing);
    // Já respondeu o nome antes: não pergunta de novo.
    expect(find.text('Como quer ser chamado?'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
