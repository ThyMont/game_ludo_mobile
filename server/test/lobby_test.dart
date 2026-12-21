import 'dart:math';

import 'package:test/test.dart';
import 'package:vludo_engine/vludo_engine.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

void main() {
  late Lobby lobby;
  setUp(() => lobby = Lobby(random: Random(1)));
  tearDown(() => lobby.dispose());

  test('criar sala dá um código e a primeira cor', () {
    final ana = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': 2, 'avatar': 'blue'});
    expect(ana.code, hasLength(4));
    expect(ana.color, 'red');
    final room = ana.peer.last('room')['room'] as Map;
    expect(room['phase'], 'lobby');
    expect((room['seats'] as List).single['name'], 'Ana');
    expect((room['seats'] as List).single['avatar'], 'blue');
  });

  test('a sala de 2 começa sozinha quando lota, com cores opostas', () {
    final ana = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': 2});
    final bia = Player(lobby)
      ..say({'type': 'join', 'name': 'Bia', 'code': ana.code.toLowerCase()});
    expect(bia.color, 'yellow');
    for (final p in [ana, bia]) {
      final state = p.game['state'] as Map;
      expect(state['players'], unorderedEquals(['red', 'yellow']));
      expect(state['phase'], 'awaitingRoll');
    }
  });

  test('quem criou pode começar antes de lotar; os outros não', () {
    final ana = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': 4});
    final bia = Player(lobby)
      ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
    bia.say({'type': 'start'});
    expect(bia.error, 'not_host');
    ana.say({'type': 'start'});
    expect((ana.game['state'] as Map)['players'], hasLength(2));
    final carla = Player(lobby)
      ..say({'type': 'join', 'name': 'Carla', 'code': ana.code});
    expect(carla.error, 'already_started');
  });

  test('só o jogador da vez joga, e só jogadas válidas', () {
    final ana = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': 2});
    final bia = Player(lobby)
      ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
    final state = ana.game['state'] as Map;
    final current =
        (state['players'] as List)[state['currentPlayerIndex'] as int];
    final (now, other) = current == ana.color ? (ana, bia) : (bia, ana);
    other.say({'type': 'roll'});
    expect(other.error, 'not_your_turn');
    now.say({'type': 'move', 'piece': 0});
    expect(now.error, 'illegal_move');
    now.say({'type': 'roll'});
    final events = now.game['events'] as List;
    expect(events.first['type'], 'diceRolled');
    expect(other.game['events'], events); // os dois veem o mesmo
  });

  test('mensagens estranhas viram erro, sem derrubar nada', () {
    final ana = Player(lobby);
    ana.session.onText('isso não é json');
    expect(ana.error, 'bad_message');
    ana.say({'type': 'join', 'code': 'ZZZZ'});
    expect(ana.error, 'no_room');
    ana.say({'type': 'roll'});
    expect(ana.error, 'no_room');
    ana.say({'type': 'move', 'piece': 'dois'});
    expect(ana.error, 'no_room');
    ana.say({'type': 'create', 'players': 9});
    expect(ana.error, 'bad_capacity');
  });

  test('quem cai no meio da partida volta ao mesmo lugar', () {
    final ana = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': 2});
    final bia = Player(lobby)
      ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
    final token = bia.peer.last('joined')['token'];
    bia.session.onClose();
    final seats = (ana.peer.last('room')['room'] as Map)['seats'] as List;
    expect(seats.firstWhere((s) => s['name'] == 'Bia')['connected'], isFalse);

    final volta = Player(lobby)
      ..say({'type': 'resume', 'code': ana.code, 'token': token});
    expect(volta.color, 'yellow');
    expect(volta.game['state'], ana.game['state']);
    volta.say({'type': 'resume', 'code': ana.code, 'token': 'errado'});
    expect(volta.error, 'in_room');
    Player(lobby).say({'type': 'resume', 'code': ana.code, 'token': 'errado'});
  });

  test('uma partida de 4 vai até o fim só com mensagens', () {
    final ana = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': 4});
    final players = [
      ana,
      for (final name in ['Bia', 'Caio', 'Duda'])
        Player(lobby)..say({'type': 'join', 'name': name, 'code': ana.code}),
    ];
    final byColor = {for (final p in players) p.color: p};
    final choose = Random(3);
    var steps = 0;
    while (true) {
      final game = ana.game;
      final state = GameState.fromJson(
        (game['state'] as Map).cast<String, Object?>(),
      );
      if (state.isFinished) break;
      final now = byColor[state.currentPlayer.name]!;
      if (state.phase == TurnPhase.awaitingRoll) {
        now.say({'type': 'roll'});
      } else {
        final legal = (game['legal'] as List).cast<int>();
        now.say({'type': 'move', 'piece': legal[choose.nextInt(legal.length)]});
      }
      expect(now.error, isNull);
      expect(++steps, lessThan(20000));
    }
    final room = ana.peer.last('room')['room'] as Map;
    expect(room['phase'], 'finished');
    final won = (ana.game['events'] as List).last;
    expect(won['type'], 'gameWon');
  });

  test('sala vazia some depois do tempo de espera', () async {
    final quick = Lobby(emptyRoomTimeout: const Duration(milliseconds: 20));
    final ana = Player(quick)
      ..say({'type': 'create', 'name': 'Ana', 'players': 2});
    expect(quick.rooms, contains(ana.code));
    ana.session.onClose();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(quick.rooms, isEmpty);
    quick.dispose();
  });
}
