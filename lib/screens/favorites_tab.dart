import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/screens/podcast_details.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/error_retry.dart';
import 'package:j_station/widgets/station_tile.dart';

class FavoritesTab extends ConsumerWidget {
  const FavoritesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stations = ref.watch(favoriteStationsProvider);
    final podcasts = ref.watch(subscriptionsProvider);

    if (stations.isEmpty && podcasts.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border,
        message:
            'Nothing here yet.\nTap the heart on a station or subscribe to a podcast to find them here.',
      );
    }

    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (stations.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
            child: Text('Favorite stations', style: titleStyle),
          ),
          for (final s in stations)
            StationTile(key: ValueKey(s.urlResolved), station: s),
        ],
        if (podcasts.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 6),
            child: Text('Subscribed podcasts', style: titleStyle),
          ),
          for (final p in podcasts)
            ListTile(
              leading: Artwork(
                url: p.artworkUrl600,
                size: 52,
                fallbackIcon: Icons.podcasts,
              ),
              title: Text(
                p.trackName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                p.artistName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PodcastDetails(podcast: p)),
              ),
            ),
        ],
      ],
    );
  }
}
