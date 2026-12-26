import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:vludo_server/vludo_server.dart';

import 'helpers.dart';

void main() {
  late Lobby lobby;
  setUp(() => lobby = Lobby());
  tearDown(() => lobby.dispose());

  const android = 'Mozilla/5.0 (Linux; Android 16) Chrome/140 Mobile';
  const iphone = 'Mozilla/5.0 (iPhone; CPU iPhone OS 19_0 like Mac OS X)';
  const config = InviteConfig(androidPackage: 'com.thymont.ludo.dev');

  Future<(int, String)> open(
    String path, {
    String agent = android,
    String language = 'pt-BR,pt;q=0.9',
    InviteConfig invite = config,
    String host = 'vludo.example',
  }) async {
    final res = await buildHandler(lobby, invite: invite)(
      Request(
        'GET',
        Uri.parse('http://localhost$path'),
        headers: {
          'user-agent': agent,
          'accept-language': language,
          'host': host,
          'x-forwarded-proto': 'https',
        },
      ),
    );
    return (res.statusCode, await res.readAsString());
  }

  (Player, String) create(int players) {
    final p = Player(lobby)
      ..say({'type': 'create', 'name': 'Ana', 'players': players});
    return (p, p.code);
  }

  test('no Android oferece abrir no app e jogar no navegador', () async {
    final (_, code) = create(2);
    final (status, html) = await open('/sala/${code.toLowerCase()}');
    expect(status, 200);
    expect(html, contains('<div class="code">$code</div>'));
    expect(
      html,
      contains(
        'intent://vludo.example/sala/$code#Intent;scheme=https;'
        'package=com.thymont.ludo.dev;',
      ),
    );
    expect(html, contains('href="/app/?sala=$code"'));
    expect(html, contains('content="https://vludo.example/app/icons/'));
    expect(html, isNot(contains('class="note"')));
    expect(html, isNot(contains('Play Store')));
  });

  test('no iPhone, só o navegador', () async {
    final (_, code) = create(2);
    final (_, html) = await open('/sala/$code', agent: iphone);
    expect(html, isNot(contains('intent://')));
    expect(html, contains('/app/?sala=$code'));
  });

  test('voltou sem achar o app: explica em vez de tentar de novo', () async {
    final (_, code) = create(2);
    final (_, html) = await open('/sala/$code?app=nao');
    expect(html, contains('Não deu para abrir no app'));
    expect(html, isNot(contains('intent://')));
  });

  test('no lançamento oferece a loja', () async {
    final (_, html) = await open(
      '/sala/ABCD',
      invite: const InviteConfig(storeUrl: 'https://loja.example/v?a=1&b=2'),
    );
    expect(html, contains('https:&#47;&#47;loja.example&#47;v?a=1&amp;b=2'));
  });

  test('sala cheia, começada ou encerrada', () async {
    final (_, big) = create(3);
    Player(lobby).say({'type': 'join', 'code': big, 'name': 'B'});
    expect((await open('/sala/$big')).$2, isNot(contains('class="note"')));

    final (_, code) = create(2);
    Player(lobby).say({'type': 'join', 'code': code, 'name': 'B'});
    expect((await open('/sala/$code')).$2, contains('já começou'));
    lobby.rooms[code]!.phase = RoomPhase.lobby;
    expect((await open('/sala/$code')).$2, contains('está cheia'));
    expect((await open('/sala/ZZZZ')).$2, contains('já foi encerrada'));
  });

  test(
    'códigos impossíveis e endereços estranhos não entram na página',
    () async {
      for (final path in [
        '/sala/',
        '/sala/ABCDE',
        '/sala/%3Cb%3E',
        '/sala/AB/C',
      ]) {
        expect((await open(path)).$1, 404, reason: path);
      }
      final (_, html) = await open('/sala/ABCD', host: '"><script>');
      expect(html, isNot(contains('<script>')));
    },
  );

  test('a página fala o idioma do navegador; sem ele, inglês', () async {
    Future<String> page(String l) async =>
        (await open('/sala/ABCD', language: l)).$2;
    expect(await page('fr-CA,en;q=0.5'), contains('lang="fr"'));
    expect(await page('de,es;q=0.8'), contains('lang="es"'));
    expect(await page('ja'), contains('lang="en"'));
  });

  test('assetlinks autoriza só o app configurado', () async {
    Future<Response> links(InviteConfig c) async =>
        await buildHandler(lobby, invite: c)(
          Request(
            'GET',
            Uri.parse('http://localhost/.well-known/assetlinks.json'),
          ),
        );
    final res = await links(
      InviteConfig.fromEnvironment(const {
        'VLUDO_ANDROID_PACKAGE': 'com.thymont.ludo',
        'VLUDO_ANDROID_SHA256': 'aa:bb, CC:DD',
      }),
    );
    expect(res.headers['content-type'], 'application/json');
    final target =
        (jsonDecode(await res.readAsString()) as List).single
            as Map<String, Object?>;
    expect(target['target'], {
      'namespace': 'android_app',
      'package_name': 'com.thymont.ludo',
      'sha256_cert_fingerprints': ['AA:BB', 'CC:DD'],
    });
    final none = await links(
      InviteConfig.fromEnvironment(const {
        'VLUDO_ANDROID_PACKAGE': 'com.thymont.ludo',
        'VLUDO_ANDROID_SHA256': '',
      }),
    );
    expect(await none.readAsString(), '[]');
  });

  test(
    'página inicial: sem o jogo no navegador; a loja, só no lançamento',
    () async {
      final (status, html) = await open('/');
      expect(status, 200);
      expect(html, isNot(contains('href="/app/"')));
      expect(html, contains('chega em breve à Play Store'));
      expect(html, contains('/privacidade/v-ludo/'));
      expect(html, isNot(contains('noindex')));
      final (_, launch) = await open(
        '/',
        invite: const InviteConfig(storeUrl: 'https://loja.example/v'),
      );
      expect(launch, contains('Instalar pela Play Store'));
      expect(launch, isNot(contains('em breve')));
    },
  );

  test('www leva ao endereço sem www, menos o assetlinks', () async {
    Future<Response> get(String path) async => await buildHandler(lobby)(
      Request(
        'GET',
        Uri.parse('http://localhost$path'),
        headers: {'host': 'www.vludo.com.br', 'x-forwarded-proto': 'https'},
      ),
    );
    final res = await get('/sala/ABCD');
    expect(res.statusCode, 301);
    expect(res.headers['location'], 'https://vludo.com.br/sala/ABCD');
    expect((await get('/.well-known/assetlinks.json')).statusCode, 200);
  });

  test('a sala diz em que endereço fica o convite', () {
    final other = Lobby(inviteUrl: 'https://vludo.com.br');
    addTearDown(other.dispose);
    final p = Player(other)
      ..say({'type': 'create', 'name': 'Ana', 'players': 2});
    final room = p.peer.last('room')['room']! as Map;
    expect(room['inviteUrl'], 'https://vludo.com.br');
  });
}
