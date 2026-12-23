import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

Future<HttpServer> serve(Lobby lobby) =>
    io.serve(buildHandler(lobby), InternetAddress.loopbackIPv4, 0);

String urlOf(HttpServer server) => 'ws://127.0.0.1:${server.port}/ws';

Future<void> until(bool Function() test) async {
  final end = DateTime.now().add(const Duration(seconds: 5));
  while (!test()) {
    if (DateTime.now().isAfter(end)) fail('tempo esgotado');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  test('sair da sala de espera e voltar mantém o lugar', () async {
    final lobby = Lobby();
    final server = await serve(lobby);
    final store = MemoryStore();
    final ana = OnlineClient(url: urlOf(server), store: store);
    await ana.connect();
    ana.createRoom(name: 'Ana', avatar: PlayerColor.red, players: 3);
    await until(() => ana.room != null);
    final code = ana.room!.code;
    ana.dispose(); // o Android encerrou o app em segundo plano
    await until(() => lobby.rooms[code]!.isEmpty);

    final volta = OnlineClient(url: urlOf(server), store: store);
    await volta.connect();
    await until(() => volta.room != null);
    expect(volta.room!.code, code);
    expect(volta.room!.seats.single.name, 'Ana');
    expect(volta.error, isNull);

    volta.dispose();
    lobby.dispose();
    await server.close(force: true);
  });

  test('lugar liberado por demora vira aviso', () async {
    final lobby = Lobby(
      timings: const RoomTimings(lobbyGrace: Duration(milliseconds: 20)),
    );
    final server = await serve(lobby);
    final store = MemoryStore();
    final ana = OnlineClient(url: urlOf(server), store: store);
    await ana.connect();
    ana.createRoom(name: 'Ana', avatar: PlayerColor.red, players: 3);
    await until(() => ana.room != null);
    final room = lobby.rooms[ana.room!.code]!;
    ana.dispose();
    await until(() => room.seats.isEmpty);

    final volta = OnlineClient(url: urlOf(server), store: store);
    await volta.connect();
    await until(() => volta.error != null);
    expect(volta.error, 'seat_lost');
    expect(volta.savedSession, isNull);

    volta.dispose();
    lobby.dispose();
    await server.close(force: true);
  });

  test('perdeu por ausência e joga outra em seguida', () async {
    final lobby = Lobby(
      queueFill: const Duration(milliseconds: 20),
      timings: const RoomTimings(
        botDelay: Duration(milliseconds: 1),
        turnTimeout: Duration(milliseconds: 10),
      ),
    );
    final server = await serve(lobby);
    final ana = OnlineClient(url: urlOf(server), store: MemoryStore());
    await ana.connect();
    ana.quickMatch(name: 'Ana', avatar: PlayerColor.red);
    await until(() => ana.forfeited);
    final first = ana.room!.code;
    ana.finishRoom(); // fechou o aviso de derrota
    ana.quickMatch(name: 'Ana', avatar: PlayerColor.red);
    await until(() => ana.room != null);
    expect(ana.room!.code, isNot(first));
    expect(ana.error, isNull);

    ana.dispose();
    lobby.dispose();
    await server.close(force: true);
  });

  testWidgets('app antigo vê o aviso para atualizar', (tester) async {
    final lobby = Lobby(minProtocol: onlineProtocol + 1);
    final server = (await tester.runAsync(() => serve(lobby)))!;
    addTearDown(() => server.close(force: true));
    await tester.pumpWidget(
      LudoApp(
        store: MemoryStore({
          'ludo.tutorialSeen': 'true',
          'ludo.online.server': urlOf(server),
          'ludo.online.named': '1',
        }),
      ),
    );
    await tester.tap(find.text('Online'));
    final notice = find.text('Atualize o V-Ludo para jogar online');
    for (var i = 0; i < 100 && notice.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(notice, findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Abrir a Play Store'),
      findsOneWidget,
    );
    expect(find.text('Partida rápida'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    // A conexão termina de fechar.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    lobby.dispose();
  });
}
