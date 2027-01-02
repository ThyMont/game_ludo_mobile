import 'dart:io';
import 'dart:math';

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

/// Encerra a partida da sala com a vitória de [winner].
void finish(Room room, PlayerColor winner) {
  room.state = GameState(
    players: room.state!.players,
    pieces: {
      for (final color in room.state!.players)
        color: color == winner
            ? List.filled(piecesPerPlayer, finishedProgress)
            : List.filled(piecesPerPlayer, inBase),
    },
    currentPlayerIndex: 0,
    phase: TurnPhase.finished,
    winner: winner,
  );
  room.phase = RoomPhase.finished;
  for (final seat in room.seats) {
    seat.peer!
      ..send(room.snapshot()!)
      ..send({'type': 'room', 'room': room.toJson()});
  }
}

void main() {
  testWidgets('convida pelo WhatsApp e joga a revanche na mesma sala', (
    tester,
  ) async {
    usePhone(tester);
    final lobby = Lobby(
      random: Random(3),
      timings: const RoomTimings(botDelay: Duration(seconds: 30)),
    );
    final server = (await tester.runAsync(
      () => io.serve(buildHandler(lobby), InternetAddress.loopbackIPv4, 0),
    ))!;
    addTearDown(() => server.close(force: true));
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

    bool shows(String text) => find.text(text).evaluate().isNotEmpty;

    await tester.pumpWidget(
      LudoApp(
        store: MemoryStore({
          'ludo.tutorialSeen': 'true',
          'ludo.online.server': url,
          'ludo.online.named': '1',
        }),
      ),
    );
    await tester.tap(find.text('Online'));
    await wait(() => shows('Criar sala'));
    await tester.ensureVisible(find.text('Criar sala'));
    await tester.tap(find.text('Criar sala'));
    await wait(() => shows('Convidar no WhatsApp'));
    final room = lobby.rooms.values.single;
    expect(room.capacity, 4);

    // Sem WhatsApp, o convite é copiado.
    await tester.tap(find.text('Convidar no WhatsApp'));
    await wait(() => shows('Convite copiado. É só colar na conversa.'));

    final bia = OnlineClient(url: url, store: MemoryStore());
    await tester.runAsync(bia.connect);
    bia.joinRoom(code: room.code, name: 'Bia', avatar: PlayerColor.green);
    await wait(() => shows('Bia'));
    await tester.ensureVisible(find.text('Começar agora'));
    await tester.pump();
    await tester.tap(find.text('Começar agora'));
    await wait(() => find.byType(GameScreen).evaluate().isNotEmpty);

    finish(room, room.seats.last.color);
    await wait(() => shows('Revanche'));
    expect(shows('Bia já quer a revanche'), isFalse);

    // A Bia pede primeiro; aqui aparece, sem sair do placar.
    await wait(() => bia.room!.canRematch && bia.room!.phase == 'finished');
    bia.rematch(name: 'Bia', avatar: PlayerColor.green);
    await wait(() => shows('Bia já quer a revanche'));
    expect(bia.rematching, isFalse);
    expect(bia.room!.readySeats, hasLength(1));

    await tester.tap(find.text('Revanche'));
    await wait(() => room.phase == RoomPhase.playing);
    await wait(
      () => find.byType(GameScreen).evaluate().isNotEmpty && !shows('Revanche'),
    );
    expect(lobby.rooms.values.single, room);
    expect(bia.game!.state.isFinished, isFalse);

    // Agora quem usa este aparelho pede primeiro e espera na sala.
    await tester.pump(const Duration(seconds: 1));
    finish(room, room.seats.first.color);
    await wait(() => shows('Revanche'));
    await tester.tap(find.text('Revanche'));
    await wait(() => shows(room.code));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsNothing);
    expect(find.text('Ainda vendo o placar'), findsOneWidget);
    expect(room.phase, RoomPhase.lobby);

    await tester.pumpWidget(const SizedBox());
    bia.dispose();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    lobby.dispose();
    await tester.pump(const Duration(seconds: 10));
  });

  test('revanche que já começou sem mim avisa e libera o app', () async {
    final lobby = Lobby();
    final server = await io.serve(
      buildHandler(lobby),
      InternetAddress.loopbackIPv4,
      0,
    );
    final url = 'ws://127.0.0.1:${server.port}/ws';
    Future<void> until(bool Function() test) async {
      for (var i = 0; i < 400 && !test(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(test(), isTrue);
    }

    final all = [
      for (var i = 0; i < 3; i++) OnlineClient(url: url, store: MemoryStore()),
    ];
    final [ana, bia, cid] = all;
    for (final c in all) {
      await c.connect();
    }
    ana.createRoom(name: 'Ana', avatar: PlayerColor.red, players: 3);
    await until(() => ana.room != null);
    final room = lobby.rooms.values.single;
    bia.joinRoom(code: room.code, name: 'Bia', avatar: PlayerColor.red);
    cid.joinRoom(code: room.code, name: 'Cid', avatar: PlayerColor.red);
    await until(() => all.every((c) => c.game != null));
    finish(room, room.seats.first.color);
    await until(() => all.every((c) => c.room!.phase == 'finished'));

    bia.rematch(name: 'Bia', avatar: PlayerColor.red);
    cid.rematch(name: 'Cid', avatar: PlayerColor.red);
    await until(() => bia.room!.readySeats.length == 2);
    bia.startNow();
    await until(() => cid.game != null);

    ana.rematch(name: 'Ana', avatar: PlayerColor.red);
    await until(() => ana.error != null);
    expect(ana.error, 'already_started');
    expect(ana.room, isNull);
    expect(ana.rematching, isFalse);
    ana.createRoom(name: 'Ana', avatar: PlayerColor.red, players: 2);
    await until(() => ana.room != null);

    for (final c in all) {
      c.dispose();
    }
    lobby.dispose();
    await server.close(force: true);
  });
}
