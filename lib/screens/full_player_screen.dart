import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/widgets/neu_box.dart';
import 'package:j_station/widgets/neu_text.dart';

class FullPlayerScreen extends ConsumerStatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  ConsumerState<FullPlayerScreen> createState() => _FullScreenState();
}

class _FullScreenState extends ConsumerState<FullPlayerScreen> {
  @override
  Widget build(BuildContext context) {
    final currentPlaying = ref.watch(currentPlayingProvider);
    final playbackState = ref.watch(playbackStateProvider);

    final isPlaying = playbackState.maybeWhen(
      data: (state) => state.playing,
      orElse: () => false,
    );

    Widget screenContent = Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  height: 280,
                  child: NeuBox(
                    isPressed: false,
                    radius: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadiusGeometry.circular(12),
                      child: currentPlaying.artworkUrl != null
                          ? CachedNetworkImage(
                              imageUrl: currentPlaying.artworkUrl!,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => Icon(
                                Icons.music_note,
                                size: 120,
                                color: Colors.grey.shade600,
                              ),
                            )
                          : Container(
                              color: Colors.black38,
                              child: Icon(
                                Icons.music_note,
                                size: 120,
                                color: Colors.grey.shade600,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: NeuText(
                    text: currentPlaying.title,
                    textSize: 24,
                    baseColor: Colors.black38,
                    isBold: true,
                  ),
                ),
                const SizedBox(height: 8),
                if (currentPlaying.subtitle != null)
                  Text(
                    currentPlaying.subtitle!,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                const SizedBox(height: 8),
                NeuBox(
                  isPressed: isPlaying,
                  radius: 12,
                  child: IconButton(
                    highlightColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      size: 80,
                      color: Colors.grey.shade600,
                    ),
                    onPressed: () async {
                      final handler = ref.read(audioHandlerProvider);
                      if (isPlaying) {
                        await handler.pause();
                      } else {
                        await handler.play();
                      }
                    },
                  ),
                ),
                const SizedBox(height: 20),
                playbackState.when(
                  data: (state) {
                    String statusText = '';
                    switch (state.processingState) {
                      case AudioProcessingState.loading:
                        statusText = 'Loading...';
                        break;
                      case AudioProcessingState.buffering:
                        statusText = 'Buffering...';
                        break;
                      case AudioProcessingState.ready:
                        statusText = state.playing ? 'Playing' : 'Paused';
                        break;
                      default:
                        statusText = 'Stopped';
                    }

                    return Text(
                      statusText,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.grey.shade300,
      appBar: AppBar(
        title: NeuText(
          text: 'Now Playing',
          textSize: 24,
          baseColor: Colors.black38,
          isBold: true,
        ),
        // title: Text(
        //   'Now Playing',
        //   style: TextStyle(color: Colors.grey.shade600),
        // ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.grey.shade600,
        elevation: 0,
      ),
      body: screenContent,
    );
  }
}
