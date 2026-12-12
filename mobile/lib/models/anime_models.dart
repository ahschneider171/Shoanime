class EpisodeCount {
  final int sub;
  final int dub;

  const EpisodeCount({this.sub = 0, this.dub = 0});

  factory EpisodeCount.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const EpisodeCount();
    return EpisodeCount(
      sub: _asInt(json['sub']),
      dub: _asInt(json['dub']),
    );
  }
}

class AnimeSummary {
  final String id;
  final String name;
  final String? jname;
  final String poster;
  final String? description;
  final String? type;
  final String? duration;
  final String? rating;
  final int? rank;
  final EpisodeCount episodes;

  const AnimeSummary({
    required this.id,
    required this.name,
    required this.poster,
    this.jname,
    this.description,
    this.type,
    this.duration,
    this.rating,
    this.rank,
    this.episodes = const EpisodeCount(),
  });

  factory AnimeSummary.fromJson(Map<String, dynamic> json) {
    return AnimeSummary(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? 'Untitled').toString(),
      jname: json['jname']?.toString(),
      poster: (json['poster'] ?? '').toString(),
      description: json['description']?.toString(),
      type: json['type']?.toString(),
      duration: json['duration']?.toString(),
      rating: json['rating']?.toString(),
      rank: json['rank'] == null ? null : _asInt(json['rank']),
      episodes: EpisodeCount.fromJson(
        json['episodes'] is Map<String, dynamic>
            ? json['episodes'] as Map<String, dynamic>
            : null,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'jname': jname,
        'poster': poster,
        'description': description,
        'type': type,
        'duration': duration,
        'rating': rating,
        'rank': rank,
        'episodes': {'sub': episodes.sub, 'dub': episodes.dub},
      };
}

class HomeFeed {
  final List<AnimeSummary> spotlightAnimes;
  final List<AnimeSummary> trendingAnimes;
  final List<AnimeSummary> latestEpisodeAnimes;
  final List<AnimeSummary> top10Today;
  final List<AnimeSummary> top10Week;

  const HomeFeed({
    required this.spotlightAnimes,
    required this.trendingAnimes,
    required this.latestEpisodeAnimes,
    required this.top10Today,
    required this.top10Week,
  });

  factory HomeFeed.fromJson(Map<String, dynamic> json) {
    final top10 = json['top10Animes'] is Map<String, dynamic>
        ? json['top10Animes'] as Map<String, dynamic>
        : <String, dynamic>{};

    return HomeFeed(
      spotlightAnimes: _parseList(json['spotlightAnimes']),
      trendingAnimes: _parseList(json['trendingAnimes']),
      latestEpisodeAnimes: _parseList(json['latestEpisodeAnimes']),
      top10Today: _parseList(top10['today']),
      top10Week: _parseList(top10['week']),
    );
  }
}

class PagedAnimeResult {
  final List<AnimeSummary> animes;
  final int currentPage;
  final int totalPages;
  final bool hasNextPage;

  const PagedAnimeResult({
    required this.animes,
    required this.currentPage,
    required this.totalPages,
    required this.hasNextPage,
  });

  factory PagedAnimeResult.fromJson(Map<String, dynamic> json) {
    return PagedAnimeResult(
      animes: _parseList(json['animes']),
      currentPage: _asInt(json['currentPage'], fallback: 1),
      totalPages: _asInt(json['totalPages'], fallback: 1),
      hasNextPage: json['hasNextPage'] == true,
    );
  }
}

class AnimeDetail {
  final String id;
  final String name;
  final String poster;
  final String description;
  final String? rating;
  final String? quality;
  final String? type;
  final String? duration;
  final String? status;
  final String? aired;
  final List<String> genres;
  final List<String> studios;
  final EpisodeCount episodes;
  final List<AnimeSummary> recommendedAnimes;

  const AnimeDetail({
    required this.id,
    required this.name,
    required this.poster,
    required this.description,
    this.rating,
    this.quality,
    this.type,
    this.duration,
    this.status,
    this.aired,
    this.genres = const [],
    this.studios = const [],
    this.episodes = const EpisodeCount(),
    this.recommendedAnimes = const [],
  });

