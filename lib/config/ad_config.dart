import 'package:flutter/foundation.dart';

/// Central place for AdMob unit IDs.
///
/// Debug builds always use Google's official test units, so tapping ads while
/// developing can never flag the AdMob account. In release builds an empty ID
/// disables that ad format entirely, so nothing broken ships.
class AdConfig {
  AdConfig._();

  // Google test units.
  static const _testBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const _testNative = 'ca-app-pub-3940256099942544/2247696110';

  // Production units. Fill the empty ones after creating them in AdMob.
  static const _prodBanner = 'ca-app-pub-1555724127149344/9744534204';
  static const _prodInterstitial = 'ca-app-pub-1555724127149344/5727183282';
  static const _prodRewarded = 'ca-app-pub-1555724127149344/6943383417';
  static const _prodNative = 'ca-app-pub-1555724127149344/1691056736';

  static String get banner => kDebugMode ? _testBanner : _prodBanner;
  static String get interstitial =>
      kDebugMode ? _testInterstitial : _prodInterstitial;
  static String get rewarded => kDebugMode ? _testRewarded : _prodRewarded;
  static String get native => kDebugMode ? _testNative : _prodNative;

  // Frequency caps: keep ads minimal.
  /// An interstitial may appear on every Nth newly started station/episode.
  static const interstitialEveryNPlays = 4;

  /// ...and never more often than this.
  static const interstitialCooldown = Duration(minutes: 3);

  /// How long a watched rewarded ad removes all ads.
  static const adFreeDuration = Duration(hours: 1);
}
