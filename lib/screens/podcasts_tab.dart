import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/podcast.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/screens/podcast_details.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/error_retry.dart';

class PodcastsTab extends ConsumerStatefulWidget {
  const PodcastsTab({super.key});

  @override
  ConsumerState<PodcastsTab> createState() => _PodcastsTabState();
}

class _PodcastsTabState extends ConsumerState<PodcastsTab> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final podcasts = ref.watch(podcastProvider);
    final term = ref.watch(podcastTermProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: SearchBar(
            controller: _controller,
            hintText: 'Search podcasts',
            elevation: const WidgetStatePropertyAll(0),
            leading: const Icon(Icons.search),
            textInputAction: TextInputAction.search,
            onSubmitted: (v) {
              final q = v.trim();
              if (q.isNotEmpty) {
                ref.read(podcastTermProvider.notifier).set(q);
              }
            },
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final entry in podcastCategories.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: ChoiceChip(
                    label: Text(entry.key),
                    selected: term == entry.value,
                    onSelected: (_) {
                      _controller.clear();
                      ref.read(podcastTermProvider.notifier).set(entry.value);
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: podcasts.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorRetry(
              message: "Couldn't load podcasts. Check your connection.",
              onRetry: () => ref.invalidate(podcastProvider),
            ),
            data: (list) {
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.podcasts,
                  message: 'No podcasts found. Try another search.',
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.78,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: list.length,
                itemBuilder: (context, i) => PodcastCard(podcast: list[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class PodcastCard extends StatelessWidget {
  const PodcastCard({super.key, required this.podcast});
  final Podcast podcast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PodcastDetails(podcast: podcast)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => Artwork(
                  url: podcast.artworkUrl600,
                  size: c.maxWidth,
                  radius: 0,
                  fallbackIcon: Icons.podcasts,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    podcast.trackName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    podcast.artistName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
