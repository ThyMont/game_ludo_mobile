import 'package:flutter/foundation.dart';

/// Configuração dos anúncios, lida na hora do build.
///
/// Os valores vêm de `--dart-define-from-file=config/ads.json` (arquivo fora
/// do git; o modelo é `config/ads.example.json`). Sem o arquivo, os anúncios
/// ficam desligados e os IDs são os de teste do Google, que nunca geram
/// cobrança nem receita. Veja docs/anuncios.md.
class AdConfig {
  const AdConfig({
    required this.enabled,
    required this.androidRewardedId,
    required this.iosRewardedId,
  });

  /// Lê os valores definidos no build.
  factory AdConfig.fromEnvironment() => const AdConfig(
    enabled: bool.fromEnvironment('ADS_ENABLED'),
    androidRewardedId: String.fromEnvironment(
      'ADMOB_ANDROID_REWARDED_ID',
      defaultValue: testAndroidRewardedId,
    ),
    iosRewardedId: String.fromEnvironment(
      'ADMOB_IOS_REWARDED_ID',
      defaultValue: testIosRewardedId,
    ),
  );

  /// IDs de teste oficiais do Google para anúncio com recompensa.
  static const testAndroidRewardedId = 'ca-app-pub-3940256099942544/5224354917';
  static const testIosRewardedId = 'ca-app-pub-3940256099942544/1712485313';

  /// Liga os anúncios. Falso por padrão.
  final bool enabled;

  /// Bloco de anúncio com recompensa no Android.
  final String androidRewardedId;

  /// Bloco de anúncio com recompensa no iPhone.
  final String iosRewardedId;

  /// O bloco da plataforma atual, ou null onde não há anúncios (web, PC).
  String? get rewardedId => switch (defaultTargetPlatform) {
    _ when kIsWeb => null,
    TargetPlatform.android => androidRewardedId,
    TargetPlatform.iOS => iosRewardedId,
    _ => null,
  };

  /// Usa os IDs de teste (útil para avisar no modo debug).
  bool get usesTestIds =>
      androidRewardedId == testAndroidRewardedId ||
      iosRewardedId == testIosRewardedId;
}