  factory AnimeDetail.fromJson(Map<String, dynamic> json) {
    final animeObj = json['anime'] is Map<String, dynamic>
        ? json['anime'] as Map<String, dynamic>
        : <String, dynamic>{};
    final info = animeObj['info'] is Map<String, dynamic>
        ? animeObj['info'] as Map<String, dynamic>
        : <String, dynamic>{};
    final stats = info['stats'] is Map<String, dynamic>
        ? info['stats'] as Map<String, dynamic>
        : <String, dynamic>{};
    final moreInfo = animeObj['moreInfo'] is Map<String, dynamic>
        ? animeObj['moreInfo'] as Map<String, dynamic>
        : <String, dynamic>{};

    return AnimeDetail(
      id: (info['id'] ?? '').toString(),
      name: (info['name'] ?? 'Untitled').toString(),
      poster: (info['poster'] ?? '').toString(),
      description: (info['description'] ?? 'No synopsis available.').toString(),
      rating: stats['rating']?.toString(),
      quality: stats['quality']?.toString(),
      type: stats['type']?.toString(),
      duration: stats['duration']?.toString(),
      status: moreInfo['status']?.toString(),
      aired: moreInfo['aired']?.toString(),
      genres: _stringList(moreInfo['genres']),
      studios: _stringList(moreInfo['studios']),
      episodes: EpisodeCount.fromJson(
        stats['episodes'] is Map<String, dynamic>
            ? stats['episodes'] as Map<String, dynamic>
            : null,
      ),
      recommendedAnimes: _parseList(json['recommendedAnimes']),
    );
  }

  AnimeSummary toSummary() => AnimeSummary(
        id: id,
        name: name,
        poster: poster,
        description: description,
        type: type,
        duration: duration,
        rating: rating,
        episodes: episodes,
      );
}

class EpisodeItem {
  final String episodeId;
  final int number;
  final String title;
  final bool isFiller;

  const EpisodeItem({
    required this.episodeId,
    required this.number,
    required this.title,
    this.isFiller = false,
  });

  factory EpisodeItem.fromJson(Map<String, dynamic> json) {
    final numVal = _asInt(json['number'], fallback: 1);
    return EpisodeItem(
      episodeId: (json['episodeId'] ?? '').toString(),
      number: numVal,
      title: (json['title'] ?? 'Episode $numVal').toString(),
      isFiller: json['isFiller'] == true,
    );
  }
}

class EpisodeServer {
  final String serverName;
  final int serverId;

  const EpisodeServer({required this.serverName, required this.serverId});

  factory EpisodeServer.fromJson(Map<String, dynamic> json) {
    return EpisodeServer(
      serverName: (json['serverName'] ?? 'hd-1').toString(),
      serverId: _asInt(json['serverId']),
    );
  }
}

class EpisodeServersResponse {
  final List<EpisodeServer> sub;
  final List<EpisodeServer> dub;
  final List<EpisodeServer> raw;

  const EpisodeServersResponse({
    this.sub = const [],
    this.dub = const [],
    this.raw = const [],
  });

  factory EpisodeServersResponse.fromJson(Map<String, dynamic> json) {
    return EpisodeServersResponse(
      sub: _parseServerList(json['sub']),
      dub: _parseServerList(json['dub']),
      raw: _parseServerList(json['raw']),
    );
  }

  static List<EpisodeServer> _parseServerList(dynamic rawList) {
    if (rawList is! List) return [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(EpisodeServer.fromJson)
        .toList();
  }
}

class StreamSource {
  final String url;
  final String type;
  final bool isM3U8;

  const StreamSource({
    required this.url,
    required this.type,
    required this.isM3U8,
  });

  factory StreamSource.fromJson(Map<String, dynamic> json) {
    final url = (json['url'] ?? '').toString();
    return StreamSource(
      url: url,
      type: (json['type'] ?? 'hls').toString(),
      isM3U8: json['isM3U8'] == true || url.contains('.m3u8'),
    );
  }
}

class SubtitleTrack {
  final String file;
  final String label;
  final String kind;
  final bool isDefault;

