import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/theme/city_pop.dart';
import 'package:j_station/widgets/tuner_dial.dart';
import 'package:j_station/utils/text_utils.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/station_art.dart';
import 'package:j_station/widgets/glass.dart';
import 'package:j_station/widgets/motion.dart';

const nowPlayingHeroTag = 'now-playing-artwork';

/// Slides the player up with a soft spring-like ease while the artwork flies
/// from the mini player into place (shared-element transition).
Route<void> fullPlayerRoute() {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 560),
    reverseTransitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (context, animation, secondary) => const FullPlayerScreen(),
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class FullPlayerScreen extends ConsumerStatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  ConsumerState<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends ConsumerState<FullPlayerScreen> {
  double _dragY = 0;
  bool _dragging = false;

  void _onDragEnd(DragEndDetails d) {
    final velocity = d.primaryVelocity ?? 0;
    if (_dragY > 140 || velocity > 900) {
      HapticFeedback.lightImpact();
      Navigator.pop(context);
    } else {
      setState(() {
        _dragging = false;
        _dragY = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = ref.watch(currentPlayingProvider);
    final playing = ref.watch(isPlayingProvider);
    final buffering = ref.watch(isBufferingProvider);
    final handler = ref.read(audioHandlerProvider);

    final station = current.station;
    final isFavorite =
        station != null &&
        ref.watch(
          favoriteStationsProvider.select(
            (l) => l.any((s) => s.urlResolved == station.urlResolved),
          ),
        );

    // Nothing is playing any more (e.g. a failed station): leave the screen.
    if (!current.hasContent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      });
    }

    final artSize = MediaQuery.sizeOf(context).width * 0.62;

    final dragProgress = (_dragY / 400).clamp(0.0, 1.0);
    return GestureDetector(
      onVerticalDragStart: (_) => setState(() => _dragging = true),
      onVerticalDragUpdate: (d) =>
          setState(() => _dragY = math.max(0, _dragY + d.delta.dy)),
      onVerticalDragEnd: _onDragEnd,
      child: AnimatedContainer(
        duration: Duration(milliseconds: _dragging ? 0 : 320),
        curve: Curves.easeOutBack,
        transform: Matrix4.translationValues(0, _dragY, 0)
          ..scaleByDouble(
            1 - 0.06 * dragProgress,
            1 - 0.06 * dragProgress,
            1,
            1,
          ),
        transformAlignment: Alignment.topCenter,
        child: _buildScaffold(
          context,
          scheme: scheme,
          current: current,
          playing: playing,
          buffering: buffering,
          handler: handler,
          station: station,
          isFavorite: isFavorite,
          artSize: artSize,
        ),
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required ColorScheme scheme,
    required CurrentPlayingState current,
    required bool playing,
    required bool buffering,
    required MyAudioHandler handler,
    required RadioStation? station,
    required bool isFavorite,
    required double artSize,
  }) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Now Playing'),
        centerTitle: true,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  const Spacer(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: scheme.outline, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.secondary,
                          offset: const Offset(8, 8),
                        ),
                      ],
                    ),
                    child: current.station != null
                        ? StationArt(
                            station: current.station!,
                            size: artSize,
                            radius: 27,
                            heroTag: nowPlayingHeroTag,
                          )
                        : Artwork(
                            url: current.artworkUrl,
                            size: artSize,
                            radius: 27,
                            heroTag: nowPlayingHeroTag,
                          ),
                  ),
                  const Spacer(),
                  GlassBox(
                    radius: 32,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TunerDial(),
                        const SizedBox(height: 14),
                        Text(
                          current.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: CityPop.peach,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          current.subtitle ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: CityPop.peach.withValues(alpha: 0.75),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: handler.songTitle,
                          builder: (context, song, _) => song == null
                              ? const SizedBox(height: 12)
                              : _SongLine(song: song),
                        ),
                        _LiveBadge(buffering: buffering),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: buffering
                              ? const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 4,
                                    color: CityPop.teal,
                                  ),
                                )
                              : IconButton.filled(
                                  iconSize: 52,
                                  style: IconButton.styleFrom(
                                    backgroundColor: CityPop.teal,
                                    foregroundColor: CityPop.navy,
                                  ),
                                  tooltip: playing ? 'Pause' : 'Play',
                                  icon: PlayPauseIcon(
                                    playing: playing,
                                    size: 52,
                                    color: CityPop.navy,
                                  ),
                                  onPressed: () => playing
                                      ? handler.pause()
                                      : handler.play(),
                                ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            if (station != null)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: CityPop.peach,
                                ),
                                onPressed: () => ref
                                    .read(favoriteStationsProvider.notifier)
                                    .toggle(station),
                                icon: Icon(
                                  isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                ),
                                label: Text(isFavorite ? 'Saved' : 'Favorite'),
                              ),
                            ValueListenableBuilder<Duration?>(
                              valueListenable: handler.sleepRemaining,
                              builder: (context, remaining, _) =>
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: CityPop.peach,
                                    ),
                                    onPressed: () =>
                                        _showSleepSheet(context, handler),
                                    icon: Icon(
                                      remaining == null
                                          ? Icons.bedtime_outlined
                                          : Icons.bedtime,
                                    ),
                                    label: Text(
                                      remaining == null
                                          ? 'Sleep timer'
                                          : formatDuration(remaining),
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSleepSheet(BuildContext context, MyAudioHandler handler) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Stop playing after…',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ),
            for (final minutes in const [15, 30, 45, 60, 90])
              ListTile(
                title: Text('$minutes minutes'),
                onTap: () {
                  handler.setSleepTimer(Duration(minutes: minutes));
                  Navigator.pop(context);
                },
              ),
            ListTile(
              leading: const Icon(Icons.timer_off_outlined),
              title: const Text('Turn off'),
              onTap: () {
                handler.setSleepTimer(null);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SongLine extends StatelessWidget {
  const _SongLine({required this.song});
  final String song;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.music_note, size: 20, color: CityPop.teal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              song,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: CityPop.teal,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Find the lyrics',
            icon: const Icon(Icons.lyrics_outlined, color: CityPop.peach),
            onPressed: () => launchUrl(
              Uri.https('www.google.com', '/search', {'q': '$song lyrics'}),
              mode: LaunchMode.externalApplication,
            ),
          ),
          IconButton(
            tooltip: 'Find this song on YouTube',
            icon: const Icon(Icons.search, color: CityPop.peach),
            onPressed: () => launchUrl(
              Uri.https('www.youtube.com', '/results', {'search_query': song}),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge({required this.buffering});
  final bool buffering;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buffering
              ? Icon(Icons.circle, size: 10, color: scheme.error)
              : PulsingDot(color: scheme.error),
          const SizedBox(width: 8),
          Text(
            buffering ? 'CONNECTING' : 'LIVE',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: scheme.onErrorContainer,
            ),
          ),
        ],
      ),
    );
  }
}
