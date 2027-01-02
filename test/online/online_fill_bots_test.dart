import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

import '../game_screen_test.dart' show usePhone;

const fillLabel = 'Completar com bots';

/// Cria a sala pela tela, Bia entra com o código e a partida começa, com ou
/// sem a chave ligada. [onScreen] é chamado em cada tela.
Future<Room> playRoom(
  WidgetTester tester, {
  required bool fill,
  Map<String, String> settings = const {},
  Widget Function(Widget app)? wrap,
  Future<void> Function(String screen)? onScreen,
}) async {
  final lobby = Lobby(
    timings: const RoomTimings(botDelay: Duration(seconds: 30)),
  );
  final server = (await tester.runAsync(
    () => io.serve(buildHandler(lobby), InternetAddress.loopbackIPv4, 0),
  ))!;
  final url = 'ws://127.0.0.1:${server.port}/ws';
  Future<void> wait(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done(), isTrue);
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 400));
  }

  final app = LudoApp(
    store: MemoryStore({
      'ludo.online.server': url,
      'ludo.tutorialSeen': 'true',
      'ludo.online.named': '1',
      'ludo.language': 'pt',
      ...settings,
    }),
  );
  await tester.pumpWidget(wrap?.call(app) ?? app);
  await tester.pump(const Duration(seconds: 1));
  await tap(find.text('Online'));
  await wait(() => find.text('Criar sala').evaluate().isNotEmpty);
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(SegmentedButton<int>), findsNothing);
  await onScreen?.call('menu');
  await tap(find.text('Criar sala'));
  await wait(() => lobby.rooms.isNotEmpty);
  final room = lobby.rooms.values.single;
  expect(room.capacity, 4);

  if (fill) {
    // Sozinho, avisa que falta um amigo.
    await wait(() => find.text(fillLabel).evaluate().isNotEmpty);
    await tap(find.text(fillLabel));
    await wait(
      () => find.textContaining('Falta pelo menos 1').evaluate().isNotEmpty,
    );
    await tap(find.text(fillLabel));
    await wait(() => find.text('Bot').evaluate().isEmpty);
  }

  final bia = OnlineClient(url: url, store: MemoryStore());
  await tester.runAsync(bia.connect);
  bia.joinRoom(code: room.code, name: 'Bia', avatar: PlayerColor.green);
  await wait(() => find.text('Bia').evaluate().isNotEmpty);
  await tester.pump(const Duration(seconds: 1));
  await onScreen?.call('desligada');
  if (fill) {
    await tap(find.text(fillLabel));
    await wait(() => find.text('Bot').evaluate().length == 2);
    await wait(() => bia.room!.fillBots!); // os convidados também veem
  }
  await tester.pump(const Duration(seconds: 1));
  await onScreen?.call(fill ? 'ligada' : 'sala');
  await tap(find.text(fill ? 'Começar com 2 bots' : 'Começar agora'));
  await wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
  await tester.pump(const Duration(seconds: 1));
  await onScreen?.call('partida');

  await tester.pumpWidget(const SizedBox());
  bia.dispose();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  lobby.dispose();
  await tester.runAsync(() => server.close(force: true));
  await tester.pump(const Duration(seconds: 10));
  return room;
}

void main() {
  // As letras do app: as dos testes são maiores e mudariam as medidas.
  setUpAll(() async {
    for (final font in ['Nunito', 'Fredoka']) {
      final bytes = File('assets/fonts/$font.ttf').readAsBytesSync();
      final loader = FontLoader(font)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });

  for (final (fill, players) in [(true, 4), (false, 2)]) {
    testWidgets('sala com 2 pessoas, chave $fill: $players jogam', (
      tester,
    ) async {
      usePhone(tester);
      final room = await playRoom(tester, fill: fill);
      expect(room.state!.players, hasLength(players));
    });
  }

  // A área útil de um celular comum, já sem as barras do sistema.
  for (final size in const [Size(384, 724), Size(775, 366)]) {
    testWidgets('a sala inteira cabe na tela, sem rolar: $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      await playRoom(
        tester,
        fill: true,
        onScreen: (screen) async {
          if (screen != 'ligada') return;
          for (final text in [
            'Convidar no WhatsApp',
            fillLabel,
            'Começar com 2 bots',
            'Sair da sala',
          ]) {
            expect(find.text(text).hitTestable(), findsOneWidget);
          }
          // Sem encolher: o botão continua com o tamanho normal.
          final start = tester.getRect(
            find.widgetWithText(FilledButton, 'Começar com 2 bots'),
          );
          expect(start.height, greaterThan(50));
          expect(start.bottom, lessThanOrEqualTo(size.height));
        },
      );
    });
  }

  // No tablet a sala cresce para aproveitar a tela, sem sair dela.
  for (final size in const [Size(960, 1480), Size(1536, 904)]) {
    testWidgets('a sala cresce no tablet: $size', (tester) async {
      tester.view.devicePixelRatio = 1.5;
      tester.view.physicalSize = size * 1.5;
      addTearDown(tester.view.reset);
      await playRoom(
        tester,
        fill: true,
        onScreen: (screen) async {
          if (screen != 'ligada') return;
          final start = tester.getRect(
            find.widgetWithText(FilledButton, 'Começar com 2 bots'),
          );
          expect(start.height, greaterThan(70));
          expect(
            (Offset.zero & size).contains(start.topLeft) &&
                (Offset.zero & size).contains(start.bottomRight),
            isTrue,
          );
          expect(find.text('Sair da sala').hitTestable(), findsOneWidget);
          expect(
            find.text('Convidar no WhatsApp').hitTestable(),
            findsOneWidget,
          );
        },
      );
    });
  }

  test('servidor antigo não anuncia os bots: a chave não aparece', () {
    final json = Room('K7QX', 4).toJson()..remove('fillBots');
    expect(OnlineRoom.fromJson(json).fillBots, isNull);
  });
}
