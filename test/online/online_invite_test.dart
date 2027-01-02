import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/invites.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/first_color_screen.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/home_screen.dart';
import 'package:ludo/ui/online_screen.dart';
import 'package:ludo/ui/splash_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

import '../game_screen_test.dart' show usePhone;
import 'online_rematch_test.dart' show finish;

/// Uma sala da Ana no servidor, e o app de quem recebeu o convite.
class InviteScene {
  InviteScene(this.tester, this.lobby, this.server, this.ana);
  final WidgetTester tester;
  final Lobby lobby;
  final HttpServer server;
  final OnlineClient ana;

  static Future<InviteScene> open(
    WidgetTester tester, {
    int players = 3,
  }) async {
    usePhone(tester);
    final lobby = Lobby(
      random: Random(3),
      timings: const RoomTimings(botDelay: Duration(seconds: 30)),
    );
    final server = (await tester.runAsync(
      () => io.serve(buildHandler(lobby), InternetAddress.loopbackIPv4, 0),
    ))!;
    final ana = OnlineClient(
      url: 'ws://127.0.0.1:${server.port}/ws',
      store: MemoryStore(),
    );
    final scene = InviteScene(tester, lobby, server, ana);
    await tester.runAsync(ana.connect);
    ana.createRoom(name: 'Ana', avatar: PlayerColor.red, players: players);
    await scene.wait(() => ana.room != null);
    return scene;
  }

  Room get room => lobby.rooms[ana.room!.code]!;

  MemoryStore store([Map<String, String> extra = const {}]) => MemoryStore({
    'ludo.online.server': ana.url,
    'ludo.tutorialSeen': 'true',
    'ludo.online.named': '1',
    ...extra,
  });

  Invites invites([String? code]) {
    final invites = Invites(code);
    addTearDown(invites.dispose);
    return invites;
  }

  Future<void> wait(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done(), isTrue);
  }

  bool shows(String text) => find.text(text).evaluate().isNotEmpty;

  /// O Android entrega o link com o app já aberto.
  Future<void> tapLink(String code) => tapPath('sala/$code');

  Future<void> tapPath(String path) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {
          'location': 'https://vludo.com.br/$path',
          'state': null,
        }),
      ),
      (_) {},
    );
    await tester.pump();
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    ana.dispose();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    lobby.dispose();
    await tester.runAsync(() => server.close(force: true));
    await tester.pump(const Duration(seconds: 10));
  }
}

