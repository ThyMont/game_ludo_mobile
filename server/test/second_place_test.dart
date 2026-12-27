import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:vludo_engine/vludo_engine.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

const _f = finishedProgress;

void main() {
  const timings = RoomTimings(
    botDelay: Duration(seconds: 1),
    turnTimeout: Duration(seconds: 30),
  );
  late Lobby lobby;
  setUp(() => lobby = Lobby(random: Random(5), timings: timings));
  tearDown(() => lobby.dispose());

  Player join([int protocol = onlineProtocol]) =>
      Player(lobby)..say({'type': 'hello', 'protocol': protocol});

  /// Sala de amigos com 3 pessoas jogando.
  (List<Player>, Room) table({int lastProtocol = onlineProtocol}) {
    final all = [join(), join(), join(lastProtocol)];
    all.first.say({'type': 'create', 'name': 'P0', 'players': 3});
    for (final (i, p) in all.indexed.skip(1)) {
      p.say({'type': 'join', 'code': all.first.code, 'name': 'P$i'});
    }
    return (all, lobby.rooms[all.first.code]!);
  }

  /// [winner] leva a última peça ao centro.
  void win(Room room, Player winner) {
    final color = PlayerColor.values.byName(winner.color);
    final players = room.state!.players;
    // Um 6 basta de qualquer das casas possíveis: repete até cair o valor.
    for (var i = 0; i < 500 && room.state!.winner == null; i++) {
      room.state = GameState(
        players: players,
        pieces: {
          for (final c in players)
            c: c == color ? [_f, _f, _f, 55] : [_f, 5, 6, 7],
        },
        currentPlayerIndex: players.indexOf(color),
        phase: TurnPhase.awaitingRoll,
      );
      winner.say({'type': 'roll'});
      if (room.state!.phase == TurnPhase.awaitingMove &&
          room.state!.currentPlayer == color) {
        winner.say({'type': 'move', 'piece': 3});
      }
    }
    expect(room.state!.winner, color);
  }

  test('a partida segue sem quem ganhou, que continua assistindo', () {
    fakeAsync((async) {
      final (all, room) = table();
      win(room, all.first);
      expect(room.phase, RoomPhase.playing);
      expect(room.state!.currentPlayer.name, isNot(all.first.color));
      final before = all.first.peer.all('game').length;
      async.elapse(const Duration(seconds: 40));
      expect(all.first.peer.all('game').length, greaterThan(before));
      async.elapse(const Duration(hours: 3));
      expect(room.phase, RoomPhase.finished);
      expect(room.state!.runnerUp, isNotNull);
      lobby.dispose();
    });
  });

  test('quem sai depois do 1º não volta; se todos saem, acaba na hora', () {
    fakeAsync((async) {
      final (all, room) = table();
      final [winner, b, c] = all;
      win(room, winner);
      b.say({'type': 'leave'});
      expect(room.phase, RoomPhase.playing);
      final back = join()
        ..say({
          'type': 'resume',
          'code': room.code,
          'token': b.peer.last('joined')['token'],
        });
      expect(back.error, 'forfeited');
      c.say({'type': 'leave'});
      expect(room.phase, RoomPhase.finished);
      expect(room.state!.runnerUp, isNull);
      expect((winner.game['state'] as Map)['phase'], 'finished');
      // Quem ficou pode pedir a revanche.
      winner.say({
        'type': 'rematch',
        'code': room.code,
        'token': winner.peer.last('joined')['token'],
        'name': 'P0',
      });
      expect(winner.error, isNull);
      expect(room.phase, RoomPhase.lobby);
      expect(room.seats, hasLength(1));
      lobby.dispose();
    });
  });

  test('o vencedor pode sair e a partida segue', () {
    fakeAsync((async) {
      final (all, room) = table();
      win(room, all.first);
      all.first.say({'type': 'leave'});
      expect(room.phase, RoomPhase.playing);
      lobby.dispose();
    });
  });

  test('com um app antigo na sala, acaba no 1º lugar', () {
    fakeAsync((async) {
      final (all, room) = table(lastProtocol: 1);
      win(room, all.first);
      expect(room.phase, RoomPhase.finished);
      lobby.dispose();
    });
  });

  test('partida rápida: só com a máquina na disputa, acaba na hora', () {
    fakeAsync((async) {
      final ana = join()..say({'type': 'quick', 'name': 'Ana'});
      async.elapse(const Duration(seconds: 15));
      final room = lobby.rooms.values.single;
      win(room, ana);
      expect(room.phase, RoomPhase.finished);
      expect((ana.game['state'] as Map)['phase'], 'finished');
      final events = (ana.game['events'] as List).cast<Map>();
      expect(events.any((e) => e['type'] == 'gameWon'), isTrue);
      lobby.dispose();
    });
  });

  test('partida rápida: quem cai na disputa do 2º lugar encerra', () {
    fakeAsync((async) {
      final ana = join()..say({'type': 'quick', 'name': 'Ana'});
      final bia = join()..say({'type': 'quick', 'name': 'Bia'});
      async.elapse(const Duration(seconds: 15));
      final room = lobby.rooms.values.single;
      win(room, ana);
      expect(room.phase, RoomPhase.playing);
      bia.session.onClose();
      expect(room.phase, RoomPhase.playing); // ainda pode voltar
      async.elapse(const Duration(minutes: 1));
      expect(room.phase, RoomPhase.finished);
      lobby.dispose();
    });
  });
}
