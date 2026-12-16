// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

const String aniListEndpoint = 'https://graphql.anilist.co';

typedef GraphQlTransport =
    Future<GraphQlResponse> Function(
      String query,
      Map<String, Object?> variables,
    );

class GraphQlResponse {
  const GraphQlResponse(this.statusCode, this.body, {this.headers = const {}});
  final int statusCode;
  final String body;
  final Map<String, String> headers;
}

class AniListException implements Exception {
  const AniListException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class AniListAnime {
  const AniListAnime({
    required this.id,
    required this.title,
    this.nativeTitle = '',
    this.alternativeTitles = const [],
    this.coverImage = '',
    this.bannerImage = '',
    this.description = '',
    this.score,
    this.genres = const [],
    this.status = '',
    this.format = '',
    this.season = '',
    this.seasonYear,
    this.studios = const [],
    this.episodes,
    this.duration,
    this.nextAiringEpisode,
    this.streamingEpisodes = const [],
  });

  final int id;
  final String title;
  final String nativeTitle;
  final List<String> alternativeTitles;
  final String coverImage;
  final String bannerImage;
  final String description;
  final int? score;
  final List<String> genres;
  final String status;
  final String format;
  final String season;
  final int? seasonYear;
  final List<String> studios;
  final int? episodes;
  final int? duration;
  final int? nextAiringEpisode;
  final List<StreamingEpisode> streamingEpisodes;

  factory AniListAnime.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> titles =
        (json['title'] as Map?)?.cast<String, dynamic>() ?? {};
    final Map<String, dynamic> cover =
        (json['coverImage'] as Map?)?.cast<String, dynamic>() ?? {};
    final Map<String, dynamic> airing =
        (json['nextAiringEpisode'] as Map?)?.cast<String, dynamic>() ?? {};
    final Map<String, dynamic> studioConnection =
        (json['studios'] as Map?)?.cast<String, dynamic>() ?? {};
    final List<dynamic> studioNodes =
        (studioConnection['nodes'] as List?) ?? const [];
    final List<dynamic> streams =
        (json['streamingEpisodes'] as List?) ?? const [];
    return AniListAnime(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (titles['english'] as String?)?.trim().isNotEmpty == true
          ? titles['english'] as String
          : (titles['romaji'] as String? ?? 'Untitled'),
      nativeTitle: titles['native'] as String? ?? '',
      alternativeTitles: <String>[
        if (titles['romaji'] is String) titles['romaji'] as String,
        ...(json['synonyms'] as List? ?? const []).whereType<String>(),
      ],
      coverImage:
          cover['extraLarge'] as String? ?? cover['large'] as String? ?? '',
      bannerImage: json['bannerImage'] as String? ?? '',
      description: json['description'] as String? ?? '',
      score: (json['averageScore'] as num?)?.toInt(),
      genres: (json['genres'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      status: json['status'] as String? ?? '',
      format: json['format'] as String? ?? '',
      season: json['season'] as String? ?? '',
      seasonYear: (json['seasonYear'] as num?)?.toInt(),
      studios: studioNodes
          .map((dynamic e) => (e as Map)['name'] as String? ?? '')
          .where((String e) => e.isNotEmpty)
          .toList(),
      episodes: (json['episodes'] as num?)?.toInt(),
      duration: (json['duration'] as num?)?.toInt(),
      nextAiringEpisode: (airing['timeUntilAiring'] as num?)?.toInt(),
      streamingEpisodes: streams
          .map(
            (dynamic e) =>
                StreamingEpisode.fromJson((e as Map).cast<String, dynamic>()),
          )
          .toList(),
    );
  }

  static const String fields = '''
    id title { romaji english native }
    synonyms
    coverImage { large extraLarge } bannerImage description(asHtml: false)
    averageScore genres status format season seasonYear episodes duration
    nextAiringEpisode { timeUntilAiring episode }
    studios(isMain: true) { nodes { name } }
    streamingEpisodes { title url site }
  ''';
}

class StreamingEpisode {
  const StreamingEpisode({
    required this.title,
    required this.url,
    required this.site,
  });
  final String title;
  final String url;
  final String site;
  factory StreamingEpisode.fromJson(Map<String, dynamic> json) =>
      StreamingEpisode(
        title: json['title'] as String? ?? '',
        url: json['url'] as String? ?? '',
        site: json['site'] as String? ?? '',
      );
}

class AniListPage {
  const AniListPage(this.items, {required this.hasNextPage});
  final List<AniListAnime> items;
  final bool hasNextPage;
}

class AniListClient {
  AniListClient({
    GraphQlTransport? transport,
    SharedPreferences? preferences,
    DateTime Function()? clock,
    Future<void> Function(Duration)? wait,
    this.cacheTtl = const Duration(hours: 6),
    this.maxRateLimitRetries = 2,
  }) : _transport = transport ?? _httpTransport,
       _preferences = preferences,
       _clock = clock ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed;

  final GraphQlTransport _transport;
  final SharedPreferences? _preferences;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _wait;
  final Duration cacheTtl;
  final int maxRateLimitRetries;
  static const String _cachePrefix = 'yoru_anilist_cache_v1_';
  static const String _fields = AniListAnime.fields;

  Future<List<AniListAnime>> fetchHome(String kind) async {
    final String field = switch (kind) {
      'trending' => 'trending',
      'popular' => 'popular',
      'airing' => 'airing',
      _ => throw ArgumentError.value(kind, 'kind'),
    };
    final String query =
        '''query { Page(page: 1, perPage: 20) { media(
      type: ANIME, isAdult: false, sort: ${switch (field) {
          'trending' => 'TRENDING_DESC',
          'popular' => 'POPULARITY_DESC',
          _ => 'POPULARITY_DESC',
        }}${field == 'airing' ? ', status: RELEASING' : ''}) { $_fields } } }''';
    return _mediaPage(query, const {}).then((AniListPage p) => p.items);
  }

  Future<AniListPage> search({
    String title = '',
    String? genre,
    String? season,
    int? year,
    int page = 1,
  }) async {
    final Map<String, Object?> variables = <String, Object?>{
      'search': title.trim().isEmpty ? null : title.trim(),
      'genre': genre,
      'season': season,
      'year': year,
      'page': page,
    };
    final String query =
        '''query(\$search: String, \$genre: String, \$season: MediaSeason, \$year: Int, \$page: Int) {
      Page(page: \$page, perPage: 25) { pageInfo { hasNextPage }
        media(type: ANIME, isAdult: false, search: \$search, genre: \$genre, season: \$season,
          seasonYear: \$year, sort: POPULARITY_DESC) { $_fields }
      }
    }''';
    return _mediaPage(query, variables);
  }

  Future<AniListAnime> anime(int id) async {
    final String query =
        '''query(\$id: Int) { Media(id: \$id, type: ANIME) { $_fields } }''';
    final Map<String, dynamic> data = await _request(query, <String, Object?>{
      'id': id,
    });
    final Object? raw = data['Media'];
    if (raw is! Map<String, dynamic>) {
      throw const AniListException('Anime was not found.');
    }
    return AniListAnime.fromJson(raw);
  }

  Future<AniListPage> _mediaPage(
    String query,
    Map<String, Object?> variables,
  ) async {
    final Map<String, dynamic> data = await _request(query, variables);
    final Map<String, dynamic> page =
        (data['Page'] as Map?)?.cast<String, dynamic>() ?? {};
    final List<dynamic> media = (page['media'] as List?) ?? const [];
    final Map<String, dynamic> info =
        (page['pageInfo'] as Map?)?.cast<String, dynamic>() ?? {};
    return AniListPage(
      media
          .whereType<Map>()
          .map((Map e) => AniListAnime.fromJson(e.cast<String, dynamic>()))
          .where((AniListAnime e) => e.id > 0)
          .toList(),
      hasNextPage: info['hasNextPage'] as bool? ?? false,
    );
  }

  Future<Map<String, dynamic>> _request(
    String query,
    Map<String, Object?> variables,
  ) async {
    final String encodedVariables = jsonEncode(variables);
    final String key =
        '$_cachePrefix${base64Url.encode(utf8.encode('$query\n$encodedVariables'))}';
    final Map<String, dynamic>? cached = await _readCache(key);
    final bool fresh =
        cached != null &&
        _clock().difference(
              DateTime.fromMillisecondsSinceEpoch(cached['_cachedAt'] as int),
            ) <
            cacheTtl;
    if (fresh) {
      return (cached['data'] as Map).cast<String, dynamic>();
    }
    try {
      GraphQlResponse response;
      for (int attempt = 0; ; attempt++) {
        response = await _transport(query, variables);
        if (response.statusCode != 429 || attempt >= maxRateLimitRetries) {
          break;
        }
        final int seconds =
            int.tryParse(response.headers['retry-after'] ?? '') ??
            (1 << attempt);
        await _wait(Duration(seconds: seconds.clamp(1, 120)));
      }
      if (response.statusCode == 429) {
        throw const AniListException(
          'AniList rate limit reached. Please try again shortly.',
          statusCode: 429,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AniListException(
          'AniList returned HTTP ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AniListException('AniList returned an invalid response.');
      }
      if (decoded['errors'] is List && (decoded['errors'] as List).isNotEmpty) {
        final Map? error = (decoded['errors'] as List).first as Map?;
        throw AniListException(
          error?['message'] as String? ?? 'AniList request failed.',
        );
      }
      final Map<String, dynamic> data =
          (decoded['data'] as Map?)?.cast<String, dynamic>() ?? {};
      await _writeCache(key, <String, dynamic>{
        '_cachedAt': _clock().millisecondsSinceEpoch,
        'data': data,
      });
      return data;
    } on AniListException {
      if (cached != null) {
        return (cached['data'] as Map).cast<String, dynamic>();
      }
      rethrow;
    } on Object catch (error) {
      if (cached != null) {
        return (cached['data'] as Map).cast<String, dynamic>();
      }
      throw AniListException(
        'Unable to reach AniList. Check your connection. ($error)',
      );
    }
  }

  Future<Map<String, dynamic>?> _readCache(String key) async {
    final SharedPreferences prefs =
        _preferences ?? await SharedPreferences.getInstance();
    final String? raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return (jsonDecode(raw) as Map).cast<String, dynamic>();
    } on Object {
      return null;
    }
  }

  Future<void> _writeCache(String key, Map<String, dynamic> value) async {
    final SharedPreferences prefs =
        _preferences ?? await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }
}

Future<GraphQlResponse> _httpTransport(
  String query,
  Map<String, Object?> variables,
) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15);
  try {
    final HttpClientRequest request = await client.postUrl(
      Uri.parse(aniListEndpoint),
    );
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.userAgentHeader, 'Yoru/1.0');
    request.add(
      utf8.encode(
        jsonEncode(<String, Object?>{'query': query, 'variables': variables}),
      ),
    );
    final HttpClientResponse response = await request.close();
    final String body = await utf8.decodeStream(response);
    return GraphQlResponse(
      response.statusCode,
      body,
      headers: <String, String>{
        'retry-after': response.headers.value('retry-after') ?? '',
      },
    );
  } finally {
    client.close(force: true);
  }
}