void main() {
  test('lê e monta os links', () {
    String? code(String link) => Invites.codeIn(Uri.parse(link));
    expect(code('https://vludo-server.fly.dev/sala/K7QX'), 'K7QX');
    expect(code('/sala/k7qx'), 'K7QX');
    expect(code('https://vludo-server.fly.dev/app/?sala=K7QX#/'), 'K7QX');
    for (final other in ['/', '/sala/', '/sala/K7Q', '/sala/K7QX/x', '/app/']) {
      expect(code(other), isNull, reason: other);
    }
    expect(
      '${Invites.link('wss://vludo-server.fly.dev/ws', 'K7QX')}',
      'https://vludo-server.fly.dev/sala/K7QX',
    );
    expect(
      '${Invites.link('wss://vludo-server.fly.dev/ws', 'K7QX', base: 'https://vludo.com.br')}',
      'https://vludo.com.br/sala/K7QX',
    );
    expect(
      '${Invites.link('ws://192.168.1.16:8080/ws', 'K7QX')}',
      'http://192.168.1.16:8080/sala/K7QX',
    );
  });

  testWidgets('o link /play mantém a tela em que o app estava', (tester) async {
    final s = await InviteScene.open(tester);
    await tester.pumpWidget(LudoApp(store: s.store()));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pump(const Duration(seconds: 1));
    final before = tester.state<NavigatorState>(find.byType(Navigator).first);
    final routes = find.byType(HomeScreen, skipOffstage: false);
    expect(routes, findsOneWidget);
    for (final path in ['play', 'play/']) {
      await s.tapPath(path);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(routes, findsOneWidget);
    expect(before.canPop(), isTrue);
    await s.close();
  });

  testWidgets('aberto pelo convite, entra direto na sala', (tester) async {
    final s = await InviteScene.open(tester);
    await tester.pumpWidget(
      LudoApp(store: s.store(), invites: s.invites(s.room.code)),
    );
    await s.wait(() => s.room.seats.length == 2);
    await s.wait(() => s.shows(s.room.code));
    expect(find.byType(OnlineScreen), findsOneWidget);

    // Voltar ao menu não traz o convite de novo.
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(OnlineScreen), findsNothing);
    await s.close();
  });

  testWidgets('link que chega antes da primeira tela não se perde', (
    tester,
  ) async {
    final s = await InviteScene.open(tester);
    final invites = s.invites()..listen();
    await s.tapLink(s.room.code);
    await tester.pumpWidget(LudoApp(store: s.store(), invites: invites));
    await s.wait(() => s.room.seats.length == 2);
    await s.close();
  });

  testWidgets('primeira vez: cor e nome antes, sem perder o convite', (
    tester,
  ) async {
    final s = await InviteScene.open(tester);
    await tester.pumpWidget(
      LudoApp(
        store: MemoryStore({'ludo.online.server': s.ana.url}),
        showSplash: true,
        invites: s.invites(s.room.code),
      ),
    );
    await tester.pump(SplashScreen.duration);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FirstColorScreen), findsOneWidget);
    await tester.tap(find.text('Azul'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Começar'));
    await s.wait(() => s.shows('Como quer ser chamado?'));
    expect(s.room.seats, hasLength(1));
    await tester.enterText(find.byKey(const ValueKey('askNameField')), 'Bia');
    await tester.tap(find.text('Pronto'));
    await s.wait(() => s.room.seats.length == 2);
    expect(s.room.seats.last.name, 'Bia');
    await s.close();
  });

  testWidgets('no meio de uma partida local, vai para a sala', (tester) async {
    final s = await InviteScene.open(tester);
    final store = s.store();
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Jogo local'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Iniciar partida'));
    await s.wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
    await s.tapLink(s.room.code);
    await s.wait(() => s.room.seats.length == 2);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsNothing);
    expect(store.read('ludo.savedGame'), isNotNull);
    await s.close();
  });

  testWidgets('em outra sala avisa; no placar, troca de sala', (tester) async {
    final s = await InviteScene.open(tester);
    final code = s.room.code;
    await tester.pumpWidget(LudoApp(store: s.store()));
    await tester.tap(find.text('Online'));
    await s.wait(() => s.shows('Criar sala'));
    await tester.ensureVisible(find.text('Criar sala'));
    await tester.tap(find.text('Criar sala'));
    await s.wait(() => s.shows('Sair da sala'));
    final mine = s.lobby.rooms.values.firstWhere((r) => r != s.room);

    await s.tapLink(code);
    await s.wait(
      () => s.shows('Você já está em uma sala. Saia dela para usar o convite.'),
    );
    expect(s.room.seats, hasLength(1));

    final bia = OnlineClient(url: s.ana.url, store: MemoryStore());
    await tester.runAsync(bia.connect);
    bia.joinRoom(code: mine.code, name: 'Bia', avatar: PlayerColor.green);
    await s.wait(() => s.shows('Bia'));
    await tester.ensureVisible(find.text('Começar agora'));
    await tester.pump();
    await tester.tap(find.text('Começar agora'));
    await s.wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
    finish(mine, mine.seats.last.color);
    await s.wait(() => s.shows('Revanche'));
    await s.tapLink(code);
    await s.wait(() => s.room.seats.length == 2);
    await s.wait(() => s.shows(code));
    bia.dispose();
    await s.close();
  });

  testWidgets('sala encerrada: avisa e deixa no menu do Online', (
    tester,
  ) async {
    final s = await InviteScene.open(tester);
    await tester.pumpWidget(
      LudoApp(store: s.store(), invites: s.invites('ZZZZ')),
    );
    await s.wait(() => s.shows('Sala não encontrada. Confira o código.'));
    expect(find.text('Criar sala'), findsOneWidget);
    await s.close();
  });
}
