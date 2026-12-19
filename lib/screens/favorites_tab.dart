import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/widgets/error_retry.dart';
import 'package:j_station/widgets/glass.dart';
import 'package:j_station/widgets/station_tile.dart';

class FavoritesTab extends ConsumerWidget {
  const FavoritesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stations = ref.watch(favoriteStationsProvider);

    if (stations.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border,
        message:
            'No favorites yet.\nTap the heart on any station to keep it here.',
      );
    }

    return ListView(
      padding: EdgeInsets.only(bottom: glassBottomInset(context)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
          child: Text(
            'Favorite stations',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (final s in stations)
          StationTile(key: ValueKey(s.urlResolved), station: s),
      ],
    );
  }
}
