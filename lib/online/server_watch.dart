import 'dart:async';

import 'package:flutter/foundation.dart';

import 'online_client.dart';

/// Confere o servidor de tempos em tempos, desde a abertura do app, e avisa
/// as telas quando algo muda.
///
/// Uma versão obrigatória vale para o app inteiro, mas só enquanto o
/// servidor responde: sem conexão com ele, o jogo local segue normal. Por
/// isso a exigência não fica guardada no aparelho.
class ServerWatch extends ChangeNotifier {
  ServerWatch(this._probe);

  final Future<ServerCheck> Function() _probe;

  /// Espera até conferir de novo: com o servidor respondendo e fora do ar.
  static const _whenUp = Duration(seconds: 30);
  static const _whenDown = Duration(seconds: 20);

  ServerCheck? _last;
  Timer? _next;
  bool _checking = false;
  bool _disposed = false;

  /// O servidor não respondeu na última conferida. Falso enquanto não se
  /// sabe.
  bool get down => _last == ServerCheck.down;

  /// O servidor respondeu que esta versão não pode mais ser usada.
  bool get updateRequired => _last == ServerCheck.updateRequired;

  Future<void> check() async {
    if (_checking || _disposed) return;
    _checking = true;
    _next?.cancel();
    final result = await _probe();
    _checking = false;
    if (_disposed) return;
    _next = Timer(result == ServerCheck.down ? _whenDown : _whenUp, check);
    if (result == _last) return;
    _last = result;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _next?.cancel();
    super.dispose();
  }
}
