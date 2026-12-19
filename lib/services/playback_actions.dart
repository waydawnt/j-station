import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/models/podcast.dart';
import 'package:j_station/models/radio_station.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/ad_service.dart';

/// Starts a radio station, or toggles pause/play if it is already current.
Future<void> playStation(
  BuildContext context,
  WidgetRef ref,
  RadioStation station,
) async {
  final handler = ref.read(audioHandlerProvider);
  final notifier = ref.read(currentPlayingProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);

  if (ref.read(currentPlayingProvider).url == station.urlResolved) {
    ref.read(isPlayingProvider) ? await handler.pause() : await handler.play();
    return;
  }

  final recents = ref.read(recentStationsProvider.notifier);
  final ads = ref.read(adServiceProvider);

  notifier.setPlaying(
    title: station.name,
    url: station.urlResolved,
    subtitle: station.description,
    artworkUrl: station.favicon,
    isLive: true,
    station: station,
  );
  try {
    await handler.playFromUrl(
      url: station.urlResolved,
      title: station.name,
      artist: 'Radio • ${station.country ?? 'Japan'}',
      artUri: station.favicon,
      isLive: true,
    );
    recents.add(station);
    ads.onNewPlayback();
  } catch (e) {
    _handleFailure(
      notifier,
      messenger,
      station.urlResolved,
      e,
      'Could not play ${station.name}. Try another station.',
    );
  }
}

/// Starts a podcast episode, or toggles pause/play if it is already current.
Future<void> playEpisode(
  BuildContext context,
  WidgetRef ref,
  PodcastEpisode episode,
  Podcast podcast,
) async {
  final handler = ref.read(audioHandlerProvider);
  final notifier = ref.read(currentPlayingProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);

  if (ref.read(currentPlayingProvider).url == episode.audioUrl) {
    ref.read(isPlayingProvider) ? await handler.pause() : await handler.play();
    return;
  }

  final ads = ref.read(adServiceProvider);

  notifier.setPlaying(
    title: episode.title,
    url: episode.audioUrl,
    subtitle: podcast.trackName,
    artworkUrl: podcast.artworkUrl600,
  );
  try {
    await handler.playFromUrl(
      url: episode.audioUrl,
      title: episode.title,
      artist: podcast.trackName,
      artUri: podcast.artworkUrl600,
    );
    ads.onNewPlayback();
  } catch (e) {
    _handleFailure(
      notifier,
      messenger,
      episode.audioUrl,
      e,
      'Could not play this episode.',
    );
  }
}

void _handleFailure(
  CurrentPlayingNotifier notifier,
  ScaffoldMessengerState messenger,
  String url,
  Object error,
  String message,
) {
  // If the user already picked something else, this failure is stale.
  if (!notifier.clearIf(url)) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
