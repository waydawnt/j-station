import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:j_station/models/radio_station.dart';

enum StationMood {
  pop,
  jazz,
  news,
  rock,
  classical,
  talk,
  anime,
  electronic,
  other,
}

/// Colours and motifs for a station's generated cover art. Everything is
/// derived deterministically from the station itself, so a station always
/// looks the same and no image files (or licences) are involved.
class StationPalette {
  const StationPalette({
    required this.mood,
    required this.top,
    required this.bottom,
    required this.accent,
    required this.kanji,
    required this.night,
    required this.seed,
  });

  final StationMood mood;
  final Color top;
  final Color bottom;
  final Color accent;
  final String kanji;
  final bool night;
  final int seed;
}

int _fnv1a(String input) {
  var hash = 0x811C9DC5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7FFFFFFF;
  }
  return hash;
}

StationMood _moodOf(RadioStation s) {
  final text = '${s.tags} ${s.name}'.toLowerCase();
  bool any(List<String> words) => words.any(text.contains);
  if (any(['jazz', 'blues', 'swing'])) return StationMood.jazz;
  if (any(['rock', 'metal', 'punk'])) return StationMood.rock;
  if (any(['classical', 'orchestra', 'piano'])) return StationMood.classical;
  if (any(['anime', 'vocaloid', 'game', 'otaku'])) return StationMood.anime;
  if (any(['electronic', 'techno', 'house', 'edm', 'dance', 'trance'])) {
    return StationMood.electronic;
  }
  if (any(['news', 'nhk'])) return StationMood.news;
  if (any(['talk', 'culture', 'sport', 'comedy'])) return StationMood.talk;
  if (any(['pop', 'idol', 'hits', 'top', 'j1'])) return StationMood.pop;
  return StationMood.other;
}

Color _shift(Color c, double degrees) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withHue((hsl.hue + degrees) % 360).toColor();
}

StationPalette paletteFor(RadioStation station) {
  final seed = _fnv1a('${station.name}|${station.urlResolved}');
  final rnd = math.Random(seed);
  final shift = (rnd.nextDouble() - 0.5) * 36; // +-18 degrees of variety

  var mood = _moodOf(station);
  if (mood == StationMood.other) {
    const fallback = [
      StationMood.pop,
      StationMood.anime,
      StationMood.classical,
      StationMood.talk,
    ];
    mood = fallback[seed % fallback.length];
  }

  late Color top, bottom, accent;
  late String kanji;
  var night = false;
  switch (mood) {
    case StationMood.pop:
      top = const Color(0xFF7B5CFF);
      bottom = const Color(0xFFFF6FB5);
      accent = const Color(0xFFFF8FCB);
      kanji = '歌';
    case StationMood.jazz:
      top = const Color(0xFF1B2A6B);
      bottom = const Color(0xFFE8844A);
      accent = const Color(0xFFFFB067);
      kanji = '夜';
      night = true;
    case StationMood.news:
      top = const Color(0xFFFF7A59);
      bottom = const Color(0xFFFFC785);
      accent = const Color(0xFFFFA05C);
      kanji = '報';
    case StationMood.rock:
      top = const Color(0xFF2A0A1E);
      bottom = const Color(0xFFFF3D54);
      accent = const Color(0xFFFF4D66);
      kanji = '雷';
      night = true;
    case StationMood.classical:
      top = const Color(0xFFB5A8FF);
      bottom = const Color(0xFFFFC2D9);
      accent = const Color(0xFFFFA3C7);
      kanji = '桜';
    case StationMood.talk:
      top = const Color(0xFF3B6FD8);
      bottom = const Color(0xFF7FDCE8);
      accent = const Color(0xFF5CCFE0);
      kanji = '話';
    case StationMood.anime:
      top = const Color(0xFF4A56E2);
      bottom = const Color(0xFFFF8FD8);
      accent = const Color(0xFFB08CFF);
      kanji = '夢';
      night = true;
    case StationMood.electronic:
      top = const Color(0xFF1B1464);
      bottom = const Color(0xFF00D4FF);
      accent = const Color(0xFF3DE3FF);
      kanji = '電';
      night = true;
    case StationMood.other:
      top = const Color(0xFF4A56E2);
      bottom = const Color(0xFFFF8FD8);
      accent = const Color(0xFFB08CFF);
      kanji = '波';
  }

  return StationPalette(
    mood: mood,
    top: _shift(top, shift),
    bottom: _shift(bottom, shift),
    accent: _shift(accent, shift),
    kanji: kanji,
    night: night,
    seed: seed,
  );
}
