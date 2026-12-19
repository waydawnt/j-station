import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:j_station/models/radio_station.dart';

class ApiService {
  /// radio-browser.info runs several mirrors; try each until one answers.
  static const _radioHosts = ['de1', 'fi1', 'at1'];
  static const _timeout = Duration(seconds: 15);
  static const _headers = {'User-Agent': 'J-Station/0.4.0'};

  /// Returns the raw JSON list for one search, trying each mirror in turn.
  Future<List> _search(Map<String, String> params) async {
    Object? lastError;
    for (final host in _radioHosts) {
      try {
        final uri =
            Uri.https('$host.api.radio-browser.info', '/json/stations/search', {
              ...params,
              'hidebroken': 'true',
              'order': 'votes',
              'reverse': 'true',
              'limit': '600',
            });
        final response = await http
            .get(uri, headers: _headers)
            .timeout(_timeout);
        if (response.statusCode == 200) {
          return json.decode(response.body) as List;
        }
        lastError = Exception('HTTP ${response.statusCode}');
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('Failed to load radio stations');
  }

  Future<List<RadioStation>> fetchStations() async {
    // Stations registered in Japan are required. The others are best-effort
    // extras: Japanese-language / J-pop streams registered under other
    // countries (e.g. run from overseas), which the country filter misses.
    final results = await Future.wait([
      _search({'countrycode': 'JP'}),
      _search({'language': 'japanese'}).catchError((_) => <dynamic>[]),
      _search({'tag': 'jpop'}).catchError((_) => <dynamic>[]),
      _search({'tag': 'j-pop'}).catchError((_) => <dynamic>[]),
    ]);

    final stations = <RadioStation>[];
    final seenUrls = <String>{};
    for (final list in results) {
      for (final j in list) {
        final station = RadioStation.fromJson(j);
        final lang = (station.language ?? '').toLowerCase();
        final isJapan = (j['countrycode'] as String?) == 'JP';
        final languageMatch =
            lang.isEmpty ||
            lang.contains('japan') ||
            lang.contains('english') ||
            !isJapan; // extras were already matched by language/tag
        if (station.urlResolved.isEmpty ||
            !languageMatch ||
            station.lastCheckOk == 0) {
          continue;
        }
        if (seenUrls.add(station.urlResolved)) stations.add(station);
      }
    }
    stations.sort((a, b) => b.votes.compareTo(a.votes));
    return stations;
  }
}
