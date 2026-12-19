import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/utils/text_utils.dart';
import 'package:j_station/widgets/artwork.dart';

class FullPlayerScreen extends ConsumerWidget {
  const FullPlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final current = ref.watch(currentPlayingProvider);
    final playing = ref.watch(isPlayingProvider);
    final buffering = ref.watch(isBufferingProvider);
    final handler = ref.read(audioHandlerProvider);
    final duration = ref.watch(currentMediaProvider).value?.duration;
    final speed = ref.watch(playbackStateProvider).value?.speed ?? 1.0;
    final isLive = current.isLive;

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

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Now Playing'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.25),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Artwork(
                  url: current.artworkUrl,
                  size: MediaQuery.sizeOf(context).width * 0.7,
                  radius: 28,
                  fallbackIcon: isLive ? Icons.radio : Icons.podcasts,
                ),
              ),
              const Spacer(),
              Text(
                current.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                current.subtitle ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.outline),
              ),
              const SizedBox(height: 12),
              if (isLive)
                _LiveBadge(buffering: buffering)
              else
                _SeekBar(duration: duration, handler: handler),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!isLive)
                    IconButton(
                      iconSize: 36,
                      tooltip: 'Back 10 seconds',
                      icon: const Icon(Icons.replay_10),
                      onPressed: handler.rewind,
                    ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: buffering
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(strokeWidth: 4),
                          )
                        : IconButton.filled(
                            iconSize: 52,
                            tooltip: playing ? 'Pause' : 'Play',
                            icon: Icon(
                              playing ? Icons.pause : Icons.play_arrow,
                            ),
                            onPressed: () =>
                                playing ? handler.pause() : handler.play(),
                          ),
                  ),
                  const SizedBox(width: 12),
                  if (!isLive)
                    IconButton(
                      iconSize: 36,
                      tooltip: 'Forward 10 seconds',
                      icon: const Icon(Icons.forward_10),
                      onPressed: handler.fastForward,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (station != null)
                    IconButton(
                      tooltip: isFavorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? scheme.primary : null,
                      ),
                      onPressed: () => ref
                          .read(favoriteStationsProvider.notifier)
                          .toggle(station),
                    ),
                  if (!isLive)
                    PopupMenuButton<double>(
                      tooltip: 'Playback speed',
                      initialValue: speed,
                      onSelected: handler.setSpeed,
                      itemBuilder: (_) => [
                        for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0])
                          PopupMenuItem(value: s, child: Text('${s}x')),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${speed}x',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ValueListenableBuilder<Duration?>(
                    valueListenable: handler.sleepRemaining,
                    builder: (context, remaining, _) => TextButton.icon(
                      onPressed: () => _showSleepSheet(context, handler),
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
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  void _showSleepSheet(BuildContext context, handler) {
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
        color: scheme.errorContainer,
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

class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.duration, required this.handler});

  final Duration? duration;
  final AudioHandler handler;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final total = widget.duration;
    return StreamBuilder<Duration>(
      stream: AudioService.position,
      builder: (context, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        final totalMs = (total?.inMilliseconds ?? 0).toDouble();
        final value = (_drag ?? position.inMilliseconds.toDouble()).clamp(
          0.0,
          totalMs > 0 ? totalMs : 1.0,
        );
        return Column(
          children: [
            Slider(
              value: value,
              max: totalMs > 0 ? totalMs : 1.0,
              onChanged: totalMs > 0 ? (v) => setState(() => _drag = v) : null,
              onChangeEnd: (v) {
                widget.handler.seek(Duration(milliseconds: v.round()));
                setState(() => _drag = null);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatDuration(Duration(milliseconds: value.round()))),
                  Text(total == null ? '--:--' : formatDuration(total)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
