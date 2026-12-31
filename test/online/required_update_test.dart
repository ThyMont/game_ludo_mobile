import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/game/game_setup.dart';
import 'package:ludo/game/saved_game.dart';
import 'package:ludo/main.dart';
import 'package:ludo/online/online_client.dart';
import 'package:ludo/storage/key_value_store.dart';
import 'package:ludo/ui/end_screen.dart';
import 'package:ludo/ui/game_screen.dart';
import 'package:ludo/ui/online_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

import '../game_screen_test.dart' show usePhone;
import '../second_place_screen_test.dart' show lastMove;

final _notice = find.text('Atualize o V-Ludo para continuar');

/// Passa da próxima conferida do servidor.
Future<void> _nextCheck(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 31));
  await tester.pump();
}

/// Um servidor qualquer, que responde a cada mensagem com [answer].
Future<HttpServer> _fakeServer({String? answer}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.transform(WebSocketTransformer()).listen((socket) {
    socket.listen((_) {
      if (answer != null) socket.add(answer);
    });
  });
  return server;
}

void main() {
  group('conferida do servidor', () {
    Future<String> serve(Lobby lobby) async {
      final server = await io.serve(
        buildHandler(lobby),
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() async {
        lobby.dispose();
        await server.close(force: true);
      });
      return 'ws://127.0.0.1:${server.port}/ws';
    }

    test('build abaixo do mínimo precisa atualizar', () async {
      final url = await serve(Lobby(minBuild: 4));
      expect(await probeServer(url, build: 3), ServerCheck.updateRequired);
      expect(await probeServer(url, build: 4), ServerCheck.up);
      // Sem saber a própria versão, não tranca o app.
      expect(await probeServer(url), ServerCheck.up);
    });

    test('versão antiga do online também vale para o app inteiro', () async {
      final url = await serve(Lobby(minProtocol: onlineProtocol + 1));
      expect(await probeServer(url, build: 9), ServerCheck.updateRequired);
    });

    test('um servidor de antes desta checagem conta como no ar', () async {
      final old = await _fakeServer(
        answer: '{"type":"error","code":"bad_message"}',
      );
      addTearDown(() => old.close(force: true));
      expect(
        await probeServer('ws://127.0.0.1:${old.port}/ws', build: 1),
        ServerCheck.up,
      );
    });

    test('sem conexão ou sem resposta, está fora do ar', () async {
      final mute = await _fakeServer();
      final url = 'ws://127.0.0.1:${mute.port}/ws';
      expect(
        await probeServer(
          url,
          build: 1,
          timeout: const Duration(milliseconds: 300),
        ),
        ServerCheck.down,
      );
      await mute.close(force: true);
      expect(await probeServer(url, build: 1), ServerCheck.down);
    });
  });

  testWidgets('o aviso toma o lugar da tela inicial', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      LudoApp(
        version: '0.1.0 (3)',
        serverProbe: (_) async => ServerCheck.updateRequired,
      ),
    );
    await tester.pump();
    expect(_notice, findsOneWidget);
    expect(find.text('Abrir a Play Store'), findsOneWidget);
    expect(find.text('Versão 0.1.0 (3)'), findsOneWidget);
    expect(find.text('Jogo local'), findsNothing);
    expect(find.text('Online'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sem conexão com o servidor, o jogo local segue normal', (
    tester,
  ) async {
    usePhone(tester);
    var answer = ServerCheck.down;
    await tester.pumpWidget(
      LudoApp(
        store: MemoryStore({'ludo.tutorialSeen': 'true'}),
        serverProbe: (_) async => answer,
      ),
    );
    await tester.pump();
    expect(_notice, findsNothing);
    expect(find.text('Jogo local'), findsOneWidget);

    // A internet voltou: agora precisa atualizar.
    answer = ServerCheck.updateRequired;
    await _nextCheck(tester);
    expect(_notice, findsOneWidget);

    // Caiu de novo: volta a poder jogar.
    answer = ServerCheck.down;
    await _nextCheck(tester);
    expect(_notice, findsNothing);
    expect(find.text('Jogo local'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a partida em andamento termina, mas não começa outra', (
    tester,
  ) async {
    usePhone(tester);
    final setup = LocalGameSetup.solo(PlayerColor.red, opponents: 1);
    final players = [
      for (final c in PlayerColor.values)
        if (setup.seats[c] != SeatType.empty) c,
    ];
    final bot = players.firstWhere((c) => c != PlayerColor.red);
    final store = MemoryStore({'ludo.tutorialSeen': 'true'});
    await GameSaves(store).save(
      SavedGame(
        setup: setup,
        state: lastMove(players, bot),
        lastRoll: 1,
        lastRollBy: bot,
      ),
    );
    var answer = ServerCheck.up;
    await tester.pumpWidget(
      LudoApp(store: store, serverProbe: (_) async => answer),
    );
    await tester.pump();
    await tester.tap(find.text('Continuar partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);

    answer = ServerCheck.updateRequired;
    await _nextCheck(tester);
    // Não interrompe: a máquina ganhou e o placar está na tela.
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(EndOverlay), findsOneWidget);
    expect(_notice, findsNothing);

    tester.widget<EndOverlay>(find.byType(EndOverlay)).onPlayAgain();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsNothing);
    expect(_notice, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ao voltar para o app, confere na hora', (tester) async {
    usePhone(tester);
    var answer = ServerCheck.up;
    await tester.pumpWidget(LudoApp(serverProbe: (_) async => answer));
    await tester.pump();
    answer = ServerCheck.updateRequired;
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();
    expect(_notice, findsOneWidget);
    expect(find.byType(OnlineScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final config in ['fly.toml', 'fly.dev.toml']) {
    test('$config não exige um build que ainda não existe', () {
      int number(String file, String pattern) => int.parse(
        RegExp(pattern).firstMatch(File(file).readAsStringSync())!.group(1)!,
      );
      expect(
        number(config, r'VLUDO_MIN_BUILD = "(\d+)"'),
        lessThanOrEqualTo(number('pubspec.yaml', r'version: \S+\+(\d+)')),
      );
    });
  }
}
