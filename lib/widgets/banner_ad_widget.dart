import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

const AdSize bannerAdSize = AdSize.banner;

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  // Debug builds use Google's test ad unit so clicking ads while developing
  // cannot flag the AdMob account. Release builds use the real unit.
  static const String _testAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _prodAdUnitId = 'ca-app-pub-1555724127149344/9744534204';
  static const String _adUnitId = kDebugMode ? _testAdUnitId : _prodAdUnitId;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    _bannerAd = BannerAd(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      size: bannerAdSize,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) return;
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose(); // Dispose the ad on failure
          _isAdLoaded = false;
          debugPrint('BannerAd failed to load: $err');
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAdLoaded && _bannerAd != null) {
      return SizedBox(
        width: bannerAdSize.width.toDouble(),
        height: bannerAdSize.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    } else {
      return SizedBox(height: bannerAdSize.height.toDouble());
    }
  }
}
