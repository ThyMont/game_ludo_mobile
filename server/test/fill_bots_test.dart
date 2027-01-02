import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

void main() {
  late Lobby lobby;
  setUp(() => lobby = Lobby());
  tearDown(() => lobby.dispose());

  /// Sala de 4 lugares com [people] pessoas esperando.
  (List<Player>, Room) waiting(int people) {
    final all = [for (var i = 0; i < people; i++) Player(lobby)];
    all.first.say({'type': 'create', 'name': 'P0'});
    final code = all.first.code;
    for (final (i, p) in all.indexed.skip(1)) {
      p.say({'type': 'join', 'code': code, 'name': 'P$i'});
    }
    return (all, lobby.rooms[code]!);
  }

  test('a máquina ocupa os lugares vazios quando pedem', () {
    for (final people in [2, 3]) {
      final (all, room) = waiting(people);
      all.first
        ..say({'type': 'fillBots', 'value': true})
        ..say({'type': 'start'});
      expect(all.first.error, isNull);
      expect(room.phase, RoomPhase.playing);
      expect(room.state!.players, hasLength(4));
      final bots = room.seats.where((s) => s.npc);
      expect(bots, hasLength(4 - people));
      expect({for (final b in bots) b.name}, hasLength(4 - people));
      expect(bots.every((b) => b.name.startsWith('Bot ')), isTrue);
    }
  });

  test('sem pedir, jogam só as pessoas, e duas ficam em cantos opostos', () {
    final (all, room) = waiting(2);
    all.first.say({'type': 'start'});
    expect(room.state!.players, hasLength(2));
    expect([for (final p in all) p.color], ['red', 'yellow']);
  });

  test('continua precisando de 2 pessoas e de quem criou a sala', () {
    final (one, _) = waiting(1);
    one.first
      ..say({'type': 'fillBots', 'value': true})
      ..say({'type': 'start'});
    expect(one.first.error, 'not_enough_players');

    final (all, room) = waiting(2);
    all.last.say({'type': 'fillBots', 'value': true});
    expect(all.last.error, 'not_host');
    expect(room.fillBots, isFalse);
    all.first.say({'type': 'fillBots', 'value': true});
    expect((all.last.peer.last('room')['room'] as Map)['fillBots'], isTrue);
  });

  for (final fill in [true, false]) {
    test('a revanche começa quando todos voltam, com bots: $fill', () {
      final (all, room) = waiting(2);
      all.first
        ..say({'type': 'fillBots', 'value': fill})
        ..say({'type': 'start'});
      room.phase = RoomPhase.finished;
      void again(Player p) => p.say({
        'type': 'rematch',
        'code': p.code,
        'token': p.peer.last('joined')['token'],
        'name': 'P',
      });
      again(all.first);
      expect(room.phase, RoomPhase.lobby);
      expect(room.seats, hasLength(2), reason: 'os bots saíram');
      again(all.last);
      expect(room.phase, RoomPhase.playing);
      expect(room.state!.players, hasLength(fill ? 4 : 2));
    });
  }
}
