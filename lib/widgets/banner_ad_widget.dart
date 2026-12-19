import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:j_station/config/ad_config.dart';
import 'package:j_station/services/ad_service.dart';

/// Anchored adaptive banner. Takes no space until an ad has actually loaded,
/// retries a few times on failure, and hides while the user is ad-free.
class BannerAdWidget extends ConsumerStatefulWidget {
  const BannerAdWidget({super.key});

  @override
  ConsumerState<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends ConsumerState<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;
  int _attempts = 0;
  int? _loadedForWidth;
  Timer? _retry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (_loadedForWidth != width) {
      _loadedForWidth = width;
      _attempts = 0;
      _load(width);
    }
  }

  Future<void> _load(int width) async {
    if (AdConfig.banner.isEmpty) return;
    if (!await ref.read(adServiceProvider).ready || !mounted) return;
    // A standard 320x50 banner keeps ads compact, in line with "minimal ads".
    const size = AdSize.banner;
    if (!mounted) return;

    _retry?.cancel();
    _ad?.dispose();
    setState(() => _loaded = false);
    _ad = BannerAd(
      adUnitId: AdConfig.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _attempts = 0;
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd failed to load: $error');
          ad.dispose();
          _ad = null;
          if (mounted) setState(() => _loaded = false);
          if (_attempts < 3) {
            _attempts++;
            _retry = Timer(Duration(seconds: 30 * _attempts), () {
              if (mounted) _load(width);
            });
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _retry?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(adsActiveProvider);
    final ad = _ad;
    if (!active || !_loaded || ad == null) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      width: double.infinity,
      height: ad.size.height.toDouble(),
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
