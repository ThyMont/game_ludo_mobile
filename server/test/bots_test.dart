import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:vludo_engine/vludo_engine.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

GameState stateOf(Player p) =>
    GameState.fromJson((p.game['state'] as Map).cast<String, Object?>());

List<Map> seatsOf(Player p) =>
    ((p.peer.last('room')['room'] as Map)['seats'] as List).cast<Map>();

Map seatNamed(Player p, String name) =>
    seatsOf(p).firstWhere((s) => s['name'] == name);

/// Joga pelo [p] sempre que for a vez dele, até o tempo acabar.
void playWhenTurn(Player p) {
  final state = stateOf(p);
  if (state.isFinished || state.currentPlayer.name != p.color) return;
  if (state.phase == TurnPhase.awaitingRoll) {
    p.say({'type': 'roll'});
  } else {
    p.say({'type': 'move', 'piece': (p.game['legal'] as List).first});
  }
}

void main() {
  const timings = RoomTimings(
    botDelay: Duration(seconds: 1),
    turnTimeout: Duration(seconds: 30),
    reconnectGrace: Duration(seconds: 20),
  );

  group('sala privada', () {
    test('a máquina joga por quem caiu e devolve o lugar na volta', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(2), timings: timings);
        final ana = Player(lobby)
          ..say({'type': 'create', 'name': 'Ana', 'players': 2});
        final bia = Player(lobby)
          ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
        final token = bia.peer.last('joined')['token'];
        bia.session.onClose();
        expect(seatNamed(ana, 'Bia')['bot'], isTrue);

        // Ana joga a vez dela; na de Bia, a máquina espera 20 s e joga.
        var biaTurns = 0;
        for (var i = 0; i < 40; i++) {
          playWhenTurn(ana);
          if (stateOf(ana).currentPlayer.name == bia.color) biaTurns++;
          async.elapse(const Duration(seconds: 21));
        }
        expect(biaTurns, greaterThan(0));
        final events = ana.peer
            .all('game')
            .expand((g) => g['events'] as List)
            .where((e) => e['color'] == bia.color && e['type'] == 'diceRolled');
        expect(events, isNotEmpty, reason: 'a máquina rolou por Bia');

        // Bia volta: o lugar é dela de novo e a máquina para.
        final volta = Player(lobby)
          ..say({'type': 'resume', 'code': ana.code, 'token': token});
        expect(volta.color, bia.color);
        expect(seatNamed(ana, 'Bia')['bot'], isFalse);
        lobby.dispose();
      });
    });

    test('quem fica parado 30 s tem a jogada feita pela máquina', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(3), timings: timings);
        final ana = Player(lobby)
          ..say({'type': 'create', 'name': 'Ana', 'players': 2});
        Player(lobby).say({'type': 'join', 'name': 'Bia', 'code': ana.code});
        final before = ana.peer.all('game').length;
        async.elapse(const Duration(seconds: 29));
        expect(ana.peer.all('game').length, before);
        async.elapse(const Duration(seconds: 2));
        expect(ana.peer.all('game').length, before + 1);
        lobby.dispose();
      });
    });

    test('3 tempos esgotados seguidos: ausente, e volta ao jogar', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(11), timings: timings);
        final ana = Player(lobby)
          ..say({'type': 'create', 'name': 'Ana', 'players': 2});
        final bia = Player(lobby)
          ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
        // Bia nunca joga; Ana joga quando é a vez dela.
        for (var i = 0; i < 400 && seatNamed(ana, 'Bia')['away'] != true; i++) {
          playWhenTurn(ana);
          async.elapse(const Duration(seconds: 1));
        }
        expect(seatNamed(ana, 'Bia')['away'], isTrue);
        expect(seatNamed(ana, 'Bia')['forfeited'], isFalse);
        // Quando Bia toca em algo na vez dela, volta a jogar.
        for (var i = 0; i < 400; i++) {
          if (stateOf(bia).currentPlayer.name == bia.color) break;
          playWhenTurn(ana);
          async.elapse(const Duration(milliseconds: 200));
        }
        playWhenTurn(bia);
        expect(seatNamed(ana, 'Bia')['away'], isFalse);
        lobby.dispose();
      });
    });

    /// Bia fica sem responder até a máquina assumir o lugar dela.
    (Lobby, Player, Player) biaAway(FakeAsync async) {
      final lobby = Lobby(random: Random(11), timings: timings);
      final ana = Player(lobby)
        ..say({'type': 'create', 'name': 'Ana', 'players': 2});
      final bia = Player(lobby)
        ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
      for (var i = 0; i < 400 && seatNamed(ana, 'Bia')['away'] != true; i++) {
        playWhenTurn(ana);
        async.elapse(const Duration(seconds: 1));
      }
      expect(seatNamed(ana, 'Bia')['away'], isTrue);
      return (lobby, ana, bia);
    }

    /// Joga até ser a vez de Bia.
    void untilBia(FakeAsync async, Player ana, String bia) {
      for (var i = 0; i < 400 && stateOf(ana).currentPlayer.name != bia; i++) {
        playWhenTurn(ana);
        async.elapse(const Duration(milliseconds: 200));
      }
      expect(stateOf(ana).currentPlayer.name, bia);
    }

    test('conexão que morreu sem avisar: ao voltar, o controle é dela', () {
      fakeAsync((async) {
        // O servidor ainda acha que Bia está conectada e a marcou ausente.
        final (lobby, ana, bia) = biaAway(async);
        final volta = Player(lobby)
          ..say({
            'type': 'resume',
            'code': ana.code,
            'token': bia.peer.last('joined')['token'],
          });
        bia.session.onClose(); // só agora o servidor percebe a queda
        expect(seatNamed(ana, 'Bia')['away'], isFalse);
        expect(seatNamed(ana, 'Bia')['bot'], isFalse);

        // Na vez dela, a máquina espera o tempo inteiro.
        untilBia(async, ana, volta.color);
        final before = ana.peer.all('game').length;
        async.elapse(const Duration(seconds: 28));
        expect(ana.peer.all('game').length, before);
        playWhenTurn(volta);
        expect(volta.error, isNull);
        expect(ana.peer.all('game').length, before + 1);
        lobby.dispose();
      });
    });

    test('retomar o controle vale em qualquer vez e dá o tempo inteiro', () {
      fakeAsync((async) {
        final (lobby, ana, bia) = biaAway(async);
        untilBia(async, ana, bia.color);
        bia.say({'type': 'back'});
        expect(bia.error, isNull);
        expect(seatNamed(ana, 'Bia')['away'], isFalse);
        expect(bia.game['timeLeftMs'], 30000);
        final before = ana.peer.all('game').length;
        async.elapse(const Duration(seconds: 28));
        expect(ana.peer.all('game').length, before);
        lobby.dispose();
      });
      fakeAsync((async) {
        final (lobby, ana, bia) = biaAway(async);
        while (stateOf(ana).currentPlayer.name != ana.color) {
          async.elapse(const Duration(milliseconds: 200));
        }
        bia.say({'type': 'back'}); // na vez da Ana
        expect(seatNamed(ana, 'Bia')['away'], isFalse);
        lobby.dispose();
      });
    });

    test('ping responde pong, mesmo fora de sala', () {
      final lobby = Lobby();
      final ana = Player(lobby)..say({'type': 'ping'});
      expect(ana.peer.messages.single['type'], 'pong');
      lobby.dispose();
    });

    test('o contador da vez vai junto com o estado', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(12));
        final ana = Player(lobby)
          ..say({'type': 'create', 'name': 'Ana', 'players': 2});
        Player(lobby).say({'type': 'join', 'name': 'Bia', 'code': ana.code});
        expect(ana.game['timeLeftMs'], 15000);
        lobby.dispose();
      });
    });

    test('sem ninguém conectado, a partida fica parada', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(4), timings: timings);
        final ana = Player(lobby)
          ..say({'type': 'create', 'name': 'Ana', 'players': 2});
        final bia = Player(lobby)
          ..say({'type': 'join', 'name': 'Bia', 'code': ana.code});
        final room = lobby.rooms[ana.code]!;
        final before = room.state!.toJson().toString();
        ana.session.onClose();
        bia.session.onClose();
        async.elapse(const Duration(minutes: 5));
        expect(room.state!.toJson().toString(), before);
        lobby.dispose();
      });
    });
  });

  group('partida rápida', () {
    test('4 pessoas na fila começam na hora', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(5), timings: timings);
        final players = [
          for (final n in ['Ana', 'Bia', 'Caio', 'Duda'])
            Player(lobby)..say({'type': 'quick', 'name': n}),
        ];
        expect(players.first.peer.all('queued').last['waiting'], 3);
        for (final p in players) {
          expect(p.peer.last('joined')['kind'], 'quick');
          expect(stateOf(p).players, hasLength(4));
          expect(seatsOf(p).where((s) => s['bot'] == true), isEmpty);
        }
        expect(lobby.queue, isEmpty);
        lobby.dispose();
      });
    });

    test('sozinho na fila, a máquina completa depois de 15 s', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(6), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        async.elapse(const Duration(seconds: 14));
        expect(ana.peer.all('joined'), isEmpty);
        async.elapse(const Duration(seconds: 2));
        final seats = seatsOf(ana);
        expect(seats, hasLength(4));
        final bots = seats.where((s) => s['bot'] == true).toList();
        expect(bots, hasLength(3));
        for (final b in bots) {
          expect(Lobby.defaultBotNames, contains(b['name']));
          expect(b['connected'], isTrue);
        }

        // Os jogadores da máquina jogam sozinhos; a Ana joga a vez dela.
        for (var i = 0; i < 3000 && !stateOf(ana).isFinished; i++) {
          playWhenTurn(ana);
          async.elapse(const Duration(seconds: 2));
        }
        expect(stateOf(ana).isFinished, isTrue);
        lobby.dispose();
      });
    });

    test('quem sai conta como derrota e não volta', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(7), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        final bia = Player(lobby)..say({'type': 'quick', 'name': 'Bia'});
        async.elapse(const Duration(seconds: 16));
        final code = ana.code;
        final token = ana.peer.last('joined')['token'];
        ana.say({'type': 'leave'});
        expect(ana.peer.messages.last['type'], 'left');
        expect(seatNamed(bia, 'Ana')['forfeited'], isTrue);

        final volta = Player(lobby)
          ..say({'type': 'resume', 'code': code, 'token': token});
        expect(volta.error, 'forfeited');
        lobby.dispose();
      });
    });

    test('quem cai pode voltar em 20 s; depois disso perdeu', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(8), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        final bia = Player(lobby)..say({'type': 'quick', 'name': 'Bia'});
        async.elapse(const Duration(seconds: 16));
        final code = ana.code;
        String tokenOf(Player p) => p.peer.last('joined')['token'] as String;

        final tokenAna = tokenOf(ana);
        ana.session.onClose();
        async.elapse(const Duration(seconds: 10));
        final volta = Player(lobby)
          ..say({'type': 'resume', 'code': code, 'token': tokenAna});
        expect(volta.error, isNull);
        expect(volta.color, ana.color);

        final tokenBia = tokenOf(bia);
        bia.session.onClose();
        async.elapse(const Duration(seconds: 25));
        final tarde = Player(lobby)
          ..say({'type': 'resume', 'code': code, 'token': tokenBia});
        expect(tarde.error, 'forfeited');
        lobby.dispose();
      });
    });

    test('na partida rápida, ficar ausente conta como derrota', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(13), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        async.elapse(const Duration(seconds: 16));
        for (
          var i = 0;
          i < 2000 && seatNamed(ana, 'Ana')['forfeited'] != true;
          i++
        ) {
          async.elapse(const Duration(seconds: 1));
        }
        expect(
          ana.peer.messages.where((m) => m['type'] == 'room').last['room'],
          isNotNull,
        );
        final room = lobby.rooms[ana.code]!;
        expect(room.seats.firstWhere((s) => s.name == 'Ana').forfeited, isTrue);
        lobby.dispose();
      });
    });

    test('retomar o controle não desfaz a derrota por ausência', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(13), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        async.elapse(const Duration(seconds: 16));
        final seat = lobby.rooms[ana.code]!.seats.firstWhere(
          (s) => s.name == 'Ana',
        );
        for (var i = 0; i < 2000 && !seat.forfeited; i++) {
          async.elapse(const Duration(seconds: 1));
        }
        ana.say({'type': 'back'});
        expect(ana.error, 'forfeited');
        expect(seat.forfeited, isTrue);
        lobby.dispose();
      });
    });

    test('não dá para entrar numa partida rápida pelo código', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(9), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        async.elapse(const Duration(seconds: 16));
        final intruso = Player(lobby)
          ..say({'type': 'join', 'name': 'X', 'code': ana.code});
        expect(intruso.error, 'no_room');
        lobby.dispose();
      });
    });

    test('sair da fila antes de começar', () {
      fakeAsync((async) {
        final lobby = Lobby(random: Random(10), timings: timings);
        final ana = Player(lobby)..say({'type': 'quick', 'name': 'Ana'});
        ana.say({'type': 'leave'});
        expect(lobby.queue, isEmpty);
        async.elapse(const Duration(seconds: 30));
        expect(lobby.rooms, isEmpty);
        lobby.dispose();
      });
    });
  });
}
