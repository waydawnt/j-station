import 'dart:convert';

import 'package:flutter/material.dart' show Color;
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/services/api_service.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/services/storage_service.dart';
import 'package:j_station/theme/station_palette.dart';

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

class RadioMood {
  const RadioMood(this.id, this.label, this.kanji, this.keywords);
  final String id;
  final String label;
  final String kanji;
  final List<String> keywords;
}

/// Hand-made collections: a mood is a set of tag keywords, so the long
/// station list becomes a few easy places to start.
const radioMoods = [
  RadioMood('study', 'Study & chill', '静', [
    'lofi',
    'lo-fi',
    'chill',
    'ambient',
    'piano',
    'classical',
    'instrumental',
    'relax',
  ]),
  RadioMood('night', 'Late night', '夜', [
    'jazz',
    'citypop',
    'city pop',
    'vaporwave',
    'aesthetic',
    'lounge',
    'blues',
    'synthwave',
  ]),
  RadioMood('anime', 'Anime & games', '夢', [
    'anime',
    'vocaloid',
    'game',
    'otaku',
    'soundtrack',
    'ost',
  ]),
  RadioMood('energy', 'Energy', '雷', [
    'rock',
    'metal',
    'punk',
    'dance',
    'electronic',
    'edm',
    'techno',
    'idol',
    'j-pop',
    'jpop',
    'pop',
  ]),
  RadioMood('talk', 'News & talk', '報', [
    'news',
    'talk',
    'culture',
    'nhk',
    'sport',
    'comedy',
  ]),
];

final radioMoodProvider = NotifierProvider<ValueHolder<String?>, String?>(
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
  final moodId = ref.watch(radioMoodProvider);
  final mood = moodId == null
      ? null
      : radioMoods.firstWhere((m) => m.id == moodId);
  return ref.watch(radioStationProvider).whenData((stations) {
    return stations.where((s) {
      if (mood != null) {
        final text = '${s.tags} ${s.name}'.toLowerCase();
        if (!mood.keywords.any(text.contains)) return false;
      }
      if (genre != null && !s.tags.toLowerCase().contains(genre)) return false;
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query) ||
          s.tags.toLowerCase().contains(query);
    }).toList();
  });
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

// ---- Favorites and history --------------------------------------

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

// ---- Adaptive colour ---------------------------------------------------------

/// Accent colour of the playing station's generated cover, used to tint the
/// glass background. Null when nothing is playing.
final nowPlayingColorProvider = Provider<Color?>((ref) {
  final station = ref.watch(currentPlayingProvider.select((s) => s.station));
  return station == null ? null : paletteFor(station).accent;
});
