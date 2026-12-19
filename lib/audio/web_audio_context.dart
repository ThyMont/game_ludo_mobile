import 'dart:js_interop';

import 'package:web/web.dart' as web;

web.AudioContext? _context;
final List<void Function()> _onUnlock = [];
bool _listening = false;

/// O único contexto de áudio da página, dividido entre efeitos e música
/// (o Chrome do Android limita quantos uma página pode abrir).
web.AudioContext sharedAudioContext() => _context ??= web.AudioContext();

/// Navegadores só liberam o áudio depois de um toque ou tecla. Chama [then]
/// assim que o contexto estiver liberado (na hora, se já estiver).
void whenAudioUnlocked(void Function() then) {
  final ctx = sharedAudioContext();
  if (ctx.state == 'running') {
    then();
    return;
  }
  _onUnlock.add(then);
  if (_listening) return;
  _listening = true;
  void unlock(web.Event _) {
    ctx.resume().toDart.then((_) {
      if (ctx.state != 'running') return;
      final pending = List.of(_onUnlock);
      _onUnlock.clear();
      for (final f in pending) {
        f();
      }
    });
  }

  for (final type in ['pointerup', 'touchend', 'keydown']) {
    web.window.addEventListener(type, unlock.toJS);
  }
}
