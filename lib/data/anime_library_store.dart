// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'anilist_client.dart';
import 'local_library.dart';

const double animeMatchConfidenceThreshold = .82;

String normalizeAnimeTitle(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ');

double animeTitleMatchConfidence(String localTitle, AniListAnime anime) {
  final String local = normalizeAnimeTitle(localTitle);
  if (local.isEmpty) return 0;
  final List<String> candidates = <String>[
    anime.title,
    anime.nativeTitle,
    ...anime.alternativeTitles,
  ].map(normalizeAnimeTitle).where((String title) => title.isNotEmpty).toList();
  if (candidates.contains(local)) return 1;
  final Set<String> localTokens = local
      .split(' ')
      .where((String s) => s.length > 1)
      .toSet();
  double best = 0;
  for (final String candidate in candidates) {
    final Set<String> candidateTokens = candidate
        .split(' ')
        .where((String s) => s.length > 1)
        .toSet();
    if (localTokens.isEmpty || candidateTokens.isEmpty) continue;
    final int common = localTokens.intersection(candidateTokens).length;
    final int total = localTokens.union(candidateTokens).length;
    final double score = total == 0 ? 0 : common / total;
    if (score > best) best = score;
  }
  return best;
}

int countWatchedLocalEpisodes(
  Iterable<LocalEpisode> episodes,
  Set<String> watchedSourceUris,
) => episodes
    .where(
      (LocalEpisode episode) => watchedSourceUris.contains(episode.sourceUri),
    )
    .length;

AniListAnime? confidentAnimeMatch(
  String localTitle,
  Iterable<AniListAnime> candidates,
) {
  AniListAnime? best;
  double confidence = 0;
  for (final AniListAnime candidate in candidates) {
    final double score = animeTitleMatchConfidence(localTitle, candidate);
    if (score > confidence) {
      confidence = score;
      best = candidate;
    }
  }
  return confidence >= animeMatchConfidenceThreshold ? best : null;
}

class AnimeLibraryRecord {
  const AnimeLibraryRecord({
    required this.animeId,
    required this.category,
    this.localSeriesId,
    this.title,
    this.rating,
    this.about,
    this.genres,
    this.status,
    this.favourite = false,
    this.pick = false,
  });

  final int animeId;
  final String category;
  final String? localSeriesId;
  final String? title;
  final int? rating;
  final String? about;
  final List<String>? genres;
  final String? status;
  final bool favourite;
  final bool pick;

  Map<String, Object?> toJson() => <String, Object?>{
    'animeId': animeId,
    'category': category,
    'localSeriesId': localSeriesId,
    'title': title,
    'rating': rating,
    'about': about,
    'genres': genres,
    'status': status,
    'favourite': favourite,
    'pick': pick,
  };

  factory AnimeLibraryRecord.fromJson(Map<String, dynamic> json) =>
      AnimeLibraryRecord(
        animeId: (json['animeId'] as num).toInt(),
        category: json['category'] as String? ?? 'Planned',
        localSeriesId: json['localSeriesId'] as String?,
        title: json['title'] as String?,
        rating: (json['rating'] as num?)?.toInt(),
        about: json['about'] as String?,
        genres: (json['genres'] as List?)?.whereType<String>().toList(),
        status: json['status'] as String?,
        favourite: json['favourite'] as bool? ?? false,
        pick: json['pick'] as bool? ?? false,
      );

  AniListAnime apply(AniListAnime anime) => AniListAnime(
    id: anime.id,
    title: title?.trim().isNotEmpty == true ? title! : anime.title,
    nativeTitle: anime.nativeTitle,
    alternativeTitles: anime.alternativeTitles,
    coverImage: anime.coverImage,
    bannerImage: anime.bannerImage,
    description: about?.trim().isNotEmpty == true ? about! : anime.description,
    score: rating ?? anime.score,
    genres: genres?.isNotEmpty == true ? genres! : anime.genres,
    status: status?.trim().isNotEmpty == true ? status! : anime.status,
    format: anime.format,
    season: anime.season,
    seasonYear: anime.seasonYear,
    studios: anime.studios,
    episodes: anime.episodes,
    duration: anime.duration,
    nextAiringEpisode: anime.nextAiringEpisode,
    streamingEpisodes: anime.streamingEpisodes,
  );
}

class AnimeLibraryStore {
  AnimeLibraryStore({SharedPreferences? preferences})
    : _preferences = preferences;
  final SharedPreferences? _preferences;
  static const String _entriesKey = 'yoru_anime_library_entries_v1';
  static const String _matchesKey = 'yoru_local_anime_matches_v1';

  Future<SharedPreferences> get _prefs async =>
      _preferences ?? await SharedPreferences.getInstance();

  Future<List<AnimeLibraryRecord>> loadEntries() async {
    final String? raw = (await _prefs).getString(_entriesKey);
    if (raw == null) return <AnimeLibraryRecord>[];
    try {
      return (jsonDecode(raw) as List)
          .map(
            (dynamic row) => AnimeLibraryRecord.fromJson(
              (row as Map).cast<String, dynamic>(),
            ),
          )
          .toList();
    } on Object {
      return <AnimeLibraryRecord>[];
    }
  }

  Future<void> setCategory(
    int animeId,
    String category, {
    String? localSeriesId,
  }) async {
    final List<AnimeLibraryRecord> entries = await loadEntries();
    final int index = entries.indexWhere(
      (AnimeLibraryRecord e) => e.animeId == animeId,
    );
    final AnimeLibraryRecord prior = index < 0
        ? AnimeLibraryRecord(animeId: animeId, category: category)
        : entries.removeAt(index);
    entries.add(
      AnimeLibraryRecord(
        animeId: animeId,
        category: category,
        localSeriesId: localSeriesId ?? prior.localSeriesId,
        title: prior.title,
        rating: prior.rating,
        about: prior.about,
        genres: prior.genres,
        status: prior.status,
        favourite: prior.favourite,
        pick: prior.pick,
      ),
    );
    await (await _prefs).setString(
      _entriesKey,
      jsonEncode(entries.map((AnimeLibraryRecord e) => e.toJson()).toList()),
    );
  }

  Future<void> remove(int animeId) async {
    final List<AnimeLibraryRecord> entries = await loadEntries();
    entries.removeWhere((AnimeLibraryRecord e) => e.animeId == animeId);
    await (await _prefs).setString(
      _entriesKey,
      jsonEncode(entries.map((AnimeLibraryRecord e) => e.toJson()).toList()),
    );
  }

  Future<void> saveOverrides(
    int animeId, {
    String? title,
    int? rating,
    String? about,
    List<String>? genres,
    String? status,
  }) async {
    final List<AnimeLibraryRecord> entries = await loadEntries();
    final int index = entries.indexWhere(
      (AnimeLibraryRecord e) => e.animeId == animeId,
    );
    final AnimeLibraryRecord prior = index < 0
        ? AnimeLibraryRecord(animeId: animeId, category: 'Planned')
        : entries.removeAt(index);
    entries.add(
      AnimeLibraryRecord(
        animeId: animeId,
        category: prior.category,
        localSeriesId: prior.localSeriesId,
        title: title ?? prior.title,
        rating: rating ?? prior.rating,
        about: about ?? prior.about,
        genres: genres ?? prior.genres,
        status: status ?? prior.status,
        favourite: prior.favourite,
        pick: prior.pick,
      ),
    );
    await (await _prefs).setString(
      _entriesKey,
      jsonEncode(entries.map((AnimeLibraryRecord e) => e.toJson()).toList()),
    );
  }

  Future<void> resetOverrides(int animeId) async {
    final List<AnimeLibraryRecord> entries = await loadEntries();
    final int index = entries.indexWhere(
      (AnimeLibraryRecord e) => e.animeId == animeId,
    );
    if (index < 0) return;
    final AnimeLibraryRecord prior = entries.removeAt(index);
    entries.add(
      AnimeLibraryRecord(
        animeId: prior.animeId,
        category: prior.category,
        localSeriesId: prior.localSeriesId,
        favourite: prior.favourite,
        pick: prior.pick,
      ),
    );
    await (await _prefs).setString(
      _entriesKey,
      jsonEncode(entries.map((AnimeLibraryRecord e) => e.toJson()).toList()),
    );
  }

  /// Puts an anime in or out of the Favourites and My Picks albums. An anime
  /// that is not in the library yet is added as Planned.
  Future<void> setAlbums(int animeId, {bool? favourite, bool? pick}) async {
    final List<AnimeLibraryRecord> entries = await loadEntries();
    final int index = entries.indexWhere(
      (AnimeLibraryRecord e) => e.animeId == animeId,
    );
    final AnimeLibraryRecord prior = index < 0
        ? AnimeLibraryRecord(animeId: animeId, category: 'Planned')
        : entries.removeAt(index);
    entries.add(
      AnimeLibraryRecord(
        animeId: animeId,
        category: prior.category,
        localSeriesId: prior.localSeriesId,
        title: prior.title,
        rating: prior.rating,
        about: prior.about,
        genres: prior.genres,
        status: prior.status,
        favourite: favourite ?? prior.favourite,
        pick: pick ?? prior.pick,
      ),
    );
    await (await _prefs).setString(
      _entriesKey,
      jsonEncode(entries.map((AnimeLibraryRecord e) => e.toJson()).toList()),
    );
  }

  Future<Map<String, int>> loadManualMatches() async {
    final String? raw = (await _prefs).getString(_matchesKey);
    if (raw == null) return <String, int>{};
    try {
      final Map<String, dynamic> stored = (jsonDecode(raw) as Map)
          .cast<String, dynamic>();
      return stored.map(
        (String key, dynamic value) => MapEntry(key, (value as num).toInt()),
      );
    } on Object {
      return <String, int>{};
    }
  }

  Future<void> setManualMatch(String localSeriesId, int animeId) async {
    final SharedPreferences prefs = await _prefs;
    final Map<String, int> matches = await loadManualMatches();
    matches[localSeriesId] = animeId;
    await prefs.setString(_matchesKey, jsonEncode(matches));
  }

  Future<void> removeManualMatch(String localSeriesId) async {
    final SharedPreferences prefs = await _prefs;
    final Map<String, int> matches = await loadManualMatches();
    matches.remove(localSeriesId);
    await prefs.setString(_matchesKey, jsonEncode(matches));
  }
}

List<LocalEpisode> localEpisodesForAnime({
  required AniListAnime anime,
  required int animeId,
  required Iterable<LocalSeries> series,
  required Map<String, int> manualMatches,
}) {
  final LocalSeries? manual = series
      .where((LocalSeries s) => manualMatches[s.id] == animeId)
      .firstOrNull;
  if (manual != null) return manual.episodes;
  final List<LocalSeries> autoMatched = series
      .where(
        (LocalSeries s) =>
            animeTitleMatchConfidence(s.title, anime) >=
            animeMatchConfidenceThreshold,
      )
      .toList();
  return autoMatched.length == 1
      ? autoMatched.single.episodes
      : <LocalEpisode>[];
}
