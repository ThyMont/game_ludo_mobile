import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';

/// A página inicial do endereço vem da pasta `landing` do projeto.
void main() {
  late Lobby lobby;
  late Handler handler;

  setUp(() {
    lobby = Lobby();
    handler = buildHandler(lobby, landingDir: '../landing', testPage: 'teste');
  });
  tearDown(() => lobby.dispose());

  Future<Response> get(String path) async =>
      await handler(Request('GET', Uri.parse('http://localhost$path')));

  test('/ abre a página, sem o jogo no navegador', () async {
    final res = await get('/');
    expect(res.statusCode, 200);
    expect(res.headers['content-type'], contains('text/html'));
    final html = await res.readAsString();
    expect(html, contains('testadores-v-ludo'));
    expect(html, contains('/privacidade/v-ludo/'));
    expect(html, isNot(contains('href="/app/"')));
    expect(html, isNot(contains('noindex')));
  });

  test('todos os arquivos citados na página existem', () async {
    final html = await (await get('/')).readAsString();
    final files = RegExp('(?:src|href)="([a-z]+/[^"]+)"')
        .allMatches(html)
        .map((m) => m[1]!)
        .toSet();
    expect(files, isNotEmpty);
    for (final file in files) {
      expect((await get('/$file')).statusCode, 200, reason: file);
    }
  });

  test('as outras rotas continuam valendo', () async {
    expect(await (await get('/health')).readAsString(), 'ok');
    expect(await (await get('/teste')).readAsString(), 'teste');
    expect((await get('/nada')).statusCode, 404);
  });

  test('sem a pasta, / não existe', () async {
    final h = buildHandler(lobby, landingDir: 'nada');
    final res = await h(Request('GET', Uri.parse('http://localhost/')));
    expect(res.statusCode, 404);
  });
}
