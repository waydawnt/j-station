import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/screens/favorites_tab.dart';
import 'package:j_station/screens/podcasts_tab.dart';
import 'package:j_station/screens/radio_tab.dart';
import 'package:j_station/services/ad_service.dart';
import 'package:j_station/widgets/banner_ad_widget.dart';
import 'package:j_station/widgets/mini_player.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _selectedIndex = 0;

  static const _tabs = [RadioTab(), PodcastsTab(), FavoritesTab()];

  @override
  void initState() {
    super.initState();
    // Consent + SDK init run in the background; the UI never waits for ads.
    ref.read(adServiceProvider).init();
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
        title: const Text(
          'J-Station',
          style: TextStyle(fontWeight: FontWeight.w800),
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
      body: Column(
        children: [
          // Kept at the top, well away from the playback controls.
          const BannerAdWidget(),
          Expanded(
            child: IndexedStack(index: _selectedIndex, children: _tabs),
          ),
          const MiniPlayer(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.radio_outlined),
            selectedIcon: Icon(Icons.radio),
            label: 'Radio',
          ),
          NavigationDestination(
            icon: Icon(Icons.podcasts_outlined),
            selectedIcon: Icon(Icons.podcasts),
            label: 'Podcasts',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Library',
          ),
        ],
      ),
    );
  }
}
