import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'package:j_station/services/power_service.dart';

class MyAudioHandler extends BaseAudioHandler with SeekHandler {
  MyAudioHandler() {
    _player.playbackEventStream
        .map(_transformEvent)
        .listen(playbackState.add, onError: _onPlayerError);

    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) _onCompleted();
    });

    // Hold CPU + Wi-Fi awake only while audio is meant to be playing.
    _player.playingStream.listen((playing) {
      playing ? PowerService.acquire() : PowerService.release();
    });

    // Watchdog: a live stream can stall without raising an error (Wi-Fi
    // dozing, server hiccup). Restart it if it sits idle or buffering.
    Timer.periodic(const Duration(seconds: 15), (_) => _watchdog());

    // Most radio streams announce the current song through ICY metadata.
    _player.icyMetadataStream.listen((info) {
      final raw = info?.info?.title?.trim();
      final stationName = mediaItem.value?.title.trim().toLowerCase();
      final usable =
          raw != null &&
          raw.length > 2 &&
          raw.toLowerCase() != stationName &&
          _isLive;
      songTitle.value = usable ? raw : null;
    });

    _player.durationStream.listen((duration) {
      final item = mediaItem.value;
      if (item != null && duration != null && !_isLive) {
        mediaItem.add(item.copyWith(duration: duration));
      }
    });
  }

  final _player = AudioPlayer();

  static const _maxRetries = 40;
  bool _userWantsPlay = false;
  int _stalledTicks = 0;
  int _retries = 0;
  bool _reconnecting = false;

  bool get _isLive => mediaItem.value?.extras?['live'] == true;

  /// Song currently announced by the stream, or null when it does not say.
  final ValueNotifier<String?> songTitle = ValueNotifier(null);

  /// Remaining time on the sleep timer, or null when it is off.
  final ValueNotifier<Duration?> sleepRemaining = ValueNotifier(null);
  Timer? _sleepTicker;

  PlaybackState _transformEvent(PlaybackEvent event) {
    final live = _isLive;
    return PlaybackState(
      controls: [
        if (!live) MediaControl.rewind else MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        if (!live) MediaControl.fastForward else MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: live
          ? const {MediaAction.skipToNext, MediaAction.skipToPrevious}
          : const {
              MediaAction.seek,
              MediaAction.seekForward,
              MediaAction.seekBackward,
            },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    );
  }

  // ---- Reconnect handling -------------------------------------------------

  void _onPlayerError(Object error, StackTrace stack) {
    debugPrint('Player error: $error');
    _reconnect();
  }

  Future<void> _onCompleted() async {
    if (_isLive) {
      // A live stream should never "complete": the connection dropped.
      await _reconnect();
    } else {
      await _player.pause();
      await _player.seek(Duration.zero);
    }
  }

  Future<void> _reconnect() async {
    final item = mediaItem.value;
    if (item == null || _reconnecting || !_userWantsPlay) return;
    _reconnecting = true;
    try {
      while (_userWantsPlay &&
          mediaItem.value?.id == item.id &&
          _retries < _maxRetries) {
        _retries++;
        await Future.delayed(
          Duration(seconds: _retries < 5 ? 2 * _retries : 10),
        );
        if (!_userWantsPlay || mediaItem.value?.id != item.id) break;
        try {
          final position = _isLive ? null : _player.position;
          await _player.setUrl(item.id, initialPosition: position);
          unawaited(_player.play());
          _retries = 0;
          break;
        } catch (e) {
          debugPrint('Reconnect attempt $_retries failed: $e');
        }
      }
    } finally {
      _reconnecting = false;
    }
  }

  void _watchdog() {
    if (!_userWantsPlay || !_isLive || _reconnecting) {
      _stalledTicks = 0;
      return;
    }
    final state = _player.processingState;
    final stalled =
        state == ProcessingState.idle || state == ProcessingState.buffering;
    _stalledTicks = stalled ? _stalledTicks + 1 : 0;
    // Idle is dead already; buffering must persist ~45 s before we step in.
    if (state == ProcessingState.idle || _stalledTicks >= 3) {
      _stalledTicks = 0;
      _retries = 0;
      _reconnect();
    }
  }

  // ---- Transport controls -------------------------------------------------

  /// Set by the UI: moves to the next (+1) or previous (-1) station.
  Future<void> Function(int delta)? stationSkipper;

  @override
  Future<void> skipToNext() async => stationSkipper?.call(1);

  @override
  Future<void> skipToPrevious() async => stationSkipper?.call(-1);

  @override
  Future<void> play() {
    _userWantsPlay = true;
    return _player.play();
  }

  @override
  Future<void> pause() {
    _userWantsPlay = false;
    return _player.pause();
  }

  @override
  Future<void> stop() async {
    _userWantsPlay = false;
    setSleepTimer(null);
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> fastForward() => _seekBy(const Duration(seconds: 10));

  @override
  Future<void> rewind() => _seekBy(const Duration(seconds: -10));

  Future<void> _seekBy(Duration delta) async {
    if (_isLive) return;
    final duration = _player.duration;
    var target = _player.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (duration != null && target > duration) target = duration;
    await _player.seek(target);
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  // ---- Playback entry points ---------------------------------------------

  /// Throws if the stream cannot be loaded.
  Future<void> playFromUrl({
    required String url,
    required String title,
    String? artist,
    String? artUri,
    bool isLive = false,
  }) async {
    _retries = 0;
    final item = MediaItem(
      id: url,
      title: title,
      artist: artist ?? (isLive ? 'Japanese Radio' : null),
      artUri: (artUri != null && artUri.isNotEmpty)
          ? Uri.tryParse(artUri)
          : null,
      extras: {'live': isLive},
    );
    songTitle.value = null;
    _userWantsPlay = true;
    _retries = 0;
    mediaItem.add(item);

    try {
      await _player.setSpeed(1.0);
      await _player.setUrl(url);
      unawaited(_player.play());
    } catch (e) {
      await _player.stop();
      throw Exception('Could not play "$title": $e');
    }
  }

  // ---- Sleep timer --------------------------------------------------------

  void setSleepTimer(Duration? duration) {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    if (duration == null) {
      sleepRemaining.value = null;
      return;
    }
    final end = DateTime.now().add(duration);
    sleepRemaining.value = duration;
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = end.difference(DateTime.now());
      if (left <= Duration.zero) {
        timer.cancel();
        _sleepTicker = null;
        sleepRemaining.value = null;
        pause();
      } else {
        sleepRemaining.value = left;
      }
    });
  }

  @override
  Future<void> onTaskRemoved() async {
    await stop();
    await super.onTaskRemoved();
  }
}
