import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/playback_actions.dart';
import 'package:j_station/screens/favorites_tab.dart';
import 'package:j_station/screens/radio_tab.dart';
import 'package:j_station/services/ad_service.dart';
import 'package:j_station/widgets/banner_ad_widget.dart';
import 'package:j_station/widgets/glass.dart';
import 'package:j_station/widgets/mini_player.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _selectedIndex = 0;

  static const _tabs = [RadioTab(), FavoritesTab()];

  @override
  void initState() {
    super.initState();
    // Consent + SDK init run in the background; the UI never waits for ads.
    ref.read(adServiceProvider).init();
    // Lock-screen / headset next and previous move through the station list.
    ref.read(audioHandlerProvider).stationSkipper = (delta) async {
      final stations = ref.read(radioStationProvider).value;
      if (stations == null || stations.isEmpty || !mounted) return;
      final url = ref.read(currentPlayingProvider).url;
      final i = stations.indexWhere((s) => s.urlResolved == url);
      final next = stations[((i < 0 ? 0 : i) + delta) % stations.length];
      await playStation(context, ref, next);
    };
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _offerAdFree() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.block),
        title: const Text('Remove ads for 1 hour'),
        content: const Text(
          'Watch one short video and J-Station will be completely ad-free for the next hour.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Watch video'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final earned = await ref.read(adServiceProvider).showRewarded();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          earned
              ? 'Enjoy one hour without ads!'
              : 'No video available right now. Please try again later.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adFreeUntil = ref.watch(adFreeProvider);
    final canOfferAdFree =
        adFreeUntil == null && ref.read(adServiceProvider).rewardedAvailable;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'J-Station',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'ラジオ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (canOfferAdFree)
            IconButton(
              tooltip: 'Remove ads for 1 hour',
              icon: const Icon(Icons.block),
              onPressed: _offerAdFree,
            )
          else if (adFreeUntil != null)
            Tooltip(
              message:
                  'Ad-free for ${adFreeUntil.difference(DateTime.now()).inMinutes + 1} more min',
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(Icons.verified_outlined),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                // Kept at the top, well away from the playback controls.
                const BannerAdWidget(),
                Expanded(
                  child: IndexedStack(index: _selectedIndex, children: _tabs),
                ),
              ],
            ),
          ),
          // Floating glass player + navigation over the scrolling content.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MiniPlayer(),
                    GlassNavBar(
                      selectedIndex: _selectedIndex,
                      onSelected: (i) => setState(() => _selectedIndex = i),
                      items: const [
                        GlassNavItem(
                          Icons.radio_outlined,
                          Icons.radio,
                          'Radio',
                        ),
                        GlassNavItem(
                          Icons.favorite_border,
                          Icons.favorite,
                          'Favorites',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
