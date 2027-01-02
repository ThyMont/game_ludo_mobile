import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/progress/progress.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vludo_server/vludo_server.dart';

import 'online_invite_test.dart' show InviteScene;

const back = 'Voltar à partida';
const giveUp = 'Desistir e iniciar uma nova';

/// Numa partida com a Ana, a pessoa toca em Sair e chega à escolha entre
/// voltar e desistir.
Future<MemoryStore> leaveMatch(
  InviteScene s, {
  Map<String, String> extra = const {},
  Widget Function(Widget app)? wrap,
}) async {
  final tester = s.tester;
  final store = s.store(extra);
  final app = LudoApp(store: store, invites: s.invites(s.room.code));
  await tester.pumpWidget(wrap?.call(app) ?? app);
  await s.wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.byTooltip('Desistir da partida'));
  await tester.pump(const Duration(seconds: 1));
  expect(find.textContaining('voltar à partida ou desistir'), findsOneWidget);
  await tester.tap(find.text('Sair'));
  await s.wait(() => s.shows(back) && !s.room.seats.last.connected);
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(GameScreen), findsNothing);
  expect(find.text('Criar sala'), findsNothing);
  return store;
}

void main() {
  testWidgets('sai da partida com amigos e volta ao mesmo lugar', (
    tester,
  ) async {
    final s = await InviteScene.open(tester, players: 2);
    final store = await leaveMatch(s);
    expect(s.room.seats.last.forfeited, isFalse);

    await tester.tap(find.text(back));
    await s.wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
    expect(s.room.seats, hasLength(2));
    expect(s.room.seats.last.connected, isTrue);
    expect(s.room.seats.last.byBot, isFalse);
    expect(ProgressStore(store).progress.games, 0);
    await s.close();
  });

  testWidgets('desiste: conta como derrota e já dá para começar outra', (
    tester,
  ) async {
    final s = await InviteScene.open(tester, players: 2);
    final store = await leaveMatch(s);

    await tester.tap(find.text(giveUp));
    await tester.pump();
    expect(OnlineClient.hasSavedSession(store), isFalse);
    final progress = ProgressStore(store).progress;
    expect(progress.games, 1);
    expect(progress.resigns, 1);
    expect(progress.xp, 0);

    await tester.ensureVisible(find.text('Criar sala'));
    await tester.tap(find.text('Criar sala'));
    await s.wait(() => s.shows('Sair da sala'));
    expect(s.lobby.rooms, hasLength(2));
    // A partida da Ana continua, com a máquina no lugar de quem desistiu.
    expect(s.room.phase, RoomPhase.playing);
    expect(s.room.seats.last.byBot, isTrue);
    await s.close();
  });

  testWidgets('fechou o app depois de sair: a escolha continua lá', (
    tester,
  ) async {
    final s = await InviteScene.open(tester, players: 2);
    final store = await leaveMatch(s);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(LudoApp(store: store));
    await tester.tap(find.text('Voltar à partida online'));
    await s.wait(() => s.shows(back));
    expect(s.shows(giveUp), isTrue);
    expect(s.room.seats.last.connected, isFalse);
    await s.close();
  });

  testWidgets('a partida acabou enquanto estava fora: avisa e libera o menu', (
    tester,
  ) async {
    final s = await InviteScene.open(tester, players: 2);
    final store = await leaveMatch(s);
    s.room.dispose();
    s.lobby.rooms.clear();
    await tester.tap(find.text(back));
    await s.wait(
      () => s.shows('Essa sala já foi encerrada. Crie outra para continuar.'),
    );
    expect(s.shows('Criar sala'), isTrue);
    expect(ProgressStore(store).progress.games, 0);
    await s.close();
  });

  testWidgets('convite: o da própria partida volta; outro espera a escolha', (
    tester,
  ) async {
    final s = await InviteScene.open(tester, players: 2);
    await leaveMatch(s);
    final code = s.room.code;
    final bia = OnlineClient(url: s.ana.url, store: MemoryStore());
    await tester.runAsync(bia.connect);
    bia.createRoom(name: 'Bia', avatar: PlayerColor.green, players: 3);
    await s.wait(() => bia.room != null);
    final other = s.lobby.rooms[bia.room!.code]!;

    await s.tapLink(other.code);
    await tester.pump(const Duration(seconds: 1));
    expect(s.shows(back), isTrue);
    expect(other.seats, hasLength(1));
    await tester.tap(find.text(giveUp));
    await s.wait(() => other.seats.length == 2);
    expect(code, isNot(other.code));
    bia.dispose();
    await s.close();
  });

  testWidgets('convite da partida de que saiu leva de volta a ela', (
    tester,
  ) async {
    final s = await InviteScene.open(tester, players: 2);
    await leaveMatch(s);
    await s.tapLink(s.room.code);
    await s.wait(() => find.byType(GameScreen).evaluate().isNotEmpty);
    expect(s.room.seats.last.connected, isTrue);
    await s.close();
  });
}
