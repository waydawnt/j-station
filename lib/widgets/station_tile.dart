import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/playback_actions.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/glass.dart';

class StationTile extends ConsumerWidget {
  const StationTile({super.key, required this.station});

  final RadioStation station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isCurrent =
        ref.watch(currentPlayingProvider.select((s) => s.url)) ==
        station.urlResolved;
    final playing = isCurrent && ref.watch(isPlayingProvider);
    final buffering = isCurrent && ref.watch(isBufferingProvider);
    final isFavorite = ref.watch(
      favoriteStationsProvider.select(
        (list) => list.any((s) => s.urlResolved == station.urlResolved),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: isCurrent
                ? scheme.primary.withValues(alpha: 0.22)
                : glassFill(context),
            border: Border.all(
              color: isCurrent
                  ? scheme.primary.withValues(alpha: 0.55)
                  : glassBorder(context),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: ListTile(
              contentPadding: const EdgeInsets.only(left: 12, right: 4),
              leading: Artwork(url: station.favicon, size: 48, radius: 16),
              title: Text(
                station.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                station.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: isFavorite
                        ? 'Remove from favorites'
                        : 'Add to favorites',
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? scheme.primary : null,
                    ),
                    onPressed: () => ref
                        .read(favoriteStationsProvider.notifier)
                        .toggle(station),
                  ),
                  SizedBox(
                    width: 44,
                    child: buffering
                        ? const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            ),
                          )
                        : Icon(
                            playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_fill,
                            size: 38,
                            color: scheme.primary,
                          ),
                  ),
                ],
              ),
              onTap: () => playStation(context, ref, station),
            ),
          ),
        ),
      ),
    );
  }
}
