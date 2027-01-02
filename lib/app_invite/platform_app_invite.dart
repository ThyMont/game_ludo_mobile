/// O convite da página, no navegador; nos celulares, nenhum.
library;

export 'no_app_invite.dart'
    if (dart.library.js_interop) 'web_app_invite.dart'
    show createAppInvite;
