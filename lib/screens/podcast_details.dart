import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/podcast.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/playback_actions.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/error_retry.dart';
import 'package:j_station/widgets/mini_player.dart';

class PodcastDetails extends ConsumerWidget {
  const PodcastDetails({super.key, required this.podcast});

  final Podcast podcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final episodes = ref.watch(podcastEpisodesProvider(podcast.feedUrl));
    final subscribed = ref.watch(
      subscriptionsProvider.select(
        (l) => l.any((p) => p.feedUrl == podcast.feedUrl),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(podcast.trackName, maxLines: 1)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Artwork(
                  url: podcast.artworkUrl600,
                  size: 96,
                  fallbackIcon: Icons.podcasts,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        podcast.trackName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        podcast.artistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: scheme.outline),
                      ),
                      const SizedBox(height: 8),
                      subscribed
                          ? OutlinedButton.icon(
                              onPressed: () => ref
                                  .read(subscriptionsProvider.notifier)
                                  .toggle(podcast),
                              icon: const Icon(Icons.check),
                              label: const Text('Subscribed'),
                            )
                          : FilledButton.icon(
                              onPressed: () => ref
                                  .read(subscriptionsProvider.notifier)
                                  .toggle(podcast),
                              icon: const Icon(Icons.add),
                              label: const Text('Subscribe'),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: episodes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorRetry(
                message: "Couldn't load episodes for this podcast.",
                onRetry: () =>
                    ref.invalidate(podcastEpisodesProvider(podcast.feedUrl)),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.podcasts,
                    message: 'No episodes available.',
                  );
                }
                return ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) =>
                      _EpisodeTile(episode: list[i], podcast: podcast),
                );
              },
            ),
          ),
          const SafeArea(top: false, child: MiniPlayer()),
        ],
      ),
    );
  }
}

class _EpisodeTile extends ConsumerWidget {
  const _EpisodeTile({required this.episode, required this.podcast});

  final PodcastEpisode episode;
  final Podcast podcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isCurrent =
        ref.watch(currentPlayingProvider.select((s) => s.url)) ==
        episode.audioUrl;
    final playing = isCurrent && ref.watch(isPlayingProvider);
    final buffering = isCurrent && ref.watch(isBufferingProvider);

    return ListTile(
      tileColor: isCurrent
          ? scheme.primaryContainer.withValues(alpha: 0.4)
          : null,
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      title: Text(
        episode.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (episode.pubDate.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Text(
                episode.pubDate,
                style: TextStyle(fontSize: 12, color: scheme.primary),
              ),
            ),
          if (episode.description.isNotEmpty)
            Text(
              episode.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      trailing: buffering
          ? const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Icon(
              playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
              size: 36,
              color: scheme.primary,
            ),
      onTap: () => playEpisode(context, ref, episode, podcast),
    );
  }
}
