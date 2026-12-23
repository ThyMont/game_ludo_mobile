import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_controller.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/online/online_match.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

/// Rede de mentira entre o app e o servidor: [frozen] faz a conexão morrer
/// sem avisar ninguém, como quando o celular troca de Wi-Fi ou dorme.
class FlakyNetwork {
  FlakyNetwork._(this._listener, this._port) {
    _listener.listen((client) async {
      _sockets.add(client);
      if (frozen) return;
      final server = await Socket.connect(InternetAddress.loopbackIPv4, _port);
      _sockets.add(server);
      _pipe(client, server);
      _pipe(server, client);
    });
  }

  static Future<FlakyNetwork> to(int port) async => FlakyNetwork._(
    await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    port,
  );

  final ServerSocket _listener;
  final int _port;
  final _sockets = <Socket>[];
  final _dead = <Socket>{};
  bool _frozen = false;

  bool get frozen => _frozen;
  set frozen(bool value) {
    _frozen = value;
    // As conexões que congelaram não voltam; só as novas funcionam.
    if (value) _dead.addAll(_sockets);
  }

  String get url => 'ws://127.0.0.1:${_listener.port}/ws';

  void _pipe(Socket from, Socket to) {
    unawaited(to.done.then((_) {}, onError: (Object _) {}));
    from.listen(
      (data) {
        if (!_dead.contains(from)) to.add(data);
      },
      onDone: () {
        if (!_dead.contains(from)) to.destroy();
      },
      onError: (Object _) {},
    );
  }

  Future<void> close() async {
    await _listener.close();
    for (final s in _sockets) {
      s.destroy();
    }
  }
}

