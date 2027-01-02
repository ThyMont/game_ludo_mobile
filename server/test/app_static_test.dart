import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';

/// O servidor entrega o build web do app em /app/.
void main() {
  late Directory dir;
  late Lobby lobby;
  late Handler handler;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('vludo_web');
    File('${dir.path}/index.html')
        .writeAsStringSync('<html><base href="/app/">app</html>');
    File('${dir.path}/main.dart.js').writeAsStringSync('// js');
    lobby = Lobby();
    handler = buildHandler(lobby, appDir: dir.path);
  });
  tearDown(() {
    lobby.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<Response> get(String path) async =>
      await handler(Request('GET', Uri.parse('http://localhost$path')));

  test('/app/ abre o index e os arquivos do build', () async {
    final index = await get('/app/');
    expect(index.statusCode, 200);
    expect(await index.readAsString(), contains('app'));
    final js = await get('/app/main.dart.js');
    expect(js.statusCode, 200);
  });

  test('/app sem barra redireciona', () async {
    final res = await get('/app');
    expect(res.statusCode, 301);
    expect(res.headers['location'], '/app/');
  });

  test('/play/ abre o mesmo app com a sua própria base', () async {
    final index = await get('/play/?sala=K7QX');
    expect(index.statusCode, 200);
    expect(index.headers['content-type'], contains('text/html'));
    expect(await index.readAsString(), contains('<base href="/play/">'));
    expect((await get('/play/main.dart.js')).statusCode, 200);
    expect(await (await get('/app/')).readAsString(), contains('"/app/"'));
  });

  test('/play sem barra redireciona e mantém o convite', () async {
    expect((await get('/play')).headers['location'], '/play/');
    final res = await get('/play?sala=K7QX');
    expect(res.headers['location'], '/play/?sala=K7QX');
  });

  test('no endereço público, /app leva para /play', () async {
    final h = buildHandler(
      lobby,
      appDir: dir.path,
      invite: const InviteConfig(publicUrl: 'https://vludo.example'),
    );
    Future<Response> open(String host, String path) async => await h(
      Request('GET', Uri.parse('https://$host$path'), headers: {'host': host}),
    );
    for (final path in ['/app', '/app/']) {
      final res = await open('vludo.example', '$path?sala=K7QX');
      expect(res.statusCode, 302);
      expect(res.headers['location'], '/play/?sala=K7QX');
    }
    expect((await open('vludo.example', '/app/main.dart.js')).statusCode, 200);
    expect((await open('antigo.example', '/app/')).statusCode, 200);
    final stay = await open('vludo.example', '/app/?sala=K7QX&navegador=1');
    expect(stay.statusCode, 200);
  });

  test('o servidor de testes pede para ficar fora dos buscadores', () async {
    final h = buildHandler(lobby, appDir: dir.path, hideFromSearch: true);
    for (final path in ['/play/', '/play/main.dart.js', '/health', '/nada']) {
      final res = await h(Request('GET', Uri.parse('http://localhost$path')));
      expect(res.headers['x-robots-tag'], 'noindex, nofollow', reason: path);
    }
    expect((await get('/play/')).headers['x-robots-tag'], isNull);
  });

  test('sem build, /app/ não existe', () async {
    final h = buildHandler(lobby, appDir: '${dir.path}/nada');
    final res = await h(Request('GET', Uri.parse('http://localhost/app/')));
    expect(res.statusCode, 404);
  });
}
