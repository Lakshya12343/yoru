// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ParsedEpisodeName {
  const ParsedEpisodeName({
    required this.seriesTitle,
    required this.episodeNumber,
    required this.seasonNumber,
  });

  final String seriesTitle;
  final int? episodeNumber;
  final int? seasonNumber;
}

ParsedEpisodeName parseEpisodeFilename(String filename) {
  String stem = filename.split('/').last;
  final int dot = stem.lastIndexOf('.');
  if (dot > 0) stem = stem.substring(0, dot);
  stem = stem
      .replaceFirst(RegExp(r'^\[[^\]]+\]\s*'), '')
      .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
      .replaceAll(
        RegExp(
          r'\((?:\d{3,4}p|x26[45]|h\.?264|h\.?265|hevc|avc|web-?dl|webrip|bluray|aac|flac)[^)]*\)',
          caseSensitive: false,
        ),
        ' ',
      )
      .replaceAll(
        RegExp(r'\b(?:2160|1440|1080|720|480)p\b', caseSensitive: false),
        ' ',
      )
      .replaceAll(
        RegExp(
          r'\b(?:x26[45]|h\.?264|h\.?265|hevc|avc|web-?dl|webrip|bluray|bdrip|aac|flac|10bit)\b',
          caseSensitive: false,
        ),
        ' ',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  final RegExp seasonEpisode = RegExp(
    r'^(.*?)\s*(?:[-._ ]+)?(?:s(\d{1,2})\s*e|season\s*(\d{1,2})\s*episode\s*)(\d{1,3})\b',
    caseSensitive: false,
  );
  final RegExpMatch? seasonMatch = seasonEpisode.firstMatch(stem);
  if (seasonMatch != null) {
    return ParsedEpisodeName(
      seriesTitle: _cleanSeriesTitle(seasonMatch.group(1)!),
      seasonNumber: int.tryParse(seasonMatch.group(2) ?? seasonMatch.group(3)!),
      episodeNumber: int.tryParse(seasonMatch.group(4)!),
    );
  }

  final RegExp wordEpisode = RegExp(
    r'^(.*?)\s*(?:[-._ ]+)?(?:episode|ep)\s*[-._ ]?(\d{1,3})\b',
    caseSensitive: false,
  );
  final RegExpMatch? wordMatch = wordEpisode.firstMatch(stem);
  if (wordMatch != null) {
    return ParsedEpisodeName(
      seriesTitle: _cleanSeriesTitle(wordMatch.group(1)!),
      seasonNumber: null,
      episodeNumber: int.tryParse(wordMatch.group(2)!),
    );
  }

  final RegExp trailingNumber = RegExp(r'^(.*?)(?:\s*[-._]\s*|\s+)(\d{1,3})$');
  final RegExpMatch? numberMatch = trailingNumber.firstMatch(stem);
  if (numberMatch != null) {
    return ParsedEpisodeName(
      seriesTitle: _cleanSeriesTitle(numberMatch.group(1)!),
      seasonNumber: null,
      episodeNumber: int.tryParse(numberMatch.group(2)!),
    );
  }

  return ParsedEpisodeName(
    seriesTitle: _cleanSeriesTitle(stem),
    episodeNumber: null,
    seasonNumber: null,
  );
}

String _cleanSeriesTitle(String value) => value
    .replaceAll(RegExp(r'[_\-.]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String normalizeLibraryTitle(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'\.(?:jpg|jpeg|png|webp)$', caseSensitive: false), '')
    .replaceAll(RegExp(r'[^a-z0-9]+'), '');

class LocalEpisode {
  const LocalEpisode({
    required this.name,
    required this.sourceUri,
    required this.folderUri,
    required this.seriesTitle,
    this.episodeNumber,
    this.seasonNumber,
    this.subtitleUris = const <String>[],
  });

  final String name;
  final String sourceUri;
  final String folderUri;
  final String seriesTitle;
  final int? episodeNumber;
  final int? seasonNumber;
  final List<String> subtitleUris;

  String get seriesId => localSeriesId(seriesTitle, seasonNumber);

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'sourceUri': sourceUri,
    'folderUri': folderUri,
    'seriesTitle': seriesTitle,
    'episodeNumber': episodeNumber,
    'seasonNumber': seasonNumber,
    'subtitleUris': subtitleUris,
  };

  factory LocalEpisode.fromJson(Map<String, dynamic> json) => LocalEpisode(
    name: json['name'] as String,
    sourceUri: json['sourceUri'] as String,
    folderUri: json['folderUri'] as String,
    seriesTitle: json['seriesTitle'] as String,
    episodeNumber: (json['episodeNumber'] as num?)?.toInt(),
    seasonNumber: (json['seasonNumber'] as num?)?.toInt(),
    subtitleUris: (json['subtitleUris'] as List<dynamic>? ?? <dynamic>[])
        .cast<String>(),
  );
}

class LocalSeries {
  const LocalSeries({
    required this.id,
    required this.title,
    required this.episodes,
  });

  final String id;
  final String title;
  final List<LocalEpisode> episodes;
}

String localSeriesId(String title, int? season) =>
    '${normalizeLibraryTitle(title)}_s${season ?? 1}';

List<LocalSeries> groupLocalEpisodes(Iterable<LocalEpisode> episodes) {
  final Map<String, List<LocalEpisode>> groups = <String, List<LocalEpisode>>{};
  for (final LocalEpisode episode in episodes) {
    groups.putIfAbsent(episode.seriesId, () => <LocalEpisode>[]).add(episode);
  }
  final List<LocalSeries> result = groups.entries.map((entry) {
    final List<LocalEpisode> items = entry.value
      ..sort((LocalEpisode a, LocalEpisode b) {
        final int seasonOrder = (a.seasonNumber ?? 1).compareTo(
          b.seasonNumber ?? 1,
        );
        if (seasonOrder != 0) return seasonOrder;
        return (a.episodeNumber ?? 1 << 30).compareTo(
          b.episodeNumber ?? 1 << 30,
        );
      });
    return LocalSeries(
      id: entry.key,
      title: items.first.seriesTitle,
      episodes: List<LocalEpisode>.unmodifiable(items),
    );
  }).toList();
  result.sort(
    (LocalSeries a, LocalSeries b) =>
        a.title.toLowerCase().compareTo(b.title.toLowerCase()),
  );
  return result;
}

LocalEpisode? nextEpisodeInSeries(
  Iterable<LocalEpisode> episodes,
  String currentSourceUri,
) {
  final LocalEpisode? current = episodes
      .where((LocalEpisode episode) => episode.sourceUri == currentSourceUri)
      .firstOrNull;
  if (current == null || current.episodeNumber == null) return null;

  final List<LocalEpisode> ordered =
      episodes
          .where(
            (LocalEpisode episode) =>
                episode.seriesId == current.seriesId &&
                episode.episodeNumber != null,
          )
          .toList()
        ..sort((LocalEpisode a, LocalEpisode b) {
          final int season = (a.seasonNumber ?? 1).compareTo(
            b.seasonNumber ?? 1,
          );
          if (season != 0) return season;
          final int episode = a.episodeNumber!.compareTo(b.episodeNumber!);
          if (episode != 0) return episode;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
  final int index = ordered.indexWhere(
    (LocalEpisode episode) => episode.sourceUri == currentSourceUri,
  );
  return index >= 0 && index + 1 < ordered.length ? ordered[index + 1] : null;
}

class LocalLibraryStore {
  static const String _foldersKey = 'yoru_library_folders_v1';
  static const String _episodesKey = 'yoru_library_episodes_v1';

  Future<List<String>> loadFolders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_foldersKey) ?? <String>[];
  }

  Future<List<LocalEpisode>> loadEpisodes() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? value = prefs.getString(_episodesKey);
    if (value == null) return <LocalEpisode>[];
    try {
      final List<dynamic> rows = jsonDecode(value) as List<dynamic>;
      return rows
          .map(
            (dynamic row) => LocalEpisode.fromJson(row as Map<String, dynamic>),
          )
          .toList();
    } on FormatException {
      return <LocalEpisode>[];
    }
  }

  Future<void> saveFolderScan(String folderUri, List<LocalEpisode> scan) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> folders = prefs.getStringList(_foldersKey) ?? <String>[];
    if (!folders.contains(folderUri)) folders.add(folderUri);
    await prefs.setStringList(_foldersKey, folders);
    final List<LocalEpisode> current = await loadEpisodes();
    final List<LocalEpisode> merged = <LocalEpisode>[
      ...current.where(
        (LocalEpisode episode) => episode.folderUri != folderUri,
      ),
      ...scan,
    ];
    await prefs.setString(
      _episodesKey,
      jsonEncode(merged.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> removeFolder(String folderUri) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> folders = prefs.getStringList(_foldersKey) ?? <String>[];
    folders.remove(folderUri);
    await prefs.setStringList(_foldersKey, folders);
    final List<LocalEpisode> retained = (await loadEpisodes())
        .where((LocalEpisode episode) => episode.folderUri != folderUri)
        .toList();
    await prefs.setString(
      _episodesKey,
      jsonEncode(
        retained.map((LocalEpisode episode) => episode.toJson()).toList(),
      ),
    );
  }
}
