import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/playback_actions.dart';
import 'package:j_station/widgets/station_art.dart';
import 'package:j_station/widgets/glass.dart';
import 'package:j_station/widgets/motion.dart';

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
      child: Pressable(
        onTap: () => playStation(context, ref, station),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: isCurrent
                  ? scheme.secondary.withValues(alpha: 0.16)
                  : glassFill(context),
              border: Border.all(
                color: isCurrent ? scheme.secondary : glassBorder(context),
                width: 2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: const EdgeInsets.only(left: 12, right: 4),
                leading: StationArt(station: station, size: 52, radius: 16),
                title: Text(
                  station.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                subtitle: Row(
                  children: [
                    if (playing) ...[
                      EqualizerBars(color: scheme.secondary),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        station.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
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
                        color: isFavorite ? scheme.secondary : null,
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
                          : Center(
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: scheme.primary,
                                ),
                                child: Center(
                                  child: PlayPauseIcon(
                                    playing: playing,
                                    size: 22,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