Future<void> until(bool Function() test, {int seconds = 5}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (!test()) {
    if (DateTime.now().isAfter(end)) fail('tempo esgotado');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

class Table {
  Table(this.lobby, this.server, this.network, this.ana, this.bia);
  final Lobby lobby;
  final HttpServer server;
  final FlakyNetwork network;

  /// Passa pela rede ruim.
  final OnlineClient ana;
  final OnlineClient bia;

  static Future<Table> open({RoomTimings? timings}) async {
    final lobby = Lobby(
      random: Random(7),
      timings:
          timings ??
          const RoomTimings(
            botDelay: Duration(milliseconds: 5),
            turnTimeout: Duration(seconds: 30),
          ),
    );
    final server = await io.serve(
      buildHandler(lobby),
      InternetAddress.loopbackIPv4,
      0,
    );
    final network = await FlakyNetwork.to(server.port);
    final ana = OnlineClient(
      url: network.url,
      store: MemoryStore(),
      heartbeat: const Duration(milliseconds: 150),
      connectTimeout: const Duration(milliseconds: 300),
      retryDelays: const [Duration(milliseconds: 50)],
    );
    final bia = OnlineClient(
      url: 'ws://127.0.0.1:${server.port}/ws',
      store: MemoryStore(),
    );
    await ana.connect();
    await bia.connect();
    ana.createRoom(name: 'Ana', avatar: PlayerColor.red, players: 2);
    await until(() => ana.room != null);
    bia.joinRoom(code: ana.room!.code, name: 'Bia', avatar: PlayerColor.green);
    await until(() => ana.game != null && bia.game != null);
    return Table(lobby, server, network, ana, bia);
  }

  Room get room => lobby.rooms[ana.room!.code]!;

  Future<void> close() async {
    ana.dispose();
    bia.dispose();
    lobby.dispose();
    await network.close();
    await server.close(force: true);
  }
}

void autoplay(GameController c) {
  void act() {
    if (c.canRoll) {
      scheduleMicrotask(c.roll);
    } else if (c.selectableMoves.isNotEmpty) {
      final move = c.selectableMoves.first;
      scheduleMicrotask(() => c.pick(move));
    }
  }

  c.addListener(act);
  act();
}

void main() {
  test('conexão morta sem aviso: percebe, volta e o toque perdido não '
      'trava a partida', () async {
    final t = await Table.open();
    addTearDown(t.close);
    final match = OnlineMatch(t.ana);
    final biaMatch = OnlineMatch(t.bia);
    addTearDown(match.dispose);
    addTearDown(biaMatch.dispose);
    final biaController = biaMatch.createController();
    addTearDown(biaController.dispose);
    autoplay(biaController);
    biaController.start();

    var controller = match.createController();
    addTearDown(() => controller.dispose());
    var resyncs = 0;
    match.onResync = () {
      resyncs++;
      controller.dispose();
      controller = match.createController()..start();
    };
    controller.start();
    await until(() => controller.canRoll);

    t.network.frozen = true;
    controller.roll(); // este toque nunca chega ao servidor
    await until(() => t.ana.channelDown);
    t.network.frozen = false;
    await until(() => !t.ana.channelDown && resyncs > 0);
    await until(() => controller.canRoll);

    // Continua jogando até o fim.
    autoplay(controller);
    match.onResync = () => fail('não devia perder o passo de novo');
    await until(() => controller.state.isFinished, seconds: 40);
    expect(
      jsonEncode(controller.state.toJson()),
      jsonEncode(t.ana.game!.state.toJson()),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('servidor vivo e quieto: a conferida não derruba a conexão', () async {
    final t = await Table.open();
    addTearDown(t.close);
    var drops = 0;
    t.ana.addListener(() {
      if (t.ana.channelDown) drops++;
    });
    await Future<void>.delayed(const Duration(milliseconds: 900));
    t.ana.checkNow();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(drops, 0);
    expect(t.ana.error, isNull);
  });

  test('a sala sumiu do servidor: avisa em vez de ficar parada', () async {
    final t = await Table.open();
    addTearDown(t.close);
    t.room.dispose();
    t.lobby.rooms.clear();
    t.network.frozen = true;
    await until(() => t.ana.channelDown);
    t.network.frozen = false;
    await until(() => t.ana.matchLost);
    expect(t.ana.forfeited, isFalse);
    expect(OnlineClient.hasSavedSession(t.ana.store), isFalse);
  });

  for (final (name, size) in [
    ('retrato', const Size(360, 780)),
    ('paisagem', const Size(780, 360)),
  ]) {
    testWidgets('botão Retomar o controle devolve o lugar ($name)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);
      final t = (await tester.runAsync(
        () => Table.open(
          timings: const RoomTimings(
            botDelay: Duration(seconds: 30),
            turnTimeout: Duration(milliseconds: 60),
          ),
        ),
      ))!;
      // Ninguém joga: depois de três tempos esgotados, a máquina assume.
      Seat ana() => t.room.seats.first;
      await tester.runAsync(
        () => until(() => ana().away && t.ana.room!.seatOf(t.ana.me!)!.away),
      );

      final match = OnlineMatch(t.ana);
      await tester.pumpWidget(MaterialApp(home: GameScreen(online: match)));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final button = find.widgetWithText(FilledButton, 'Retomar o controle');
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.runAsync(
        () => until(() => !t.ana.room!.seatOf(t.ana.me!)!.away),
      );
      await tester.pump();
      expect(button, findsNothing);

      await tester.pumpWidget(const SizedBox());
      match.dispose();
      await tester.runAsync(t.close);
      await tester.pump(const Duration(seconds: 10));
    });
  }

  testWidgets('partida rápida perdida na queda: ao voltar, a tela explica', (
    tester,
  ) async {
    final t = (await tester.runAsync(Table.open))!;
    final match = OnlineMatch(t.ana);
    await tester.pumpWidget(MaterialApp(home: GameScreen(online: match)));
    await tester.pump();
    // O servidor recusa a volta: o lugar já contou como derrota.
    t.room.seats.first.forfeited = true;
    await tester.runAsync(() async {
      t.network.frozen = true;
      await until(() => t.ana.channelDown);
      t.network.frozen = false;
      await until(() => t.ana.forfeited);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Você perdeu a partida'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    match.dispose();
    await tester.runAsync(t.close);
    await tester.pump(const Duration(seconds: 10));
  });
}
