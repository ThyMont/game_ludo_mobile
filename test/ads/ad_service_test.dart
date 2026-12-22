import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/ads/ad_config.dart';
import 'package:ludo/ads/ad_service.dart';

void main() {
  test('sem config/ads.json, anúncios desligados e IDs de teste', () {
    final config = AdConfig.fromEnvironment();
    expect(config.enabled, isFalse);
    expect(config.androidRewardedId, AdConfig.testAndroidRewardedId);
    expect(config.iosRewardedId, AdConfig.testIosRewardedId);
    expect(createAdService(), isA<DisabledAdService>());
  });

  test('serviço desligado nunca mostra anúncio', () async {
    final ads = DisabledAdService();
    await ads.start();
    expect(ads.rewardedReady, isFalse);
    expect(await ads.showRewarded(), isFalse);
    ads.dispose();
  });

  test('mesmo ligado, continua desligado até trocar o código', () {
    const config = AdConfig(
      enabled: true,
      androidRewardedId: AdConfig.testAndroidRewardedId,
      iosRewardedId: AdConfig.testIosRewardedId,
    );
    expect(createAdService(config), isA<DisabledAdService>());
  });
}
