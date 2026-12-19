import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/playback_actions.dart';
import 'package:j_station/theme/city_pop.dart';

/// A radio tuning dial: drag it sideways and the needle moves across the
/// station list, with a click for each station. Releasing tunes in.
class TunerDial extends ConsumerStatefulWidget {
  const TunerDial({super.key});

  @override
  ConsumerState<TunerDial> createState() => _TunerDialState();
}

class _TunerDialState extends ConsumerState<TunerDial>
    with SingleTickerProviderStateMixin {
  static const _stationPx = 56.0;

  late final AnimationController _settle = AnimationController.unbounded(
    vsync: this,
  );
  double _pos = 0; // fractional station index under the needle
  bool _dragging = false;
  int _lastClick = 0;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() => setState(() => _pos = _settle.value));
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  int _indexOfCurrent(List stations, String? url) =>
      stations.indexWhere((s) => s.urlResolved == url);

  @override
  Widget build(BuildContext context) {
    final stations = ref.watch(radioStationProvider).value ?? const [];
    final url = ref.watch(currentPlayingProvider.select((s) => s.url));
    final idx = _indexOfCurrent(stations, url);
    if (stations.isEmpty || idx < 0) return const SizedBox.shrink();

    // Follow the playing station whenever the user isn't touching the dial.
    if (!_dragging && !_settle.isAnimating) _pos = idx.toDouble();

    final shown = _pos.round().clamp(0, stations.length - 1);
    final label = stations[shown].name;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) {
        _settle.stop();
        _dragging = true;
      },
      onHorizontalDragUpdate: (d) {
        setState(() {
          _pos = (_pos - d.delta.dx / _stationPx).clamp(
            0.0,
            stations.length - 1.0,
          );
          final r = _pos.round();
          if (r != _lastClick) {
            _lastClick = r;
            HapticFeedback.selectionClick();
          }
        });
      },
      onHorizontalDragEnd: (_) async {
        final ctx = context;
        _dragging = false;
        final target = _pos.round().clamp(0, stations.length - 1);
        _settle.value = _pos;
        await _settle.animateTo(
          target.toDouble(),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
        );
        if (target != idx && ctx.mounted) {
          playStation(ctx, ref, stations[target]);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 46,
            width: double.infinity,
            child: CustomPaint(painter: _DialPainter(_pos * _stationPx)),
          ),
          const SizedBox(height: 4),
          Text(
            _dragging ? label : 'Swipe to tune',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              color: _dragging
                  ? CityPop.teal
                  : CityPop.peach.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.offset);

  final double offset;

  @override
  void paint(Canvas canvas, Size size) {
    const tickGap = 14.0;
    final cx = size.width / 2;
    final minor = Paint()
      ..color = CityPop.peach.withValues(alpha: 0.35)
      ..strokeWidth = 1.5;
    final major = Paint()
      ..color = CityPop.peach.withValues(alpha: 0.85)
      ..strokeWidth = 2.5;

    final first = ((offset - cx) / tickGap).floor();
    final last = ((offset + cx) / tickGap).ceil();
    for (var i = first; i <= last; i++) {
      final x = cx + i * tickGap - offset;
      final isMajor = i % 4 == 0;
      canvas.drawLine(
        Offset(x, size.height - (isMajor ? 26 : 14)),
        Offset(x, size.height - 2),
        isMajor ? major : minor,
      );
    }

    final needle = Paint()
      ..color = CityPop.pinkSoft
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, 6), Offset(cx, size.height), needle);
    canvas.drawCircle(Offset(cx, 5), 5, Paint()..color = CityPop.pinkSoft);
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) => old.offset != offset;
}
