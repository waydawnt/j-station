import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/utils/text_utils.dart';
import 'package:j_station/widgets/artwork.dart';
import 'package:j_station/widgets/glass.dart';

class FullPlayerScreen extends ConsumerWidget {
  const FullPlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          // Blurred artwork as the backdrop, tinted so text stays readable.
          if (current.artworkUrl != null && current.artworkUrl!.isNotEmpty)
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
              child: CachedNetworkImage(
                imageUrl: current.artworkUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ColoredBox(color: scheme.surface.withValues(alpha: 0.72)),
          const GlassBackground(child: SizedBox.expand()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  const Spacer(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 36,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Artwork(
                      url: current.artworkUrl,
                      size: artSize,
                      radius: 36,
                    ),
                  ),
                  const Spacer(),
                  GlassBox(
                    radius: 36,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          current.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          current.subtitle ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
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
                                  ),
                                )
                              : IconButton.filled(
                                  iconSize: 52,
                                  tooltip: playing ? 'Pause' : 'Play',
                                  icon: Icon(
                                    playing ? Icons.pause : Icons.play_arrow,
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
          Icon(Icons.circle, size: 10, color: scheme.error),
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
