import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';

/// Momentos da partida que o celular faz sentir.
enum Haptic {
  /// O dado de quem joga aqui parou.
  diceStopped,

  /// Uma peça foi capturada.
  capture,

  /// Chegou a vez de quem joga aqui.
  yourTurn,
}

/// Vibração leve, se estiver ligada nas Configurações.
///
/// Usa o retorno tátil do próprio sistema: não pede permissão e respeita
/// quem desligou a vibração ao toque no celular.
abstract final class Haptics {
  /// No navegador não há o que vibrar.
  static bool get supported => !kIsWeb;

  static void play(AppSettings? settings, Haptic moment) {
    if (!supported || settings == null || !settings.vibration) return;
    unawaited(switch (moment) {
      Haptic.diceStopped => HapticFeedback.lightImpact(),
      Haptic.capture => HapticFeedback.heavyImpact(),
      Haptic.yourTurn => HapticFeedback.mediumImpact(),
    });
  }
}
