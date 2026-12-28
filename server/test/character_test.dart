import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:vludo_engine/vludo_engine.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

List<String> _characters(Player p) => [
  for (final seat in (p.peer.last('room')['room'] as Map)['seats'] as List)
    (seat as Map)['character'] as String,
];

void main() {
  test('o personagem de cada um chega a todos da sala', () {
    final lobby = Lobby(random: Random(1));
    addTearDown(lobby.dispose);
    final ana = Player(lobby)
      ..say({
        'type': 'create',
        'name': 'Ana',
        'players': 3,
        'character': 'frog',
      });
    // Um app antigo não manda o personagem; um mais novo pode mandar um que
    // este servidor não conhece.
    Player(lobby).say({'type': 'join', 'name': 'Bia', 'code': ana.code});
    Player(lobby).say({
      'type': 'join',
      'name': 'Cid',
      'code': ana.code,
      'character': 'princess',
    });
    expect(_characters(ana), ['frog', 'pin', 'pin']);
  });

  test('na partida rápida, os jogadores da máquina também têm um', () {
    fakeAsync((async) {
      final lobby = Lobby(random: Random(2));
      final ana = Player(lobby)
        ..say({'type': 'quick', 'name': 'Ana', 'character': 'ninja'});
      async.elapse(const Duration(seconds: 16));
      final all = _characters(ana);
      expect(all, hasLength(4));
      expect(all, contains('ninja'));
      expect(all, everyElement(isIn(PieceCharacter.values.asNameMap().keys)));
      lobby.dispose();
    });
  });
}
