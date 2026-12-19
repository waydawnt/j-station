import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/playback_actions.dart';
import 'package:j_station/widgets/station_art.dart';
import 'package:j_station/widgets/error_retry.dart';
import 'package:j_station/widgets/glass.dart';
import 'package:j_station/widgets/motion.dart';
import 'package:j_station/widgets/native_ad_card.dart';
import 'package:j_station/widgets/station_tile.dart';

/// Marker for a native ad slot inside the station list.
class _AdSlot {
  const _AdSlot();
}

/// Native ads appear only at these positions, to keep ads minimal.
const _adPositions = {7, 24, 48};

class RadioTab extends ConsumerStatefulWidget {
  const RadioTab({super.key});

  @override
  ConsumerState<RadioTab> createState() => _RadioTabState();
}

class _RadioTabState extends ConsumerState<RadioTab> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(radioStationProvider);
    try {
      await ref.read(radioStationProvider.future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final stations = ref.watch(filteredStationsProvider);
    final recents = ref.watch(recentStationsProvider);
    final query = ref.watch(radioSearchProvider);
    final genre = ref.watch(radioGenreProvider);
    final showRecents = recents.isNotEmpty && query.isEmpty && genre == null;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SearchBar(
                controller: _controller,
                hintText: 'Search stations',
                leading: const Icon(Icons.search),
                trailing: [
                  if (query.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _controller.clear();
                        ref.read(radioSearchProvider.notifier).set('');
                      },
                    ),
                ],
                onChanged: (v) => ref.read(radioSearchProvider.notifier).set(v),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final g in radioGenres)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: FilterChip(
                        label: Text(g[0].toUpperCase() + g.substring(1)),
                        selected: genre == g,
                        onSelected: (on) => ref
                            .read(radioGenreProvider.notifier)
                            .set(on ? g : null),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showRecents) ...[
            const SliverToBoxAdapter(child: _SectionTitle('Recently played')),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 96,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: recents.length,
                  itemBuilder: (context, i) => _RecentItem(station: recents[i]),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: _SectionTitle('All stations')),
          ],
          ...stations.when(
            loading: () => [
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorRetry(
                  message:
                      "Couldn't load radio stations. Check your connection and try again.",
                  onRetry: () => ref.invalidate(radioStationProvider),
                ),
              ),
            ],
            data: (list) {
              if (list.isEmpty) {
                return [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.search_off,
                      message: 'No stations match your search.',
                    ),
                  ),
                ];
              }
              final items = <Object>[];
              for (var i = 0; i < list.length; i++) {
                if (_adPositions.contains(i)) items.add(const _AdSlot());
                items.add(list[i]);
              }
              return [
                SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[i];
                    if (item is _AdSlot) return const NativeAdCard();
                    return EntranceAnimation(
                      key: ValueKey((item as RadioStation).urlResolved),
                      index: i,
                      child: StationTile(station: item),
                    );
                  },
                ),
                SliverToBoxAdapter(
                  child: SizedBox(height: glassBottomInset(context)),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w900,
          fontSize: 19,
        ),
      ),
    );
  }
}

class _RecentItem extends ConsumerWidget {
  const _RecentItem({required this.station});
  final RadioStation station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Pressable(
      onTap: () => playStation(context, ref, station),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            StationArt(station: station, size: 60, radius: 30),
            const SizedBox(height: 6),
            Text(
              station.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
