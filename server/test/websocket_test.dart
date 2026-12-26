import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';
import 'package:web_socket_channel/io.dart';

/// Sobe o servidor de verdade numa porta livre e joga por WebSocket.
void main() {
  late HttpServer server;
  late Lobby lobby;

  setUp(() async {
    lobby = Lobby();
    server = await io.serve(
      buildHandler(lobby, testPage: '<html>teste</html>'),
      InternetAddress.loopbackIPv4,
      0,
    );
  });
  tearDown(() async {
    lobby.dispose();
    await server.close(force: true);
  });

  Future<(IOWebSocketChannel, StreamIterator<Map<String, Object?>>)>
  open() async {
    final ch = IOWebSocketChannel.connect('ws://localhost:${server.port}/ws');
    await ch.ready;
    final it = StreamIterator(
      ch.stream.map((d) => jsonDecode(d as String) as Map<String, Object?>),
    );
    return (ch, it);
  }

  Future<Map<String, Object?>> next(
    StreamIterator<Map<String, Object?>> it,
    String type,
  ) async {
    while (await it.moveNext().timeout(const Duration(seconds: 5))) {
      if (it.current['type'] == type) return it.current;
    }
    throw StateError('conexão fechou antes de $type');
  }

  test('health e página de teste respondem', () async {
    final client = HttpClient();
    Future<String> get(String path) async {
      final req = await client.get('localhost', server.port, path);
      final res = await req.close();
      return res.transform(utf8.decoder).join();
    }

    expect(await get('/health'), 'ok');
    expect(await get('/teste'), contains('teste'));
    client.close();
  });

  test('duas conexões criam, entram e jogam', () async {
    final (a, ai) = await open();
    a.sink.add(jsonEncode({'type': 'create', 'name': 'Ana', 'players': 2}));
    final code = (await next(ai, 'joined'))['code'];

    final (b, bi) = await open();
    b.sink.add(jsonEncode({'type': 'join', 'name': 'Bia', 'code': code}));
    expect((await next(bi, 'joined'))['color'], 'yellow');

    final game = await next(ai, 'game');
    await next(bi, 'game');
    final state = game['state'] as Map;
    final first =
        (state['players'] as List)[state['currentPlayerIndex'] as int];
    final starter = first == 'red' ? a : b;
    starter.sink.add(jsonEncode({'type': 'roll'}));

    final rolledA = await next(ai, 'game');
    final rolledB = await next(bi, 'game');
    expect((rolledA['events'] as List).first['type'], 'diceRolled');
    expect(rolledB['events'], rolledA['events']);

    await a.sink.close();
    final room = await next(bi, 'room');
    final seats = (room['room'] as Map)['seats'] as List;
    expect(seats.firstWhere((s) => s['name'] == 'Ana')['connected'], isFalse);
    await b.sink.close();
  });
}
