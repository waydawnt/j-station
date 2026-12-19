import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/screens/full_player_screen.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/station_art.dart';
import 'package:j_station/widgets/glass.dart';
import 'package:j_station/widgets/motion.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentPlayingProvider);
    if (!current.hasContent) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final playing = ref.watch(isPlayingProvider);
    final buffering = ref.watch(isBufferingProvider);
    final handler = ref.read(audioHandlerProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        onTap: () => Navigator.push(context, fullPlayerRoute()),
        child: GlassBox(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          child: Row(
            children: [
              current.station != null
                  ? StationArt(
                      station: current.station!,
                      size: 48,
                      radius: 16,
                      heroTag: nowPlayingHeroTag,
                    )
                  : Artwork(
                      url: current.artworkUrl,
                      size: 48,
                      radius: 16,
                      heroTag: nowPlayingHeroTag,
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      current.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      buffering ? 'Connecting…' : (current.subtitle ?? ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 52,
                height: 52,
                child: buffering
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : IconButton.filled(
                        iconSize: 28,
                        tooltip: playing ? 'Pause' : 'Play',
                        icon: PlayPauseIcon(
                          playing: playing,
                          size: 28,
                          color: scheme.onPrimary,
                        ),
                        onPressed: () =>
                            playing ? handler.pause() : handler.play(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
