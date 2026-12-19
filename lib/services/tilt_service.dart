import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Phone tilt as a smoothed offset in roughly -1..1, used to slide the
/// specular highlight across the glass. Stopped while the app is in the
/// background to save battery.
class TiltService {
  TiltService._();

  static final ValueNotifier<Offset> tilt = ValueNotifier(Offset.zero);
  static StreamSubscription<AccelerometerEvent>? _sub;

  static void start() {
    _sub ??= accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen((e) {
          // Held upright, gravity is ~ +9.8 on y. Use a relaxed 45° baseline.
          final tx = (-e.x / 9.8).clamp(-1.0, 1.0);
          final ty = ((e.y / 9.8 - 0.7) * 2).clamp(-1.0, 1.0);
          final old = tilt.value;
          final next = Offset(
            old.dx + (tx - old.dx) * 0.18,
            old.dy + (ty - old.dy) * 0.18,
          );
          // Skip tiny changes so we don't repaint the glass for sensor noise.
          if ((next - old).distance > 0.012) tilt.value = next;
        }, onError: (_) {});
  }

  static void stop() {
    _sub?.cancel();
    _sub = null;
  }
}
