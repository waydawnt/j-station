import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/podcast.dart';
import 'package:j_station/models/radio_station.dart';
import 'package:j_station/services/api_service.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/services/storage_service.dart';

// ---- Services ---------------------------------------------------------------

final apiServiceProvider = Provider((ref) => ApiService());

/// Overridden in main() with the initialised handler.
final audioHandlerProvider = Provider<MyAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden');
});

// ---- Simple value holder ----------------------------------------------------

class ValueHolder<T> extends Notifier<T> {
  ValueHolder(this._initial);
  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;
}

// ---- Radio ------------------------------------------------------------------

const _stationCacheKey = 'station_cache';

/// Loads stations from the network and caches them. If the network fails the
/// last cached list is used, so the app is never empty after the first launch.
final radioStationProvider = FutureProvider<List<RadioStation>>((ref) async {
  final prefs = ref.watch(sharedPrefsProvider);
  try {
    final stations = await ref.watch(apiServiceProvider).fetchStations();
    if (stations.isNotEmpty) {
      await prefs.setString(
        _stationCacheKey,
        jsonEncode(stations.map((s) => s.toJson()).toList()),
      );
    }
    return stations;
  } catch (_) {
    final cached = prefs.getString(_stationCacheKey);
    if (cached != null) {
      final List list = jsonDecode(cached);
      return list.map((j) => RadioStation.fromJson(j)).toList();
    }
    rethrow;
  }
});

final radioSearchProvider = NotifierProvider<ValueHolder<String>, String>(
  () => ValueHolder(''),
);

final radioGenreProvider = NotifierProvider<ValueHolder<String?>, String?>(
  () => ValueHolder<String?>(null),
);

const radioGenres = [
  'pop',
  'news',
  'rock',
  'jazz',
  'classical',
  'talk',
  'anime',
  'electronic',
];

final filteredStationsProvider = Provider<AsyncValue<List<RadioStation>>>((
  ref,
) {
  final query = ref.watch(radioSearchProvider).trim().toLowerCase();
  final genre = ref.watch(radioGenreProvider);
  return ref.watch(radioStationProvider).whenData((stations) {
    return stations.where((s) {
      if (genre != null && !s.tags.toLowerCase().contains(genre)) return false;
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query) ||
          s.tags.toLowerCase().contains(query);
    }).toList();
  });
});

// ---- Podcasts ---------------------------------------------------------------

/// Category label -> iTunes search term.
const podcastCategories = <String, String>{
  'Top': 'podcast',
  'Learn Japanese': 'learn japanese',
  'News': 'ニュース',
  'Comedy': 'お笑い',
  'Business': 'ビジネス',
  'Music': '音楽',
  'Stories': '物語',
};

final podcastTermProvider = NotifierProvider<ValueHolder<String>, String>(
  () => ValueHolder('podcast'),
);

final podcastProvider = FutureProvider<List<Podcast>>((ref) async {
  final term = ref.watch(podcastTermProvider);
  return ref.watch(apiServiceProvider).fetchPodcasts(term: term);
});

final podcastEpisodesProvider =
    FutureProvider.family<List<PodcastEpisode>, String>((ref, feedUrl) async {
      return ref.watch(apiServiceProvider).fetchPodcastEpisodes(feedUrl);
    });

// ---- Playback state ---------------------------------------------------------

final currentMediaProvider = StreamProvider<MediaItem?>((ref) {
  return ref.watch(audioHandlerProvider).mediaItem;
});

final playbackStateProvider = StreamProvider<PlaybackState>((ref) {
  return ref.watch(audioHandlerProvider).playbackState;
});

final isPlayingProvider = Provider<bool>((ref) {
  return ref
      .watch(playbackStateProvider)
      .maybeWhen(data: (state) => state.playing, orElse: () => false);
});

final isBufferingProvider = Provider<bool>((ref) {
  return ref
      .watch(playbackStateProvider)
      .maybeWhen(
        data: (state) =>
            state.processingState == AudioProcessingState.loading ||
            state.processingState == AudioProcessingState.buffering,
        orElse: () => false,
      );
});

