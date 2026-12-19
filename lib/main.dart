import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/screens/home_page.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/services/storage_service.dart';
import 'package:j_station/widgets/glass.dart';

// Sakura-neon pink: the anime / Tokyo-at-night accent.
const Color japaneseSeedColor = Color(0xFFFF5C93);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  final audioHandler = await AudioService.init<MyAudioHandler>(
    builder: () => MyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.spawner.audio',
      androidNotificationChannelName: 'J-Station',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      fastForwardInterval: Duration(seconds: 10),
      rewindInterval: Duration(seconds: 10),
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const MyApp(),
    ),
  );
}

ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: japaneseSeedColor,
    brightness: brightness,
  );
  final dark = brightness == Brightness.dark;
  final fill = dark
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.05);
  final border = dark
      ? Colors.white.withValues(alpha: 0.16)
      : Colors.black.withValues(alpha: 0.08);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // Rounded, friendly Latin type; Japanese falls back to the system CJK font.
    fontFamily: 'Nunito',
    fontFamilyFallback: const [
      'Noto Sans JP',
      'Noto Sans CJK JP',
      'sans-serif',
    ],
    // Transparent so the glass gradient behind every screen shows through.
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: fill,
      selectedColor: scheme.primary.withValues(alpha: 0.35),
      side: BorderSide(color: border),
      shape: const StadiumBorder(),
    ),
    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(fill),
      side: WidgetStatePropertyAll(BorderSide(color: border)),
      elevation: const WidgetStatePropertyAll(0),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'J-Station',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      builder: (context, child) => GlassBackground(child: child!),
      home: const HomePage(),
    );
  }
}
