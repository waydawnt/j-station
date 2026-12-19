import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/screens/home_page.dart';
import 'package:j_station/services/audio_handler.dart';
import 'package:j_station/services/storage_service.dart';
import 'package:j_station/theme/city_pop.dart';
import 'package:j_station/widgets/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  final audioHandler = await AudioService.init<MyAudioHandler>(
    builder: () => MyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.spawner.audio',
      androidNotificationChannelName: 'J-Station',
      androidNotificationIcon: 'drawable/ic_stat_radio',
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
  final scheme = cityPopScheme(brightness);
  final dark = brightness == Brightness.dark;
  final ink = scheme.onSurface;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'ZenMaruGothic',
    fontFamilyFallback: const ['Nunito', 'Noto Sans JP', 'sans-serif'],
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
      titleTextStyle: TextStyle(
        fontFamily: 'ZenMaruGothic',
        fontWeight: FontWeight.w900,
        fontSize: 26,
        color: ink,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: scheme.secondary,
      checkmarkColor: scheme.onSecondary,
      labelStyle: TextStyle(fontWeight: FontWeight.w900, color: ink),
      secondaryLabelStyle: TextStyle(
        fontWeight: FontWeight.w900,
        color: scheme.onSecondary,
      ),
      side: BorderSide(color: scheme.outline, width: 2),
      shape: const StadiumBorder(),
    ),
    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(
        dark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.55),
      ),
      side: WidgetStatePropertyAll(BorderSide(color: scheme.outline, width: 2)),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: WidgetStatePropertyAll(
        TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(backgroundColor: null),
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
      builder: (context, child) {
        final dark =
            MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: GlassBackground(child: child!),
        );
      },
      home: const HomePage(),
    );
  }
}
