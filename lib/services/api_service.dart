import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:j_station/models/radio_station.dart';

class ApiService {
  /// radio-browser.info runs several mirrors; try each until one answers.
  static const _radioHosts = ['de1', 'fi1', 'at1'];
  static const _timeout = Duration(seconds: 15);
  static const _headers = {'User-Agent': 'J-Station/0.4.0'};

  Future<List<RadioStation>> fetchStations() async {
    Object? lastError;
    for (final host in _radioHosts) {
      try {
        final uri =
            Uri.https('$host.api.radio-browser.info', '/json/stations/search', {
              'countrycode': 'JP',
              'hidebroken': 'true',
              'order': 'votes',
              'reverse': 'true',
              'limit': '600',
            });
        final response = await http
            .get(uri, headers: _headers)
            .timeout(_timeout);
        if (response.statusCode != 200) {
          lastError = Exception('HTTP ${response.statusCode}');
          continue;
        }
        final List jsonData = json.decode(response.body);
        final seenUrls = <String>{};
        return jsonData.map((j) => RadioStation.fromJson(j)).where((station) {
          final lang = (station.language ?? '').toLowerCase();
          final languageMatch =
              lang.isEmpty ||
              lang.contains('japan') ||
              lang.contains('english');
          if (station.urlResolved.isEmpty ||
              !languageMatch ||
              station.lastCheckOk == 0) {
            return false;
          }
          return seenUrls.add(station.urlResolved);
        }).toList();
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('Failed to load radio stations');
  }
}
