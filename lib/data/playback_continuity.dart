// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'local_library.dart';

class EpisodeMarkers {
  const EpisodeMarkers({
    this.introStart = Duration.zero,
    this.introEnd = Duration.zero,
    this.outroStart = Duration.zero,
    this.outroEnd = Duration.zero,
  });

  final Duration introStart;
  final Duration introEnd;
  final Duration outroStart;
  final Duration outroEnd;

  Map<String, Object> toJson() => <String, Object>{
    'introStart': introStart.inMilliseconds,
    'introEnd': introEnd.inMilliseconds,
    'outroStart': outroStart.inMilliseconds,
    'outroEnd': outroEnd.inMilliseconds,
  };

  factory EpisodeMarkers.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const EpisodeMarkers();
    Duration read(String key) => Duration(
      milliseconds:
          ((json[key] as num?)?.toInt().clamp(0, 24 * 60 * 60 * 1000) ?? 0)
              .toInt(),
    );
    return EpisodeMarkers(
      introStart: read('introStart'),
      introEnd: read('introEnd'),
      outroStart: read('outroStart'),
      outroEnd: read('outroEnd'),
    );
  }
}

class PlaybackContinuityStore {
  const PlaybackContinuityStore();

  String _key(String kind, String path) =>
      'yoru_${kind}_${base64Url.encode(utf8.encode(path))}';

  Future<Duration> loadPosition(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return Duration(milliseconds: prefs.getInt(_key('position', path)) ?? 0);
  }

  Future<void> savePosition(String path, Duration position) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key('position', path), position.inMilliseconds);
  }

  Future<void> clearPosition(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key('position', path));
  }

  Future<void> setWatched(String path, bool watched) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key('watched', path), watched);
  }

  Future<void> setEpisodeWatched(
    String path,
    bool watched, {
    String? sourceUri,
  }) async {
    await setWatched(path, watched);
    if (sourceUri != null && sourceUri != path) {
      await setWatched(sourceUri, watched);
    }
  }

  Future<bool> isWatched(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key('watched', path)) ?? false;
  }

  String _seriesKey(String path) {
    final Directory directory = File(path).parent;
    return _key('markers', directory.path);
  }

  Future<EpisodeMarkers> loadMarkers(String path) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? value = prefs.getString(_seriesKey(path));
    if (value == null) return const EpisodeMarkers();
    try {
      return EpisodeMarkers.fromJson(jsonDecode(value) as Map<String, dynamic>);
    } on FormatException {
      return const EpisodeMarkers();
    }
  }

  Future<void> saveMarkers(String path, EpisodeMarkers markers) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seriesKey(path), jsonEncode(markers.toJson()));
  }
}

bool reachedWatchedThreshold({
  required Duration position,
  required Duration duration,
  required int thresholdPercent,
}) =>
    duration > Duration.zero &&
    position.inMilliseconds * 100 >=
        duration.inMilliseconds * thresholdPercent.clamp(1, 100);

Duration? introSkipTarget({
  required Duration position,
  required EpisodeMarkers markers,
  required int defaultSkipSeconds,
}) {
  if (markers.introEnd > markers.introStart) {
    return position >= markers.introStart && position <= markers.introEnd
        ? markers.introEnd
        : null;
  }
  final Duration end = Duration(seconds: defaultSkipSeconds);
  return position <= const Duration(seconds: 30) ? end : null;
}

/// True only inside an intro the user has marked, never a guessed one.
bool inKnownIntro({
  required Duration position,
  required EpisodeMarkers markers,
}) =>
    markers.introEnd > markers.introStart &&
    position >= markers.introStart &&
    position < markers.introEnd;

Duration? outroSkipTarget({
  required Duration position,
  required Duration duration,
  required EpisodeMarkers markers,
}) =>
    markers.outroEnd > markers.outroStart &&
        position >= markers.outroStart &&
        position <= markers.outroEnd
    ? duration
    : null;

Future<List<String>> findSiblingEpisodes(String path) async {
  const Set<String> extensions = <String>{'.mkv', '.mp4'};
  final Directory directory = File(path).parent;
  if (!await directory.exists()) return <String>[path];
  final List<String> files = <String>[];
  await for (final FileSystemEntity entry in directory.list()) {
    final int dot = entry.path.lastIndexOf('.');
    final String extension = dot < 0
        ? ''
        : entry.path.substring(dot).toLowerCase();
    if (entry is File && extensions.contains(extension)) {
      files.add(entry.path);
    }
  }
  if (!files.contains(path)) files.add(path);
  final ParsedEpisodeName current = parseEpisodeFilename(path);
  if (current.episodeNumber == null || current.seriesTitle.isEmpty) {
    return <String>[path];
  }
  final String title = normalizeLibraryTitle(current.seriesTitle);
  final List<String> sameSeries = files.where((String candidate) {
    final ParsedEpisodeName parsed = parseEpisodeFilename(candidate);
    return parsed.episodeNumber != null &&
        normalizeLibraryTitle(parsed.seriesTitle) == title &&
        parsed.seasonNumber == current.seasonNumber;
  }).toList();
  sameSeries.sort((String left, String right) {
    final ParsedEpisodeName a = parseEpisodeFilename(left);
    final ParsedEpisodeName b = parseEpisodeFilename(right);
    final int episode = a.episodeNumber!.compareTo(b.episodeNumber!);
    return episode != 0 ? episode : _naturalCompare(left, right);
  });
  return sameSeries;
}

int _naturalCompare(String left, String right) {
  final RegExp number = RegExp(r'\d+');
  final List<String> a = left.toLowerCase().split(number);
  final List<String> b = right.toLowerCase().split(number);
  final List<RegExpMatch> an = number.allMatches(left).toList();
  final List<RegExpMatch> bn = number.allMatches(right).toList();
  final int count = a.length < b.length ? a.length : b.length;
  for (int i = 0; i < count; i++) {
    final int textOrder = a[i].compareTo(b[i]);
    if (textOrder != 0) return textOrder;
    if (i < an.length && i < bn.length) {
      final int numberOrder = int.parse(
        an[i].group(0)!,
      ).compareTo(int.parse(bn[i].group(0)!));
      if (numberOrder != 0) return numberOrder;
    }
  }
  return left.compareTo(right);
}
