import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/screens/full_player_screen.dart';
import 'package:j_station/widgets/artwork.dart';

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
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Material(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FullPlayerScreen()),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (buffering)
                const LinearProgressIndicator(minHeight: 2)
              else
                const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 6, 8),
                child: Row(
                  children: [
                    Artwork(
                      url: current.artworkUrl,
                      size: 48,
                      fallbackIcon: current.isLive
                          ? Icons.radio
                          : Icons.podcasts,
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
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                          Text(
                            buffering
                                ? 'Connecting…'
                                : (current.subtitle ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSecondaryContainer.withValues(
                                alpha: 0.75,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      iconSize: 28,
                      tooltip: playing ? 'Pause' : 'Play',
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                      onPressed: () =>
                          playing ? handler.pause() : handler.play(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