class CurrentPlayingState {
  const CurrentPlayingState({
    required this.title,
    required this.url,
    this.subtitle,
    this.artworkUrl,
    this.isLive = false,
    this.station,
  });

  final String title;
  final String url;
  final String? subtitle;
  final String? artworkUrl;
  final bool isLive;

  /// The radio station being played, if any (used for favoriting).
  final RadioStation? station;

  const CurrentPlayingState.initial()
    : title = '',
      url = '',
      subtitle = null,
      artworkUrl = null,
      isLive = false,
      station = null;

  bool get hasContent => title.isNotEmpty;
}

class CurrentPlayingNotifier extends Notifier<CurrentPlayingState> {
  @override
  CurrentPlayingState build() => const CurrentPlayingState.initial();

  void setPlaying({
    required String title,
    required String url,
    String? subtitle,
    String? artworkUrl,
    bool isLive = false,
    RadioStation? station,
  }) {
    state = CurrentPlayingState(
      title: title,
      url: url,
      subtitle: subtitle,
      artworkUrl: artworkUrl,
      isLive: isLive,
      station: station,
    );
  }

  void clear() => state = const CurrentPlayingState.initial();

  /// Clears only if [url] is still the current item. Returns whether it did.
  bool clearIf(String url) {
    if (state.url != url) return false;
    clear();
    return true;
  }
}

final currentPlayingProvider =
    NotifierProvider<CurrentPlayingNotifier, CurrentPlayingState>(
      CurrentPlayingNotifier.new,
    );

// ---- Favorites, subscriptions, history --------------------------------------

class FavoriteStationsNotifier extends Notifier<List<RadioStation>> {
  static const _key = 'favorite_stations';

  @override
  List<RadioStation> build() {
    final raw = ref.read(sharedPrefsProvider).getStringList(_key) ?? [];
    return raw.map((e) => RadioStation.fromJson(jsonDecode(e))).toList();
  }

  bool isFavorite(String url) => state.any((s) => s.urlResolved == url);

  void toggle(RadioStation station) {
    state = isFavorite(station.urlResolved)
        ? state.where((s) => s.urlResolved != station.urlResolved).toList()
        : [station, ...state];
    ref
        .read(sharedPrefsProvider)
        .setStringList(_key, state.map((s) => jsonEncode(s.toJson())).toList());
  }
}

final favoriteStationsProvider =
    NotifierProvider<FavoriteStationsNotifier, List<RadioStation>>(
      FavoriteStationsNotifier.new,
    );

class SubscriptionsNotifier extends Notifier<List<Podcast>> {
  static const _key = 'subscribed_podcasts';

  @override
  List<Podcast> build() {
    final raw = ref.read(sharedPrefsProvider).getStringList(_key) ?? [];
    return raw.map((e) => Podcast.fromJson(jsonDecode(e))).toList();
  }

  bool isSubscribed(String feedUrl) => state.any((p) => p.feedUrl == feedUrl);

  void toggle(Podcast podcast) {
    state = isSubscribed(podcast.feedUrl)
        ? state.where((p) => p.feedUrl != podcast.feedUrl).toList()
        : [podcast, ...state];
    ref
        .read(sharedPrefsProvider)
        .setStringList(_key, state.map((p) => jsonEncode(p.toJson())).toList());
  }
}

final subscriptionsProvider =
    NotifierProvider<SubscriptionsNotifier, List<Podcast>>(
      SubscriptionsNotifier.new,
    );

class RecentStationsNotifier extends Notifier<List<RadioStation>> {
  static const _key = 'recent_stations';
  static const _max = 12;

  @override
  List<RadioStation> build() {
    final raw = ref.read(sharedPrefsProvider).getStringList(_key) ?? [];
    return raw.map((e) => RadioStation.fromJson(jsonDecode(e))).toList();
  }

  void add(RadioStation station) {
    state = [
      station,
      ...state.where((s) => s.urlResolved != station.urlResolved),
    ].take(_max).toList();
    ref
        .read(sharedPrefsProvider)
        .setStringList(_key, state.map((s) => jsonEncode(s.toJson())).toList());
  }
}

final recentStationsProvider =
    NotifierProvider<RecentStationsNotifier, List<RadioStation>>(
      RecentStationsNotifier.new,
    );
