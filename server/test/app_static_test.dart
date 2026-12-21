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
    File('${dir.path}/index.html').writeAsStringSync('<html>app</html>');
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

  test('sem build, /app/ não existe', () async {
    final h = buildHandler(lobby, appDir: '${dir.path}/nada');
    final res = await h(Request('GET', Uri.parse('http://localhost/app/')));
    expect(res.statusCode, 404);
  });
}
