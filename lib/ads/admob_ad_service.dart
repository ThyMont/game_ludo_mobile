// Implementação com o Google AdMob, ainda fora do app.
//
// Este arquivo só compila depois de adicionar `google_mobile_ads` ao
// pubspec.yaml e de tirá-lo da lista `exclude` do analysis_options.yaml.
// Veja docs/anuncios.md.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ad_service.dart';

class AdMobAdService extends ChangeNotifier implements AdService {
  AdMobAdService(this.config);

  final AdConfig config;

  RewardedAd? _rewarded;
  bool _loading = false;
  bool _started = false;
  bool _disposed = false;

  @override
  bool get rewardedReady => _rewarded != null;

  @override
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _gatherConsent();
    if (!await ConsentInformation.instance.canRequestAds()) return;
    await MobileAds.instance.initialize();
    _loadRewarded();
  }

  /// Pede o consentimento quando a lei do país exige (Europa, Reino Unido
  /// etc.). Em outros lugares o Google responde que não precisa.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('Consentimento: ${error.message}');
          if (!done.isCompleted) done.complete();
        });
      },
      (error) {
        debugPrint('Consentimento: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  void _loadRewarded() {
    final id = config.rewardedId;
    if (id == null || _loading || _rewarded != null || _disposed) return;
    _loading = true;
    RewardedAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          if (_disposed) {
            ad.dispose();
            return;
          }
          _rewarded = ad;
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('Anúncio com recompensa não carregou: $error');
        },
      ),
    );
  }

  @override
  Future<bool> showRewarded() {
    final ad = _rewarded;
    if (ad == null) return Future.value(false);
    _rewarded = null;
    notifyListeners();
    final result = Completer<bool>();
    var earned = false;
    void finish() {
      ad.dispose();
      if (!result.isCompleted) result.complete(earned);
      _loadRewarded();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Anúncio com recompensa não abriu: $error');
        finish();
      },
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
    return result.future;
  }

  @override
  void dispose() {
    _disposed = true;
    _rewarded?.dispose();
    _rewarded = null;
    super.dispose();
  }
}
