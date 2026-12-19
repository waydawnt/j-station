import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:j_station/config/ad_config.dart';
import 'package:j_station/services/storage_service.dart';

/// Until when the user has earned an ad-free period (null = ads are on).
class AdFreeNotifier extends Notifier<DateTime?> {
  static const _key = 'ad_free_until';
  Timer? _timer;

  @override
  DateTime? build() {
    ref.onDispose(() => _timer?.cancel());
    final ms = ref.read(sharedPrefsProvider).getInt(_key);
    if (ms == null) return null;
    final until = DateTime.fromMillisecondsSinceEpoch(ms);
    if (!until.isAfter(DateTime.now())) return null;
    _schedule(until);
    return until;
  }

  void grant(Duration duration) {
    final until = DateTime.now().add(duration);
    ref.read(sharedPrefsProvider).setInt(_key, until.millisecondsSinceEpoch);
    state = until;
    _schedule(until);
  }

  void _schedule(DateTime until) {
    _timer?.cancel();
    _timer = Timer(until.difference(DateTime.now()), () => state = null);
  }
}

final adFreeProvider = NotifierProvider<AdFreeNotifier, DateTime?>(
  AdFreeNotifier.new,
);

/// True while ads should be shown.
final adsActiveProvider = Provider<bool>(
  (ref) => ref.watch(adFreeProvider) == null,
);

final adServiceProvider = Provider<AdService>((ref) => AdService(ref));

class AdService {
  AdService(this._ref);

  final Ref _ref;
  final _ready = Completer<bool>();
  bool _started = false;

  InterstitialAd? _interstitial;
  int _interstitialLoadFailures = 0;
  int _plays = 0;
  DateTime? _lastInterstitial;

  /// Completes with true once ads can be requested (consent gathered and the
  /// SDK initialised).
  Future<bool> get ready => _ready.future;

  bool get rewardedAvailable => AdConfig.rewarded.isNotEmpty;

  Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      await _gatherConsent();
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (canRequest) {
        await MobileAds.instance.initialize();
        _loadInterstitial();
      }
      _ready.complete(canRequest);
    } catch (e) {
      debugPrint('Ad init failed: $e');
      _ready.complete(false);
    }
  }

  /// Shows Google's UMP consent form where required (EEA/UK). Does nothing if
  /// no consent message is configured in the AdMob console.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) => finish());
      },
      (_) => finish(),
    );
    return done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
  }

  // ---- Interstitial -------------------------------------------------------

  void _loadInterstitial() {
    final id = AdConfig.interstitial;
    if (id.isEmpty) return;
    InterstitialAd.load(
      adUnitId: id,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoadFailures = 0;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial failed to load: $error');
          if (++_interstitialLoadFailures <= 3) {
            Future.delayed(const Duration(minutes: 1), _loadInterstitial);
          }
        },
      ),
    );
  }

  /// Call whenever the user starts a new station or episode. Shows an
  /// interstitial only every Nth time, with a cooldown, and never when the
  /// user has earned an ad-free period.
  void onNewPlayback() {
    if (!_ref.read(adsActiveProvider)) return;
    _plays++;
    if (_plays < AdConfig.interstitialEveryNPlays) return;

    final ad = _interstitial;
    if (ad == null) return;
    final last = _lastInterstitial;
    if (last != null &&
        DateTime.now().difference(last) < AdConfig.interstitialCooldown) {
      return;
    }

    _plays = 0;
    _lastInterstitial = DateTime.now();
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  // ---- Rewarded -----------------------------------------------------------

  /// Loads and shows a rewarded ad. Resolves true if the user earned the
  /// reward (and was granted an ad-free period).
  Future<bool> showRewarded() async {
    final id = AdConfig.rewarded;
    if (id.isEmpty || !await ready) return false;

    final result = Completer<bool>();
    RewardedAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          var earned = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              if (!result.isCompleted) result.complete(earned);
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              if (!result.isCompleted) result.complete(false);
            },
          );
          ad.show(
            onUserEarnedReward: (_, _) {
              earned = true;
              _ref.read(adFreeProvider.notifier).grant(AdConfig.adFreeDuration);
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded failed to load: $error');
          if (!result.isCompleted) result.complete(false);
        },
      ),
    );
    return result.future;
  }
}
