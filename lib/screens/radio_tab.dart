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
    final mood = ref.watch(radioMoodProvider);
    final showRecents =
        recents.isNotEmpty && query.isEmpty && genre == null && mood == null;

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
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                children: [
                  for (var i = 0; i < radioMoods.length; i++)
                    _MoodCard(
                      mood: radioMoods[i],
                      colors: _moodColors[i],
                      selected: mood == radioMoods[i].id,
                      onTap: () => ref
                          .read(radioMoodProvider.notifier)
                          .set(
                            mood == radioMoods[i].id ? null : radioMoods[i].id,
                          ),
                    ),
                ],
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

const _moodColors = [
  [Color(0xFF7FD1FF), Color(0xFF3A8DDE)],
  [Color(0xFF7B5CFF), Color(0xFFFF6FB5)],
  [Color(0xFFC3A8FF), Color(0xFF6C4DE0)],
  [Color(0xFFFF9F7A), Color(0xFFE8336B)],
  [Color(0xFF9BE8C8), Color(0xFF2FAE8F)],
];

class _MoodCard extends StatelessWidget {
  const _MoodCard({
    required this.mood,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final RadioMood mood;
  final List<Color> colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 128,
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            border: Border.all(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 3,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -2,
                top: -10,
                child: Text(
                  mood.kanji,
                  style: TextStyle(
                    fontSize: 54,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  mood.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    height: 1.1,
                    color: Color(0xFF141A3D),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
