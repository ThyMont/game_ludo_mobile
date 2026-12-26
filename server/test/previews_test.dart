import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';

/// Páginas em avaliação em /previa/NOME/, só quando configuradas.
void main() {
  late Directory dir;
  late Lobby lobby;
  late Handler handler;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('vludo_previa');
    Directory('${dir.path}/css').createSync();
    File('${dir.path}/index.html').writeAsStringSync('<html>previa</html>');
    File('${dir.path}/css/site.css').writeAsStringSync('body{}');
    lobby = Lobby();
    handler = buildHandler(lobby, previews: {'animada': dir.path});
  });
  tearDown(() {
    lobby.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<Response> get(String path) async =>
      await handler(Request('GET', Uri.parse('http://localhost$path')));

  test('abre o index e os arquivos, fora dos buscadores', () async {
    final index = await get('/previa/animada/');
    expect(index.statusCode, 200);
    expect(await index.readAsString(), contains('previa'));
    expect(index.headers['x-robots-tag'], 'noindex');
    expect((await get('/previa/animada/css/site.css')).statusCode, 200);
  });

  test('sem barra redireciona', () async {
    final res = await get('/previa/animada');
    expect(res.statusCode, 301);
    expect(res.headers['location'], '/previa/animada/');
  });

  test('página desconhecida ou servidor sem prévias dá 404', () async {
    expect((await get('/previa/outra/')).statusCode, 404);
    final semPrevias = buildHandler(lobby);
    final res = await semPrevias(
      Request('GET', Uri.parse('http://localhost/previa/animada/')),
    );
    expect(res.statusCode, 404);
  });

  test('lê a variável VLUDO_PREVIEWS', () {
    expect(previewDirs({'VLUDO_PREVIEWS': 'a=/x,b=/y'}), {
      'a': '/x',
      'b': '/y',
    });
    expect(previewDirs({}), isEmpty);
  });
}
