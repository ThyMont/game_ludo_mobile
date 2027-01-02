/// Servidor do modo online do V-Ludo.
library;

import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_static/shelf_static.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'src/web_pages.dart';
import 'src/lobby.dart';
import 'src/room.dart';

export 'src/web_pages.dart' show InviteConfig;
export 'src/lobby.dart';
export 'src/room.dart';

/// Conexão WebSocket vista pela sala.
class _SocketPeer implements Peer {
  _SocketPeer(this.channel);
  final WebSocketChannel channel;

  @override
  void send(Map<String, Object?> message) =>
      channel.sink.add(jsonEncode(message));
}

/// Rotas do servidor:
///
/// * `/ws`: conexão WebSocket do jogo;
/// * `/health`: responde `ok`, para o provedor saber que está no ar;
/// * `/sala/CODIGO`: página do convite, para quem não tem o app;
/// * `/.well-known/assetlinks.json`: autoriza o app Android a abrir esses
///   links direto;
/// * `/`: página inicial do endereço, da pasta [landingDir];
/// * `/teste`: página simples para testar salas pelo navegador;
/// * `/play/`: o app (build web), se [appDir] existir;
/// * `/app/`: o mesmo app, no endereço antigo; no endereço público do
///   convite, leva para `/play/`.
///
/// Com [hideFromSearch] (servidor de testes), pede aos buscadores para não
/// listar nenhuma página.
Handler buildHandler(
  Lobby lobby, {
  String? testPage,
  String? appDir,
  String? landingDir,
  InviteConfig invite = const InviteConfig(),
  bool hideFromSearch = false,
}) {
  final app = appDir != null && Directory(appDir).existsSync()
      ? createStaticHandler(appDir, defaultDocument: 'index.html')
      : null;
  final publicHost = Uri.parse(invite.publicUrl).authority;
  late final appIndex = _appIndex(appDir!, '/app/', invite);
  late final playIndex = _appIndex(appDir!, '/play/', invite);
  final landing = landingDir != null && Directory(landingDir).existsSync()
      ? createStaticHandler(landingDir, defaultDocument: 'index.html')
      : null;
  final ws = webSocketHandler((WebSocketChannel channel, String? _) {
    final session = lobby.connect(_SocketPeer(channel));
    channel.stream.listen(
      (data) {
        // Mensagens grandes demais não são do app: ignora.
        if (data is String && data.length <= 4096) session.onText(data);
      },
      onDone: session.onClose,
      onError: (_) => session.onClose(),
      cancelOnError: true,
    );
  }, pingInterval: const Duration(seconds: 20));

  Future<Response> handle(Request request) async {
    final path = request.url.path;
    // O Android não aceita redirecionamento no assetlinks.json.
    if (path != '.well-known/assetlinks.json') {
      if (withoutWww(request) case final redirect?) return redirect;
    }
    if (app != null && (path == 'app' || path.startsWith('app/'))) {
      // No endereço público só existe o /play: é o mesmo site, e o que o
      // navegador guardou continua lá. Os arquivos seguem em /app/.
      // Com `?navegador=1` fica aqui: no Android, o /play abre o app.
      final page = path == 'app' || path == 'app/' || path == 'app/index.html';
      final stay = request.url.queryParameters.containsKey('navegador');
      if (page && !stay && request.headers['host'] == publicHost) {
        final query = request.url.hasQuery ? '?${request.url.query}' : '';
        return Response.found('/play/$query');
      }
      if (path == 'app') return Response.movedPermanently('/app/');
      if (page) return _html(appIndex);
      return app(request.change(path: 'app'));
    }
    if (app != null && (path == 'play' || path.startsWith('play/'))) {
      if (path == 'play') {
        final query = request.url.hasQuery ? '?${request.url.query}' : '';
        return Response.movedPermanently('/play/$query');
      }
      if (path == 'play/' || path == 'play/index.html') {
        return _html(playIndex);
      }
      return app(request.change(path: 'play'));
    }
    if (path.startsWith('sala/')) return invitePage(request, lobby, invite);
    switch (path) {
      case '.well-known/assetlinks.json':
        return Response.ok(
          invite.assetLinks,
          headers: {'content-type': 'application/json'},
        );
      case 'ws':
        return ws(request);
      case 'health':
        return Response.ok('ok');
      case 'teste':
        if (testPage != null) {
          return Response.ok(
            testPage,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }
    }
    if (landing == null) return Response.notFound('Não encontrado');
    final response = await landing(request);
    // O navegador confere a versão a cada visita, para não misturar arquivos
    // de publicações diferentes.
    return response.change(headers: {'cache-control': 'no-cache'});
  }

  if (!hideFromSearch) return handle;
  return (request) async =>
      (await handle(request))
          .change(headers: {'x-robots-tag': 'noindex, nofollow'});
}

/// A página do app em [base]. O build é feito para `/app/`, e a base da página
/// decide o endereço que o navegador mostra e o dos arquivos.
///
/// Leva também o que o convite para baixar o app precisa saber
/// (`web/convite/convite.js`): o pacote e, depois do lançamento, a loja.
String _appIndex(String appDir, String base, InviteConfig invite) {
  final html = File('$appDir/index.html')
      .readAsStringSync()
      .replaceFirst('<base href="/app/">', '<base href="$base">');
  final package = invite.androidPackage;
  if (package == null) return html;
  const escape = HtmlEscape(HtmlEscapeMode.attribute);
  return html.replaceFirst(
    '</head>',
    '<meta name="vludo-app" data-pacote="${escape.convert(package)}" '
        'data-loja="${escape.convert(invite.storeUrl ?? '')}">\n</head>',
  );
}

Response _html(String page) => Response.ok(
  page,
  headers: {
    'content-type': 'text/html; charset=utf-8',
    'cache-control': 'no-cache',
  },
);

/// Pasta do build web do app (`build/web` na raiz do projeto), ou a da
/// variável VLUDO_WEB.
String appWebDir() =>
    Platform.environment['VLUDO_WEB'] ??
    File.fromUri(Platform.script.resolve('../../build/web')).path;

/// Pasta da página inicial (`landing` na raiz do projeto), ou a da variável
/// VLUDO_LANDING.
String landingPageDir() =>
    Platform.environment['VLUDO_LANDING'] ??
    File.fromUri(Platform.script.resolve('../../landing')).path;

/// Lê a página de teste que fica em `web/index.html`, se existir.
String? loadTestPage() {
  final file = File.fromUri(Platform.script.resolve('../web/index.html'));
  return file.existsSync() ? file.readAsStringSync() : null;
}
