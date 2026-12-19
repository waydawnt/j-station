import 'package:flutter/services.dart';

/// Native helpers: keep the CPU/Wi-Fi awake while a stream plays, and ask for
/// the notification permission Android 13+ needs to show the player controls.
class PowerService {
  static const _channel = MethodChannel('jstation/power');

  static Future<void> acquire() => _call('acquire');
  static Future<void> release() => _call('release');
  static Future<void> requestNotifications() => _call('requestNotifications');

  static Future<void> _call(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } catch (_) {
      // Missing on other platforms or before the engine is ready: ignore.
    }
  }
}
