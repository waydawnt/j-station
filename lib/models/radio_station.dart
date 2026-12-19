class RadioStation {
  const RadioStation({
    required this.name,
    required this.urlResolved,
    this.lastCheckOk = 1,
    this.favicon,
    this.country,
    this.language,
    this.tags = '',
    this.votes = 0,
  });

  final String name;
  final String urlResolved;
  final int lastCheckOk;
  final String? favicon;
  final String? country;
  final String? language;
  final String tags;
  final int votes;

  List<String> get tagList =>
      tags.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();

  /// Short, human friendly description for list subtitles.
  String get description {
    final lang = (language ?? '').trim();
    final langLabel = lang.isEmpty
        ? 'Japanese'
        : lang[0].toUpperCase() + lang.substring(1);
    // Skip tags that just repeat the language (e.g. "japanese").
    final langWords = lang.toLowerCase().split(RegExp(r'[,\s]+'));
    final tag = tagList
        .where((t) => !langWords.contains(t.toLowerCase()))
        .firstOrNull;
    return tag == null ? langLabel : '$langLabel • $tag';
  }

  factory RadioStation.fromJson(Map json) {
    final name = (json['name'] as String?)?.trim() ?? '';
    return RadioStation(
      name: name.isEmpty ? 'Unknown Station' : name,
      urlResolved: (json['url_resolved'] as String?) ?? '',
      lastCheckOk: (json['lastcheckok'] as num?)?.toInt() ?? 1,
      favicon: json['favicon'] as String?,
      country: json['country'] as String?,
      language: json['language'] as String?,
      tags: (json['tags'] as String?) ?? '',
      votes: (json['votes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'url_resolved': urlResolved,
    'lastcheckok': lastCheckOk,
    'favicon': favicon,
    'country': country,
    'language': language,
    'tags': tags,
    'votes': votes,
  };
}
