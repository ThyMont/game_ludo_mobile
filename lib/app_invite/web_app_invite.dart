import 'dart:js_interop';

import 'app_invite.dart';

/// O que `web/convite/convite.js` oferece ao jogo.
@JS('vludoConvite')
external _Page? get _page;

extension type _Page(JSObject _) implements JSObject {
  external String cartao();
  external String cartaoInicial();
  external String cabecalho();
  external void aceitar();
  external void recusar();
  external void recusarInicial();
}

AppInvite? createAppInvite() => switch (_page) {
  null => null,
  final page => _WebAppInvite(page),
};

class _WebAppInvite implements AppInvite {
  const _WebAppInvite(this._page);
  final _Page _page;

  @override
  AppInviteKind? get card => _kind(_page.cartao());

  @override
  AppInviteKind? get homeCard => _kind(_page.cartaoInicial());

  @override
  HeaderInvite? get header => switch (_kind(_page.cabecalho())) {
    null => null,
    final kind => (kind: kind, link: Uri.base.resolve('/play/?convite=1')),
  };

  static AppInviteKind? _kind(String name) => switch (name) {
    'teste' => AppInviteKind.closedTest,
    'loja' => AppInviteKind.store,
    'inicio' => AppInviteKind.homeScreen,
    _ => null,
  };

  @override
  void accept() => _page.aceitar();

  @override
  void dismiss() => _page.recusar();

  @override
  void dismissHome() => _page.recusarInicial();
}
