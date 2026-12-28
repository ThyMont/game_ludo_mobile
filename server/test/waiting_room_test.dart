import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:vludo_engine/vludo_engine.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

/// Sala de espera, nova partida depois de uma derrota por ausência e apps
/// antigos.
void main() {
  Map<String, Object?> roomOf(Player p) =>
      (p.peer.last('room')['room'] as Map).cast<String, Object?>();
  Object? tokenOf(Player p) => p.peer.last('joined')['token'];

  void withLobby(void Function(FakeAsync time, Lobby lobby) body) =>
      fakeAsync((time) {
        final lobby = Lobby(random: Random(1));
        body(time, lobby);
        lobby.dispose();
      });

  test('quem cai na espera volta ao mesmo lugar', () {
    withLobby((time, lobby) {
      final ana = Player(lobby)
        ..say({'type': 'create', 'name': 'Ana', 'players': 3});
      final code = ana.code, token = tokenOf(ana);
      ana.session.onClose(); // foi mandar o código aos amigos
      time.elapse(const Duration(minutes: 2));

      final bia = Player(lobby)
        ..say({'type': 'join', 'name': 'Bia', 'code': code});
      expect(roomOf(bia)['seats'], hasLength(2));
      expect(roomOf(bia)['host'], bia.color, reason: 'Ana está fora');

      final volta = Player(lobby)
        ..say({'type': 'resume', 'code': code, 'token': token});
      expect(volta.error, isNull);
      expect(volta.color, 'red');
      expect(roomOf(bia)['host'], 'red');

      // Já não há prazo correndo para quem voltou.
      time.elapse(const Duration(minutes: 6));
      expect(roomOf(bia)['seats'], hasLength(2));
    });
  });

  test('sala cheia só começa sozinha com todos conectados', () {
    withLobby((time, lobby) {
      final ana = Player(lobby)
        ..say({'type': 'create', 'name': 'Ana', 'players': 2});
      final code = ana.code, token = tokenOf(ana);
      ana.session.onClose();
      final bia = Player(lobby)
        ..say({'type': 'join', 'name': 'Bia', 'code': code});
      expect(bia.peer.all('game'), isEmpty);
      final volta = Player(lobby)
        ..say({'type': 'resume', 'code': code, 'token': token});
      expect(bia.peer.all('game'), isNotEmpty);
      expect(volta.peer.all('game'), isNotEmpty);
    });
  });

  test('quem não volta em 5 minutos perde o lugar; quem sai, na hora', () {
    withLobby((time, lobby) {
      final ana = Player(lobby)
        ..say({'type': 'create', 'name': 'Ana', 'players': 4});
      final bia = Player(lobby)
        ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
      final caio = Player(lobby)
        ..say({'type': 'join', 'name': 'Caio', 'code': ana.code});
      final token = tokenOf(bia);
      caio.say({'type': 'leave'});
      expect(roomOf(ana)['seats'], hasLength(2));
      bia.session.onClose();
      time.elapse(const Duration(minutes: 4));
      expect(roomOf(ana)['seats'], hasLength(2));
      time.elapse(const Duration(minutes: 2));
      expect(roomOf(ana)['seats'], hasLength(1));
      final volta = Player(lobby)
        ..say({'type': 'resume', 'code': ana.code, 'token': token});
      expect(volta.error, 'bad_token');
    });
  });

  test('depois de perder por ausência dá para entrar em outra partida', () {
    withLobby((time, lobby) {
      final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
      time.elapse(const Duration(minutes: 5));
      expect(ana.peer.all('forfeited'), hasLength(1));
      ana.say({'type': 'quick', 'name': 'Ana'});
      expect(ana.error, isNull);
      expect(ana.peer.messages.last['type'], 'queued');
    });
  });

  test('app antigo demais é avisado e não entra', () {
    final lobby = Lobby(minProtocol: 2);
    final velho = Player(lobby)..say({'type': 'hello', 'protocol': 1});
    expect(velho.error, 'update_required');
    velho.say({'type': 'quick', 'name': 'Ana'});
    expect(velho.error, 'update_required');
    final semVersao = Player(lobby)
      ..say({'type': 'create', 'name': 'Bia', 'players': 2});
    expect(semVersao.error, 'update_required');
    expect(lobby.rooms, isEmpty);
    final novo = Player(lobby)
      ..say({'type': 'hello', 'protocol': 2})
      ..say({'type': 'create', 'name': 'Caio', 'players': 2});
    expect(novo.error, isNull);
    lobby.dispose();
  });

  test('build abaixo do mínimo é avisado, mesmo com o online em dia', () {
    final lobby = Lobby(minBuild: 4);
    Map<String, Object> hello([int? build]) => {
      'type': 'hello',
      'protocol': onlineProtocol,
      'build': ?build,
    };
    expect((Player(lobby)..say(hello(3))).error, 'update_required');
    // Os apps de antes desta checagem não informam o build.
    expect((Player(lobby)..say(hello())).error, 'update_required');
    final novo = Player(lobby)
      ..say(hello(4))
      ..say({'type': 'create', 'name': 'Caio', 'players': 2});
    expect(novo.error, isNull);
    lobby.dispose();
    expect(minBuildFrom({}), 0);
    expect(minBuildFrom({'VLUDO_MIN_BUILD': '4'}), 4);
    expect(minBuildFrom({'VLUDO_MIN_BUILD': 'x'}), 0);
  });

  test('a versão mínima vem da configuração do servidor', () {
    expect(minProtocolFrom({}), minOnlineProtocol);
    expect(minProtocolFrom({'VLUDO_MIN_PROTOCOL': '2'}), 2);
    expect(minProtocolFrom({'VLUDO_MIN_PROTOCOL': 'x'}), minOnlineProtocol);
    // Um número alto demais não pode barrar o app atual.
    expect(minProtocolFrom({'VLUDO_MIN_PROTOCOL': '99'}), onlineProtocol);
  });

  test('o app desta versão é aceito', () {
    expect(onlineProtocol, greaterThanOrEqualTo(minOnlineProtocol));
  });
}
