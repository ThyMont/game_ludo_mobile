import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Mantém a tela do celular acesa enquanto está na tela e [enabled].
///
/// Na partida, a pessoa passa um tempo sem tocar em nada, esperando os
/// outros. Se a tela apagasse, a conexão online poderia cair. Depois de
/// [idleLimit] sem nenhum toque, a tela volta a poder apagar, para um celular
/// esquecido não gastar a bateria toda.
class KeepAwake extends StatefulWidget {
  const KeepAwake({super.key, this.enabled = true, required this.child});

  final bool enabled;
  final Widget child;

  static const idleLimit = Duration(minutes: 10);

  /// Liga e desliga no aparelho. Os testes trocam por um de mentira.
  @visibleForTesting
  static Future<void> Function(bool on) toggle = _toggleDevice;

  static Future<void> _toggleDevice(bool on) => WakelockPlus.toggle(enable: on);

  /// Quem está pedindo a tela acesa agora (a espera e a partida podem se
  /// sobrepor durante a troca de tela).
  static final Set<Object> _holders = {};

  static void _set(Object holder, bool on) {
    final before = _holders.isNotEmpty;
    on ? _holders.add(holder) : _holders.remove(holder);
    final now = _holders.isNotEmpty;
    if (now == before) return;
    // Onde não houver suporte, o jogo segue com a tela no tempo normal.
    unawaited(
      Future.sync(() => toggle(now)).then((_) {}, onError: (Object _) {}),
    );
  }

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  Timer? _idle;

  void _refresh() {
    _idle?.cancel();
    KeepAwake._set(this, widget.enabled);
    if (!widget.enabled) return;
    _idle = Timer(KeepAwake.idleLimit, () => KeepAwake._set(this, false));
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(KeepAwake old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) _refresh();
  }

  @override
  void dispose() {
    _idle?.cancel();
    KeepAwake._set(this, false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _refresh(),
    child: widget.child,
  );
}
