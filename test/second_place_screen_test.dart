import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/online/pending_result.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/crown.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/winner_notice.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

import 'game_screen_test.dart' show usePhone;

typedef OnScreen = Future<void> Function(String name);
Future<void> _nothing(String _) async {}

const _f = finishedProgress;
const _pieces = [
  [_f, _f, 30, inBase],
  [_f, 40, 12, inBase],
  [_f, 21, 8, inBase],
];

/// A partida no lance em que [winner] tirou 1 e leva a última peça ao centro.
GameState lastMove(List<PlayerColor> players, PlayerColor winner) {
  var other = 0;
  return GameState(
    players: players,
    pieces: {
      for (final c in players)
        c: c == winner ? const [_f, _f, _f, 55] : _pieces[other++],
    },
    currentPlayerIndex: players.indexOf(winner),
    phase: TurnPhase.awaitingMove,
    lastRoll: 1,
    captures: {for (final (i, c) in players.indexed) c: 3 - i},
    losses: {for (final (i, c) in players.indexed) c: i},
  );
}

Finder _crowns() => find.byWidgetPredicate((w) => w is Crowned && w.show);

/// Partida local em que o Amarelo ganha: pergunta e, depois, o placar.
Future<MemoryStore> playLocal(
  WidgetTester tester, {
  required PlayerColor winner,
  Map<String, String> settings = const {},
  Widget Function(Widget app) wrap = _same,
  OnScreen onScreen = _nothing,
}) async {
  final store = MemoryStore({'ludo.tutorialSeen': 'true', ...settings});
  await GameSaves(store).save(
    SavedGame(
      setup: LocalGameSetup.standard,
      state: lastMove(PlayerColor.values, winner),
      lastRoll: 1,
      lastRollBy: winner,
    ),
  );
  await tester.pumpWidget(wrap(LudoApp(store: store)));
  await tester.pump(const Duration(seconds: 1));
  final resume = find.text('Continuar partida');
  await tester.ensureVisible(resume);
  await tester.tap(resume);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  expect(find.byType(EndOverlay), findsNothing);
  expect(_crowns(), findsOneWidget);
  await onScreen('coroa');
  return store;
}

Widget _same(Widget app) => app;

/// Sala de 3 amigos: quem usa o app, a Bia e o Caio.
class FriendsRoom {
  FriendsRoom._(this.tester, this.lobby, this.server, this.friends);

  final WidgetTester tester;
  final Lobby lobby;
  final HttpServer server;
  final List<OnlineClient> friends;
  Room get room => lobby.rooms.values.single;

  static Future<FriendsRoom> open(
    WidgetTester tester, {
    Map<String, String> settings = const {},
    Widget Function(Widget app) wrap = _same,
    MemoryStore? store,
  }) async {
    final lobby = Lobby(
      random: Random(3),
      timings: const RoomTimings(botDelay: Duration(milliseconds: 20)),
    );
    final server = (await tester.runAsync(
      () => io.serve(buildHandler(lobby), InternetAddress.loopbackIPv4, 0),
    ))!;
    final url = 'ws://127.0.0.1:${server.port}/ws';
    final table = FriendsRoom._(tester, lobby, server, []);
    final phone = store ?? MemoryStore();
    for (final e in {
      'ludo.tutorialSeen': 'true',
      'ludo.online.server': url,
      'ludo.online.named': '1',
      ...settings,
    }.entries) {
      await phone.write(e.key, e.value);
    }
    await tester.pumpWidget(wrap(LudoApp(store: phone)));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Online'));
    await table.until(find.text('Criar sala'));
    await tester.ensureVisible(find.text('Criar sala'));
    await tester.tap(find.text('Criar sala'));
    await table.until(find.text('Convidar no WhatsApp'));
    for (final (name, avatar) in const [
      ('Bia', PlayerColor.green),
      ('Caio', PlayerColor.blue),
    ]) {
      final client = OnlineClient(url: url, store: MemoryStore());
      await tester.runAsync(client.connect);
      client.joinRoom(code: table.room.code, name: name, avatar: avatar);
      await table.wait(() => client.room != null);
      table.friends.add(client);
    }
    await table.until(find.text('Caio'));
    await tester.ensureVisible(find.text('Começar agora'));
    await tester.pump();
    await tester.tap(find.text('Começar agora'));
    await table.until(find.byType(GameScreen));
    await table.wait(() => table.friends.every((c) => c.game != null));
    return table;
  }

  Future<void> wait(bool Function() done) async {
    for (var i = 0; i < 300 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done(), isTrue);
  }

  Future<void> until(Finder f) => wait(() => f.evaluate().isNotEmpty);

