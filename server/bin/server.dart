import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:vludo_server/vludo_server.dart';

/// Inicia o servidor. A porta vem da variável PORT (como nos provedores de
/// nuvem) e, se não houver, usa 8080.
Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final invite = InviteConfig.fromEnvironment(Platform.environment);
  final lobby = Lobby(
    inviteUrl: invite.publicUrl,
    minProtocol: minProtocolFrom(Platform.environment),
    minBuild: minBuildFrom(Platform.environment),
  );
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(
        buildHandler(
          lobby,
          testPage: loadTestPage(),
          appDir: appWebDir(),
          landingDir: landingPageDir(),
          invite: invite,
          hideFromSearch: Platform.environment['VLUDO_TEST_SERVER'] == '1',
        ),
      );

  // Aceita conexões de outros aparelhos da rede (ex.: o celular no Wi-Fi).
  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  stdout.writeln('Servidor V-Ludo no ar na porta ${server.port}.');
  stdout.writeln('Página de teste: http://localhost:${server.port}/teste');
  stdout.writeln(
    'App (depois do build web): http://localhost:${server.port}/play/',
  );
  stdout.writeln('Para parar: Ctrl+C');
}
