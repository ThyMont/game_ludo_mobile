import 'package:flutter/widgets.dart';

/// Convite para uma sala que chegou por um link e ainda não foi usado.
class Invites extends ChangeNotifier with WidgetsBindingObserver {
  Invites([this._code]);

  bool _listening = false;

  /// Passa a receber os links tocados com o app aberto. Tem de vir antes do
  /// MaterialApp, que os trataria como nome de tela.
  void listen() {
    if (_listening) return;
    _listening = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    if (!isInvite(routeInformation.uri)) {
      // O link do jogo só traz o app para a frente, na tela em que estava.
      return isGame(routeInformation.uri);
    }
    final code = codeIn(routeInformation.uri);
    if (code != null) receive(code);
    return true;
  }

  @override
  void dispose() {
    if (_listening) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String? _code;
  String? get code => _code;

  void receive(String code) {
    _code = code;
    notifyListeners();
  }

  /// Convite usado, ou deixado de lado.
  void clear() => _code = null;

  static final _valid = RegExp(r'^[A-Z0-9]{4}$');

  /// O link é um convite (mesmo com o código errado)?
  static bool isInvite(Uri link) =>
      link.pathSegments.firstOrNull == 'sala' ||
      link.queryParameters.containsKey('sala');

  /// O link é o do jogo (`https://servidor/play`)?
  static bool isGame(Uri link) => link.pathSegments.firstOrNull == 'play';

  /// Código da sala em `https://servidor/sala/K7QX` ou, no navegador, em
  /// `/play/?sala=K7QX`.
  static String? codeIn(Uri link) {
    final segments = link.pathSegments;
    final raw = segments.length == 2 && segments.first == 'sala'
        ? segments.last
        : link.queryParameters['sala'];
    final code = raw?.toUpperCase();
    return code != null && _valid.hasMatch(code) ? code : null;
  }

  /// Link do convite em [base] ou, se vier vazio, no servidor [socketUrl]
  /// (`wss://servidor/ws`).
  static Uri link(String socketUrl, String code, {String base = ''}) {
    if (base.isNotEmpty) return Uri.parse('$base/sala/$code');
    final server = Uri.parse(socketUrl);
    return Uri(
      scheme: server.scheme == 'wss' ? 'https' : 'http',
      host: server.host,
      port: server.hasPort ? server.port : null,
      path: '/sala/$code',
    );
  }
}