  /// Põe a partida no último lance de [seat] (0 é quem usa o app).
  Future<void> win(int seat) async {
    final color = room.seats[seat].color;
    room.state = lastMove(room.state!.players, color);
    for (final s in room.seats) {
      s.peer!.send(room.snapshot()!);
    }
    if (seat > 0) {
      await wait(() => friends[seat - 1].game!.state.lastRoll == 1);
      await wait(() => _crowns().evaluate().isNotEmpty);
      friends[seat - 1].move(3);
    }
    await wait(() => room.state!.winner == color);
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    for (final f in friends) {
      f.dispose();
    }
    lobby.dispose();
    await tester.runAsync(() => server.close(force: true));
    await tester.pump(const Duration(seconds: 10));
  }
}

int _games(MemoryStore store) => ProgressStore(store).progress.games;

void main() {
  testWidgets('local: a máquina ganha e a pessoa vê o placar', (tester) async {
    usePhone(tester);
    final store = await playLocal(tester, winner: PlayerColor.yellow);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Quer continuar pelo 2º lugar?'), findsOneWidget);
    expect(find.byType(EndOverlay), findsNothing);
    expect(_games(store), 0);

    await tester.tap(find.text('Ver placar'));
    await tester.pumpAndSettle();
    expect(find.byType(EndOverlay), findsOneWidget);
    expect(find.text('Amarelo venceu'), findsOneWidget);
    expect(_games(store), 1);
    expect(GameSaves(store).hasSave, isFalse);
  });

  testWidgets('local: continua pelo 2º lugar e pode encerrar', (tester) async {
    usePhone(tester);
    final store = await playLocal(tester, winner: PlayerColor.yellow);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.byType(WinnerCard), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(EndOverlay), findsNothing);
    expect(GameSaves(store).load()!.state.winner, PlayerColor.yellow);

    await tester.tap(find.byTooltip('Sair da partida'));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.textContaining('vale a sua colocação de agora'),
      findsOneWidget,
    );
    await tester.tap(find.text('Encerrar'));
    // Se a máquina estava jogando, a pausa dela ainda termina.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(EndOverlay), findsOneWidget);
    expect(_games(store), 1);
    expect(ProgressStore(store).progress.resigns, 0);
  });

  testWidgets('local: a pessoa ganha e a partida acaba', (tester) async {
    usePhone(tester);
    final store = await playLocal(tester, winner: PlayerColor.red);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.text('Você venceu!'), findsOneWidget);
    expect(find.byType(WinnerCard), findsNothing);
    expect(ProgressStore(store).progress.wins, 1);
  });

  testWidgets('online: quem ganha assiste até o 2º lugar', (tester) async {
    usePhone(tester);
    final table = await FriendsRoom.open(tester);
    await table.win(0);
    await table.until(find.text('Assistir'));
    expect(find.byType(EndOverlay), findsNothing);
    await tester.tap(find.text('Assistir'));
    await tester.pump();
    expect(find.text('Você venceu! Assistindo ao final.'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);

    // Os amigos saem: só sobra a máquina, e o placar aparece.
    for (final f in table.friends) {
      f.leave();
    }
    await table.until(find.byType(EndOverlay));
    expect(find.text('Você venceu!'), findsOneWidget);
    expect(table.room.phase, RoomPhase.finished);
    await table.close();
  });

  testWidgets('online: outro ganha, a partida segue e dá para sair', (
    tester,
  ) async {
    usePhone(tester);
    final table = await FriendsRoom.open(tester);
    await table.win(1);
    await table.until(find.byType(WinnerBanner));
    expect(
      find.text('Bia venceu! A partida segue pelo 2º lugar.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sair'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Sair').last);
    await table.until(find.byType(EndOverlay));
    expect(find.text('Bia venceu'), findsOneWidget);
    await table.wait(() => table.room.seats.first.forfeited);
    expect(table.room.phase, RoomPhase.playing);
    // O que ainda chegar da partida não mexe mais no placar.
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(EndOverlay), findsOneWidget);
    await table.close();
  });

  testWidgets('online: fechar o app depois do 1º lugar não vira derrota', (
    tester,
  ) async {
    usePhone(tester);
    final store = MemoryStore();
    final table = await FriendsRoom.open(tester, store: store);
    await table.win(1);
    await table.until(find.byType(WinnerBanner));
    final saved = PendingResult.read(store)!.result;
    expect(saved.online, isTrue);
    expect(saved.resigned, isFalse);
    expect(saved.placement, inInclusiveRange(2, 3));
    expect(_games(store), 0);

    // O app fecha, e o lugar se perde (como na partida rápida).
    await tester.pumpWidget(const SizedBox());
    final seat = table.room.seats.first;
    await table.wait(() => !seat.connected);
    seat.forfeited = true;

    await tester.pumpWidget(LudoApp(store: store));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Voltar à partida online'));
    await table.wait(() => _games(store) == 1);
    await table.until(find.text('Criar sala'));
    final progress = ProgressStore(store).progress;
    expect(progress.resigns, 0);
    expect(progress.history.single.result.placement, saved.placement);
    expect(PendingResult.read(store), isNull);
    await table.close();
    expect(_games(store), 1);
  });
}
