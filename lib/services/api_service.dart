import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:webfeed_plus/webfeed_plus.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/models/podcast.dart';
import 'package:j_station/utils/text_utils.dart';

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

  Future<List<Podcast>> fetchPodcasts({String term = 'podcast'}) async {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': term,
      'country': 'JP',
      'media': 'podcast',
      'limit': '50',
    });
    final response = await http.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to load podcasts.');
    }
    final Map jsonData = json.decode(response.body);
    final List results = jsonData['results'] ?? [];
    final seen = <String>{};
    return results
        .map((j) => Podcast.fromJson(j))
        .where((p) => p.feedUrl.isNotEmpty && seen.add(p.feedUrl))
        .toList();
  }

  static const _maxEpisodes = 60;

  /// Some feeds contain thousands of episodes (many MB). Stream the response
  /// and stop as soon as we have enough items, then close the XML ourselves.
  Future<String> _readFeedHead(String feedUrl) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(feedUrl))
        ..headers.addAll(_headers);
      final response = await client.send(request).timeout(_timeout);
      if (response.statusCode != 200) {
        throw Exception('Failed to load podcast episodes');
      }

      const endTag = '</item>';
      final buffer = StringBuffer();
      var text = '';
      await for (final chunk in response.stream.transform(
        const Utf8Decoder(allowMalformed: true),
      )) {
        buffer.write(chunk);
        text = buffer.toString();
        var count = 0;
        var cut = -1;
        for (final m in endTag.allMatches(text)) {
          if (++count == _maxEpisodes) {
            cut = m.end;
            break;
          }
        }
        if (cut != -1) {
          return '${text.substring(0, cut)}</channel></rss>';
        }
      }
      return text;
    } finally {
      client.close();
    }
  }

  Future<List<PodcastEpisode>> fetchPodcastEpisodes(String feedUrl) async {
    final body = await _readFeedHead(
      feedUrl,
    ).timeout(const Duration(seconds: 30));
    final rssFeed = RssFeed.parse(body);
    return rssFeed.items
            ?.map((item) {
              return PodcastEpisode(
                title: (item.title ?? 'Untitled Episode').trim(),
                description: stripHtml(item.description ?? ''),
                pubDate: formatDate(item.pubDate),
                audioUrl: item.enclosure?.url ?? '',
              );
            })
            .where((e) => e.audioUrl.isNotEmpty)
            .take(_maxEpisodes)
            .toList() ??
        [];
  }
}
