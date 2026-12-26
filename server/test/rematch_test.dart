import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

void main() {
  late Lobby lobby;
  setUp(() => lobby = Lobby());
  tearDown(() => lobby.dispose());

  /// Sala de amigos com a partida já encerrada.
  (List<Player>, Room) finished(int players) {
    final all = [for (var i = 0; i < players; i++) Player(lobby)];
    all.first.say({'type': 'create', 'name': 'P0', 'players': players});
    final code = all.first.code;
    for (final (i, p) in all.indexed.skip(1)) {
      p.say({'type': 'join', 'code': code, 'name': 'P$i'});
    }
    final room = lobby.rooms[code]!;
    expect(room.phase, RoomPhase.playing);
    room.phase = RoomPhase.finished;
    return (all, room);
  }

  void ask(Player p) => p.say({
    'type': 'rematch',
    'code': p.code,
    'token': p.peer.last('joined')['token'],
    'name': 'P',
  });

  Map<String, Object?> roomOf(Player p) =>
      p.peer.last('room')['room']! as Map<String, Object?>;

  test('começa sozinha quando todos pedem, com os mesmos lugares', () {
    final (all, room) = finished(2);
    final [a, b] = all;
    final colors = [a.color, b.color];
    ask(a);
    expect(room.phase, RoomPhase.lobby);
    final seats = (roomOf(b)['seats']! as List).cast<Map<String, Object?>>();
    expect([for (final s in seats) s['ready']], [true, false]);

    ask(b);
    expect(room.phase, RoomPhase.playing);
    expect([a.color, b.color], colors);
    expect(a.error, isNull);
    expect(b.error, isNull);
  });

  test('quem criou a sala pode demorar: o outro comanda o início', () {
    final (all, room) = finished(3);
    final [a, b, c] = all;
    ask(b);
    b.say({'type': 'start'});
    expect(b.error, 'not_enough_players');
    ask(c);
    expect(room.phase, RoomPhase.lobby);
    b.say({'type': 'start'});
    expect(room.phase, RoomPhase.playing);
    expect(room.seats, hasLength(2));

    // Quem não respondeu ficou fora, é avisado e pode criar outra sala.
    ask(a);
    expect(a.error, 'already_started');
    a.say({'type': 'create', 'name': 'P0', 'players': 2});
    expect(a.error, isNull);
    expect(a.code, isNot(room.code));
  });

  test('quem sai do placar libera o lugar para outra pessoa', () {
    final (all, room) = finished(2);
    final [a, b] = all;
    ask(a);
    b.say({'type': 'leave'});
    expect(room.seats, hasLength(1));
    final c = Player(lobby)
      ..say({'type': 'join', 'code': room.code, 'name': 'C'});
    expect(c.error, isNull);
    expect(room.phase, RoomPhase.playing);
  });

  test('quem caiu volta pedindo a revanche por outra conexão', () {
    final (all, room) = finished(2);
    final [a, b] = all;
    ask(a);
    b.session.onClose();
    expect(room.seats, hasLength(1));
    final back = Player(lobby)
      ..say({
        'type': 'rematch',
        'code': room.code,
        'token': b.peer.last('joined')['token'],
        'name': 'P1',
      });
    expect(back.error, isNull);
    expect(room.phase, RoomPhase.playing);
  });

  test('não vale no meio da partida', () {
    final (all, room) = finished(2);
    room.phase = RoomPhase.playing;
    ask(all.first);
    expect(all.first.error, 'already_started');
    expect(room.phase, RoomPhase.playing);
  });

  test('segredo errado não reabre a sala', () {
    final (_, room) = finished(2);
    final x = Player(lobby)
      ..say({
        'type': 'rematch',
        'code': room.code,
        'token': 'nada',
        'name': 'X',
      });
    expect(x.error, 'bad_token');
    expect(room.phase, RoomPhase.finished);
  });
}
