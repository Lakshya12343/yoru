// SPDX-License-Identifier: GPL-3.0-only

import 'local_library.dart';

/// Human readable episode name for the player. Never a raw file name.
class EpisodeLabel {
  const EpisodeLabel({required this.series, this.episode, this.season});

  final String series;
  final int? episode;
  final int? season;

  String get title {
    final String value = <String>[
      if (series.isNotEmpty) series,
      if (episode != null) 'Episode $episode',
    ].join(' · ');
    return value.isEmpty ? 'Video' : value;
  }
}

EpisodeLabel episodeLabel(String path, {LocalEpisode? episode}) {
  String series;
  int? number;
  int? season;
  if (episode != null) {
    series = episode.seriesTitle;
    number = episode.episodeNumber;
    season = episode.seasonNumber;
  } else {
    // Drop the hash prefix added when a library file is copied for playback.
    final String name = path
        .split('/')
        .last
        .replaceFirst(RegExp(r'^[0-9a-f]{24}_'), '')
        .replaceAll('_', ' ');
    final ParsedEpisodeName parsed = parseEpisodeFilename(name);
    series = parsed.seriesTitle;
    number = parsed.episodeNumber;
    season = parsed.seasonNumber;
  }
  // Files named only "03.mkv" have a number and no series.
  if (RegExp(r'^\d+$').hasMatch(series)) {
    number ??= int.tryParse(series);
    series = '';
  }
  return EpisodeLabel(series: series, episode: number, season: season);
}
