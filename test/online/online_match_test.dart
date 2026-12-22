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
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

/// Partida online de ponta a ponta: servidor de verdade (na memória, numa
/// porta livre) e dois aparelhos com o controlador do app.
void main() {
  late HttpServer server;
  late String url;

  setUp(() async {
    final lobby = Lobby(
      random: Random(7),
      timings: const RoomTimings(
        botDelay: Duration(milliseconds: 5),
        turnTimeout: Duration(seconds: 30),
      ),
    );
    server = await io.serve(
      buildHandler(lobby),
      InternetAddress.loopbackIPv4,
      0,
    );
    url = 'ws://127.0.0.1:${server.port}/ws';
  });

  tearDown(() => server.close(force: true));

  Future<void> until(bool Function() test, {int seconds = 5}) async {
    final end = DateTime.now().add(Duration(seconds: seconds));
    while (!test()) {
      if (DateTime.now().isAfter(end)) fail('tempo esgotado');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  /// Joga sozinho pelo aparelho: rola quando pode e escolhe a primeira peça.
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

  test(
    'dois aparelhos jogam uma partida inteira e ficam iguais ao servidor',
    () async {
      // Os dois preferem vermelho e se veem de vermelho na mesma partida.
      final a = OnlineClient(
        url: url,
        store: MemoryStore(),
        preferredColor: () => PlayerColor.red,
      );
      final b = OnlineClient(
        url: url,
        store: MemoryStore(),
        preferredColor: () => PlayerColor.red,
      );
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await a.connect();
      await b.connect();

      a.createRoom(name: 'Ana', avatar: PlayerColor.blue, players: 2);
      await until(() => a.room != null);
      b.joinRoom(code: a.room!.code, name: 'Bia', avatar: PlayerColor.green);
      await until(() => a.game != null && b.game != null);
      expect(a.me, PlayerColor.red);
      expect(b.me, PlayerColor.red);
      // Cada um vê o outro no canto oposto, de amarelo.
      const rival = PlayerColor.yellow;
      expect(a.room!.seatOf(PlayerColor.red)!.name, 'Ana');
      expect(a.room!.seatOf(rival)!.name, 'Bia');
      expect(b.room!.seatOf(PlayerColor.red)!.name, 'Bia');
      expect(b.room!.seatOf(rival)!.name, 'Ana');
      expect(a.room!.host, PlayerColor.red);
      expect(b.room!.host, rival);

      final ma = OnlineMatch(a);
      final mb = OnlineMatch(b);
      addTearDown(ma.dispose);
      addTearDown(mb.dispose);
      final ca = ma.createController();
      final cb = mb.createController();
      addTearDown(ca.dispose);
      addTearDown(cb.dispose);
      // O outro jogador aparece com o apelido dele e o mascote na cor em que
      // está nesta tela.
      final bia = ca.players.firstWhere((p) => p.color == rival);
      expect(bia.nickname, 'Bia');
      expect(bia.avatar, rival);
      autoplay(ca);
      autoplay(cb);
      ca.start();
      cb.start();

      await until(
        () => ca.state.isFinished && cb.state.isFinished,
        seconds: 60,
      );
      expect(jsonEncode(ca.state.toJson()), jsonEncode(a.game!.state.toJson()));
      expect(jsonEncode(cb.state.toJson()), jsonEncode(b.game!.state.toJson()));
      // A mesma partida: o que um vê de vermelho o outro vê de amarelo.
      expect(ca.state.pieces[PlayerColor.red], cb.state.pieces[rival]);
      expect(ca.state.pieces[rival], cb.state.pieces[PlayerColor.red]);
      expect(ca.winner?.name, cb.winner?.name);
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );

  test('partida rápida: bots completam a mesa e o app mostra todos', () async {
    await server.close(force: true);
    final lobby = Lobby(
      random: Random(3),
      queueFill: const Duration(milliseconds: 50),
      timings: const RoomTimings(botDelay: Duration(milliseconds: 5)),
    );
    server = await io.serve(
      buildHandler(lobby),
      InternetAddress.loopbackIPv4,
      0,
    );
    final client = OnlineClient(
      url: 'ws://127.0.0.1:${server.port}/ws',
      store: MemoryStore(),
    );
    addTearDown(client.dispose);
    await client.connect();
    client.quickMatch(name: 'Ana', avatar: PlayerColor.red);
    await until(() => client.game != null);
    expect(client.room!.quick, isTrue);
    expect(client.room!.seats, hasLength(4));
    // Os bots parecem pessoas: nenhum aparece como "máquina jogando".
    expect(client.room!.seats.where((s) => s.replacedByBot), isEmpty);
    // Na vez da pessoa aparece o prazo da jogada (15 s).
    await until(() => client.turnDeadline != null);
    expect(
      client.turnDeadline!.difference(DateTime.now()).inSeconds,
      inInclusiveRange(13, 15),
    );
  });

  test('ao reabrir, volta para a mesma sala com o lugar guardado', () async {
    final store = MemoryStore();
    final a = OnlineClient(
      url: url,
      store: store,
      preferredColor: () => PlayerColor.blue,
    );
    final b = OnlineClient(url: url, store: MemoryStore());
    addTearDown(b.dispose);
    await a.connect();
    await b.connect();
    a.createRoom(name: 'Ana', avatar: PlayerColor.blue, players: 2);
    await until(() => a.room != null);
    final code = a.room!.code;
    expect(a.me, PlayerColor.blue);
    b.joinRoom(code: code, name: 'Bia', avatar: PlayerColor.green);
    await until(() => a.game != null);
    expect(OnlineClient.hasSavedSession(store), isTrue);
    a.dispose(); // fechou o app

    // Trocou a cor preferida enquanto estava fora: volta na nova.
    final again = OnlineClient(
      url: url,
      store: store,
      preferredColor: () => PlayerColor.green,
    );
    addTearDown(again.dispose);
    await again.connect();
    await until(() => again.game != null);
    expect(again.room!.code, code);
    expect(again.me, PlayerColor.green);
    expect(again.room!.seatOf(PlayerColor.green)!.name, 'Ana');
  });

  test('sair da partida rápida esquece a sala', () async {
    final store = MemoryStore();
    await server.close(force: true);
    final lobby = Lobby(
      queueFill: const Duration(milliseconds: 20),
      timings: const RoomTimings(botDelay: Duration(milliseconds: 5)),
    );
    server = await io.serve(
      buildHandler(lobby),
      InternetAddress.loopbackIPv4,
      0,
    );
    final client = OnlineClient(
      url: 'ws://127.0.0.1:${server.port}/ws',
      store: store,
    );
    addTearDown(client.dispose);
    await client.connect();
    client.quickMatch(name: 'Ana', avatar: PlayerColor.red);
    await until(() => client.game != null);
    client.leave();
    expect(client.room, isNull);
    expect(OnlineClient.hasSavedSession(store), isFalse);
  });
}
