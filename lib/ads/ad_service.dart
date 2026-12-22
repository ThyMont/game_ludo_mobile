import 'package:flutter/foundation.dart';

import 'ad_config.dart';

/// Quem mostra anúncios no app.
///
/// Hoje só há o anúncio com recompensa: a pessoa escolhe assistir a um vídeo
/// para ganhar algo (ex.: XP em dobro). Nada aparece sem ela pedir.
abstract class AdService implements Listenable {
  /// Há um anúncio com recompensa pronto para mostrar agora. A tela usa isso
  /// para mostrar ou esconder o botão "Assistir vídeo".
  bool get rewardedReady;

  /// Prepara o serviço (consentimento, SDK e primeiro anúncio). Chamar uma
  /// vez, depois que o app abriu.
  Future<void> start();

  /// Mostra o anúncio com recompensa. Responde true só se a pessoa assistiu
  /// até ganhar a recompensa.
  Future<bool> showRewarded();

  void dispose();
}

/// Anúncios desligados: nunca há anúncio pronto e nada é carregado.
class DisabledAdService extends ChangeNotifier implements AdService {
  @override
  bool get rewardedReady => false;

  @override
  Future<void> start() async {}

  @override
  Future<bool> showRewarded() async => false;
}

/// Escolhe o serviço de anúncios do app.
///
/// Enquanto os anúncios estiverem desligados, o SDK do AdMob nem entra no
/// app (assim a política de privacidade continua valendo). Para ligar, siga
/// docs/anuncios.md: o passo do código é trocar o `return` marcado abaixo.
AdService createAdService([AdConfig? config]) {
  final c = config ?? AdConfig.fromEnvironment();
  if (!c.enabled || c.rewardedId == null) return DisabledAdService();
  // LIGAR ANÚNCIOS: troque a linha abaixo por
  //   return AdMobAdService(c);
  // e importe 'admob_ad_service.dart'.
  return DisabledAdService();
}
