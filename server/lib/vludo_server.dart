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
/// * `/`: página inicial do endereço;
/// * `/teste`: página simples para testar salas pelo navegador;
/// * `/app/`: o app (build web), se [appDir] existir, para testar pelo
///   celular no mesmo Wi-Fi;
/// * `/previa/NOME/`: páginas em avaliação, das pastas de [previews] (só no
///   servidor de testes).
Handler buildHandler(
  Lobby lobby, {
  String? testPage,
  String? appDir,
  Map<String, String> previews = const {},
  InviteConfig invite = const InviteConfig(),
}) {
  final app = appDir != null && Directory(appDir).existsSync()
      ? createStaticHandler(appDir, defaultDocument: 'index.html')
      : null;
  final previewHandlers = {
    for (final MapEntry(key: name, value: dir) in previews.entries)
      if (Directory(dir).existsSync())
        name: createStaticHandler(dir, defaultDocument: 'index.html'),
  };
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

  return (Request request) async {
    final path = request.url.path;
    // O Android não aceita redirecionamento no assetlinks.json.
    if (path != '.well-known/assetlinks.json') {
      if (withoutWww(request) case final redirect?) return redirect;
    }
    if (app != null && (path == 'app' || path.startsWith('app/'))) {
      if (path == 'app') return Response.movedPermanently('/app/');
      return app(request.change(path: 'app'));
    }
    if (request.url.pathSegments case ['previa', final name, ...final rest]) {
      final page = previewHandlers[name];
      if (page == null) return Response.notFound('Não encontrado');
      if (rest.isEmpty) return Response.movedPermanently('/previa/$name/');
      final response = await page(request.change(path: 'previa/$name'));
      // Página em avaliação: fora dos buscadores e sempre a versão atual.
      return response.change(
        headers: {'x-robots-tag': 'noindex', 'cache-control': 'no-cache'},
      );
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
      case '':
        return homePage(request, invite);
      case 'teste':
        if (testPage != null) {
          return Response.ok(
            testPage,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }
    }
    return Response.notFound('Não encontrado');
  };
}

/// Pasta do build web do app (`build/web` na raiz do projeto), ou a da
/// variável VLUDO_WEB.
String appWebDir() =>
    Platform.environment['VLUDO_WEB'] ??
    File.fromUri(Platform.script.resolve('../../build/web')).path;

/// Páginas em avaliação da variável VLUDO_PREVIEWS, no formato
/// `nome=pasta,nome=pasta`. Sem a variável, nenhuma.
Map<String, String> previewDirs(Map<String, String> environment) => {
  for (final item in (environment['VLUDO_PREVIEWS'] ?? '').split(','))
    if (item.split('=') case [final name, final dir]) name.trim(): dir.trim(),
};

/// Lê a página de teste que fica em `web/index.html`, se existir.
String? loadTestPage() {
  final file = File.fromUri(Platform.script.resolve('../web/index.html'));
  return file.existsSync() ? file.readAsStringSync() : null;
}
