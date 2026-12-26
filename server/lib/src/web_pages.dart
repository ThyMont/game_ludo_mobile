import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'lobby.dart';
import 'room.dart';

/// Dados do convite que mudam entre o servidor de testes e o dos jogadores.
class InviteConfig {
  const InviteConfig({
    this.androidPackage,
    this.fingerprints = const [],
    this.storeUrl,
    this.publicUrl = '',
  });

  /// Lê as variáveis de ambiente (veja fly.toml e fly.dev.toml).
  factory InviteConfig.fromEnvironment(Map<String, String> env) {
    String? value(String name) {
      final v = env[name]?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    return InviteConfig(
      androidPackage: value('VLUDO_ANDROID_PACKAGE'),
      fingerprints: [
        for (final f in (value('VLUDO_ANDROID_SHA256') ?? '').split(','))
          if (f.trim().isNotEmpty) f.trim().toUpperCase(),
      ],
      storeUrl: value('VLUDO_STORE_URL'),
      publicUrl: value('VLUDO_PUBLIC_URL') ?? '',
    );
  }

  /// ID do app Android que abre os links deste servidor.
  final String? androidPackage;

  /// SHA-256 dos certificados que assinam esse app. Na Play Store vale o da
  /// chave de assinatura do Google, não o da chave de envio.
  final List<String> fingerprints;

  /// Página do app na loja. Sem ela (teste fechado), a página não oferece
  /// instalar.
  final String? storeUrl;

  /// Endereço público dos convites, como `https://vludo.com.br`. Vazio, o
  /// app usa o do próprio servidor.
  final String publicUrl;

  /// Conteúdo de `/.well-known/assetlinks.json`: diz ao Android que o app
  /// pode abrir os links deste endereço sem perguntar.
  String get assetLinks => jsonEncode([
    if (androidPackage != null && fingerprints.isNotEmpty)
      {
        'relation': ['delegate_permission/common.handle_all_urls'],
        'target': {
          'namespace': 'android_app',
          'package_name': androidPackage,
          'sha256_cert_fingerprints': fingerprints,
        },
      },
  ]);
}

final _validCode = RegExp(r'^[A-Z0-9]{4}$');

/// Endereço com `www.` leva ao mesmo lugar sem ele.
Response? withoutWww(Request request) {
  final host = request.headers['host'] ?? '';
  if (!host.startsWith('www.')) return null;
  final origin = _origin(request).replaceFirst('://www.', '://');
  final url = request.requestedUri;
  final query = url.hasQuery ? '?${url.query}' : '';
  return Response.movedPermanently('$origin${url.path}$query');
}

/// Página de `/sala/CODIGO`, para quem toca no convite sem o app (ou com uma
/// versão que ainda não abre o link).
Response invitePage(Request request, Lobby lobby, InviteConfig config) {
  final segments = request.url.pathSegments;
  final code = segments.length > 1 ? segments[1].toUpperCase() : '';
  if (segments.length > 2 || !_validCode.hasMatch(code)) {
    return Response.notFound('Não encontrado');
  }
  final t = _Texts.of(request.headers['accept-language']);
  final room = lobby.rooms[code];
  final closed = switch (room) {
    Room(kind: RoomKind.private, phase: RoomPhase.lobby, isFull: false) => null,
    Room(kind: RoomKind.private, phase: RoomPhase.lobby) => t.full,
    Room(kind: RoomKind.private, phase: RoomPhase.playing) => t.playing,
    _ => t.gone,
  };
  // Quem já tem lugar na sala volta por aqui mesmo com ela cheia.
  final origin = _origin(request);
  final android = RegExp(
    'android',
    caseSensitive: false,
  ).hasMatch(request.headers['user-agent'] ?? '');
  final package = config.androidPackage;
  final noApp = request.url.queryParameters['app'] == 'nao';
  final intent = Uri.encodeComponent('$origin/sala/$code?app=nao');
  final store = config.storeUrl;
  final body =
      '''
<img src="/app/icons/Icon-512.png" alt="V-Ludo">
<h1>${t.title}</h1>
${closed == null ? '<p>${t.subtitle}</p>' : ''}
<div class="code">$code</div>
${closed == null ? '' : '<p class="note">$closed</p>'}
${noApp ? '<p class="note">${t.noApp}</p>' : ''}
${android && package != null && !noApp ? '<a class="b m" href="intent://${Uri.parse(origin).authority}/sala/$code#Intent;scheme=${Uri.parse(origin).scheme};package=$package;S.browser_fallback_url=$intent;end">${t.openApp}</a>' : ''}
<a class="b${android && !noApp ? '' : ' m'}" href="/app/?sala=$code">${t.playWeb}</a>
${android && store != null ? '<a class="b" href="${const HtmlEscape().convert(store)}">${t.install}</a>' : ''}
<small>${t.manual}</small>
''';
  return _page(
    lang: t.lang,
    title: t.title,
    description: t.subtitle,
    origin: origin,
    body: body,
  );
}

/// Página inicial do endereço: o que é o jogo e por onde jogar.
Response homePage(Request request, InviteConfig config) {
  final t = _Texts.of(request.headers['accept-language']);
  final store = config.storeUrl;
  return _page(
    lang: t.lang,
    title: 'V-Ludo',
    description: t.about,
    origin: _origin(request),
    index: true,
    body:
        '''
<img src="/app/icons/Icon-512.png" alt="">
<h1>V-Ludo</h1>
<p>${t.about}</p>
${store == null ? '' : '<a class="b m" href="${const HtmlEscape().convert(store)}">${t.install}</a>'}
<a class="b${store == null ? ' m' : ''}" href="/app/">${t.playWeb}</a>
${store == null ? '<p>${t.soon}</p>' : ''}
<small><a href="$_privacyUrl">${t.privacy}</a> · <a href="mailto:$_contact">$_contact</a></small>
''',
  );
}

const _privacyUrl = 'https://thymont.github.io/privacidade/v-ludo/';
const _contact = 'contato.thymont@gmail.com';

Response _page({
  required String lang,
  required String title,
  required String description,
  required String origin,
  required String body,
  bool index = false,
}) => Response.ok(
  '''
<!DOCTYPE html>
<html lang="$lang">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
${index ? '' : '<meta name="robots" content="noindex">'}
<title>$title</title>
<meta property="og:title" content="$title">
<meta property="og:description" content="$description">
<meta property="og:image" content="$origin/app/icons/Icon-512.png">
<link rel="icon" href="/app/favicon.png">
<style>
:root{--bg:#f4f5f7;--card:#fff;--ink:#1b1d28;--muted:#5d6275;--main:#505a92;--on:#fff;--line:#c9ccd8}
@media(prefers-color-scheme:dark){:root{--bg:#121318;--card:#1d1f28;--ink:#ececf4;--muted:#a9adbf;--main:#bac3ff;--on:#222c61;--line:#444859}}
*{box-sizing:border-box}
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;padding:20px;background:var(--bg);color:var(--ink);font:16px/1.45 system-ui,sans-serif}
main{width:100%;max-width:400px;background:var(--card);border-radius:20px;padding:24px;text-align:center}
img{width:88px;height:88px;border-radius:20px}
h1{font-size:22px;margin:12px 0 4px}
p{margin:0 0 14px;color:var(--muted)}
.code{font-size:40px;font-weight:800;letter-spacing:8px;margin:6px 0 14px 8px;user-select:all}
.note{color:var(--ink);background:var(--bg);border-radius:12px;padding:10px 14px}
a.b{display:block;padding:14px;border-radius:26px;margin:10px 0;text-decoration:none;font-weight:700;border:1px solid var(--line);color:var(--ink)}
a.m{background:var(--main);border-color:var(--main);color:var(--on)}
small,small a{color:var(--muted)}
</style>
</head>
<body>
<main>
$body</main>
</body>
</html>
''',
  headers: {
    'content-type': 'text/html; charset=utf-8',
    'cache-control': 'no-store',
    'vary': 'accept-language, user-agent',
  },
);

/// Endereço público: atrás do Fly a conexão chega aqui em http.
String _origin(Request request) {
  final host = request.headers['host'] ?? request.requestedUri.authority;
  final safe = RegExp(r'^[A-Za-z0-9.\-]+(:\d+)?$').hasMatch(host);
  final https = request.headers['x-forwarded-proto'] == 'https';
  return '${https ? 'https' : 'http'}://'
      '${safe ? host : request.requestedUri.authority}';
}

/// Textos da página nos idiomas do app; sem um deles, inglês.
enum _Texts {
  pt(
    lang: 'pt-BR',
    title: 'Convite para jogar V-Ludo',
    subtitle: 'Seus amigos esperam por você nesta sala.',
    about: 'O ludo de sempre, contra a máquina ou online com os amigos.',
    soon: 'O app para Android está em teste e chega em breve à Play Store.',
    privacy: 'Política de privacidade',
    openApp: 'Abrir no V-Ludo',
    playWeb: 'Jogar no navegador',
    install: 'Instalar pela Play Store',
    noApp: 'Não deu para abrir no app. Instale ou atualize o V-Ludo, ou jogue pelo navegador.',
    manual: 'No app: Online, Sala com amigos e o código acima.',
    full: 'Esta sala está cheia.',
    playing: 'A partida desta sala já começou.',
    gone: 'Esta sala já foi encerrada. Peça um convite novo.',
  ),
  en(
    lang: 'en',
    title: 'You’re invited to play V-Ludo',
    subtitle: 'Your friends are waiting in this room.',
    about: 'The classic ludo, against the computer or online with friends.',
    soon: 'The Android app is in testing and coming soon to the Play Store.',
    privacy: 'Privacy policy',
    openApp: 'Open in V-Ludo',
    playWeb: 'Play in the browser',
    install: 'Install from the Play Store',
    noApp: 'We couldn’t open the app. Install or update V-Ludo, or play in the browser.',
    manual: 'In the app: Online, Room with friends and the code above.',
    full: 'This room is full.',
    playing: 'This room’s game has already started.',
    gone: 'This room is closed. Ask for a new invite.',
  ),
  es(
    lang: 'es',
    title: 'Invitación para jugar a V-Ludo',
    subtitle: 'Tus amigos te esperan en esta sala.',
    about: 'El ludo de siempre, contra la máquina o en línea con amigos.',
    soon: 'La app para Android está en pruebas y llegará pronto a Play Store.',
    privacy: 'Política de privacidad',
    openApp: 'Abrir en V-Ludo',
    playWeb: 'Jugar en el navegador',
    install: 'Instalar desde Play Store',
    noApp: 'No se pudo abrir la app. Instala o actualiza V-Ludo, o juega en el navegador.',
    manual: 'En la app: En línea, Sala con amigos y el código de arriba.',
    full: 'Esta sala está llena.',
    playing: 'La partida de esta sala ya empezó.',
    gone: 'Esta sala ya se cerró. Pide una invitación nueva.',
  ),
  fr(
    lang: 'fr',
    title: 'Invitation à jouer à V-Ludo',
    subtitle: 'Tes amis t’attendent dans cette salle.',
    about: 'Le ludo de toujours, contre l’ordinateur ou en ligne entre amis.',
    soon: 'L’application Android est en test et arrive bientôt sur le Play Store.',
    privacy: 'Politique de confidentialité',
    openApp: 'Ouvrir dans V-Ludo',
    playWeb: 'Jouer dans le navigateur',
    install: 'Installer depuis le Play Store',
    noApp: 'Impossible d’ouvrir l’application. Installe ou mets à jour V-Ludo, ou joue dans le navigateur.',
    manual:
        'Dans l’application : En ligne, Salle entre amis et le code ci-dessus.',
    full: 'Cette salle est pleine.',
    playing: 'La partie de cette salle a déjà commencé.',
    gone: 'Cette salle est fermée. Demande une nouvelle invitation.',
  );

  const _Texts({
    required this.lang,
    required this.title,
    required this.subtitle,
    required this.about,
    required this.soon,
    required this.privacy,
    required this.openApp,
    required this.playWeb,
    required this.install,
    required this.noApp,
    required this.manual,
    required this.full,
    required this.playing,
    required this.gone,
  });

  final String about, soon, privacy;
  final String lang, title, subtitle, openApp, playWeb, install, noApp;
  final String manual, full, playing, gone;

  /// Primeiro idioma aceito pelo navegador que o jogo conhece.
  static _Texts of(String? header) {
    for (final part in (header ?? '').toLowerCase().split(',')) {
      final code = part.trim().split(RegExp('[-;]')).first;
      for (final t in values) {
        if (t.name == code) return t;
      }
    }
    return en;
  }
}