  const SubtitleTrack({
    required this.file,
    required this.label,
    required this.kind,
    this.isDefault = false,
  });

  factory SubtitleTrack.fromJson(Map<String, dynamic> json) {
    return SubtitleTrack(
      file: (json['file'] ?? json['url'] ?? '').toString(),
      label: (json['label'] ?? json['lang'] ?? 'Unknown').toString(),
      kind: (json['kind'] ?? 'captions').toString(),
      isDefault: json['default'] == true,
    );
  }
}

class EpisodeSourcesResponse {
  final List<StreamSource> sources;
  final List<SubtitleTrack> tracks;
  final int? introStart;
  final int? introEnd;
  final int? outroStart;
  final int? outroEnd;

  const EpisodeSourcesResponse({
    required this.sources,
    required this.tracks,
    this.introStart,
    this.introEnd,
    this.outroStart,
    this.outroEnd,
  });

  factory EpisodeSourcesResponse.fromJson(Map<String, dynamic> json) {
    final rawSources = json['sources'] is List ? json['sources'] as List : [];
    final rawTracks = json['tracks'] is List
        ? json['tracks'] as List
        : (json['subtitles'] is List ? json['subtitles'] as List : []);
    final intro = json['intro'] is Map<String, dynamic>
        ? json['intro'] as Map<String, dynamic>
        : null;
    final outro = json['outro'] is Map<String, dynamic>
        ? json['outro'] as Map<String, dynamic>
        : null;

    return EpisodeSourcesResponse(
      sources: rawSources
          .whereType<Map<String, dynamic>>()
          .map(StreamSource.fromJson)
          .where((s) => s.url.isNotEmpty)
          .toList(),
      tracks: rawTracks
          .whereType<Map<String, dynamic>>()
          .map(SubtitleTrack.fromJson)
          .where((t) =>
              t.file.isNotEmpty && t.kind.toLowerCase() != 'thumbnails')
          .toList(),
      introStart: intro == null ? null : _asInt(intro['start']),
      introEnd: intro == null ? null : _asInt(intro['end']),
      outroStart: outro == null ? null : _asInt(outro['start']),
      outroEnd: outro == null ? null : _asInt(outro['end']),
    );
  }
}

class WatchHistoryItem {
  final String animeId;
  final String animeName;
  final String poster;
  final String episodeId;
  final int episodeNumber;
  final String episodeTitle;
  final int positionSeconds;
  final int updatedAtMillis;

  const WatchHistoryItem({
    required this.animeId,
    required this.animeName,
    required this.poster,
    required this.episodeId,
    required this.episodeNumber,
    required this.episodeTitle,
    required this.positionSeconds,
    required this.updatedAtMillis,
  });

  factory WatchHistoryItem.fromJson(Map<String, dynamic> json) {
    return WatchHistoryItem(
      animeId: (json['animeId'] ?? '').toString(),
      animeName: (json['animeName'] ?? '').toString(),
      poster: (json['poster'] ?? '').toString(),
      episodeId: (json['episodeId'] ?? '').toString(),
      episodeNumber: _asInt(json['episodeNumber'], fallback: 1),
      episodeTitle: (json['episodeTitle'] ?? '').toString(),
      positionSeconds: _asInt(json['positionSeconds']),
      updatedAtMillis: _asInt(json['updatedAtMillis']),
    );
  }

  Map<String, dynamic> toJson() => {
        'animeId': animeId,
        'animeName': animeName,
        'poster': poster,
        'episodeId': episodeId,
        'episodeNumber': episodeNumber,
        'episodeTitle': episodeTitle,
        'positionSeconds': positionSeconds,
        'updatedAtMillis': updatedAtMillis,
      };
}

List<AnimeSummary> _parseList(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(AnimeSummary.fromJson)
      .toList();
}

List<String> _stringList(dynamic raw) {
  if (raw is List) {
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }
  if (raw is String && raw.trim().isNotEmpty) {
    return raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }
  return [];
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}
