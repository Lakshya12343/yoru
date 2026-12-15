// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';

import 'package:flutter/services.dart';

import 'local_library.dart';

class LibraryDocument {
  const LibraryDocument({
    required this.name,
    required this.uri,
    required this.parentUri,
    this.mimeType = '',
    this.size,
  });

  final String name;
  final String uri;
  final String parentUri;
  final String mimeType;
  final int? size;

  factory LibraryDocument.fromMap(Map<dynamic, dynamic> map) => LibraryDocument(
    name: map['name'] as String,
    uri: map['uri'] as String,
    parentUri: map['parentUri'] as String? ?? '',
    mimeType: map['mimeType'] as String? ?? '',
    size: (map['size'] as num?)?.toInt(),
  );
}

class LocalLibraryScanner {
  static const MethodChannel _channel = MethodChannel(
    'com.yoru.app/local_library',
  );

  Future<List<LibraryDocument>> listTree(Uri root) async {
    if (root.scheme == 'file') {
      return _listFileTree(Directory.fromUri(root));
    }
    final List<dynamic> result =
        await _channel.invokeListMethod<dynamic>('scanTree', <String, Object>{
          'treeUri': root.toString(),
        }) ??
        <dynamic>[];
    return result
        .cast<Map<dynamic, dynamic>>()
        .map(LibraryDocument.fromMap)
        .toList();
  }

  Future<List<LibraryDocument>> _listFileTree(Directory root) async {
    final List<LibraryDocument> files = <LibraryDocument>[];
    if (!await root.exists()) return files;
    await for (final FileSystemEntity entry in root.list(recursive: true)) {
      if (entry is File) {
        final Uri uri = Uri.file(entry.path);
        files.add(
          LibraryDocument(
            name: entry.uri.pathSegments.last,
            uri: uri.toString(),
            parentUri: uri.resolve('..').toString(),
            size: await entry.length(),
          ),
        );
      }
    }
    return files;
  }

  Future<String> materialize(String uri, String name) async {
    final Uri parsed = Uri.parse(uri);
    if (parsed.scheme == 'file') return parsed.toFilePath();
    final String? path = await _channel.invokeMethod<String>(
      'materializeUri',
      <String, Object>{'uri': uri, 'name': name},
    );
    if (path == null) {
      throw const FileSystemException('Could not read selected file');
    }
    return path;
  }

  Future<void> releaseTree(String uri) => _channel.invokeMethod<void>(
    'releaseTree',
    <String, Object>{'treeUri': uri},
  );

  Future<List<LocalEpisode>> scan(Uri root) async {
    final List<LibraryDocument> files = await listTree(root);
    const Set<String> videoExtensions = <String>{'.mkv', '.mp4'};
    const Set<String> subtitleExtensions = <String>{'.srt', '.ass'};
    final List<LibraryDocument> videos = files
        .where(
          (LibraryDocument file) =>
              videoExtensions.contains(_extension(file.name)),
        )
        .toList();
    final List<LibraryDocument> subtitles = files
        .where(
          (LibraryDocument file) =>
              subtitleExtensions.contains(_extension(file.name)),
        )
        .toList();

    return videos.map((LibraryDocument video) {
      final ParsedEpisodeName parsed = parseEpisodeFilename(video.name);
      final String videoStem = _stem(video.name).toLowerCase();
      final List<String> sidecars = subtitles
          .where((LibraryDocument subtitle) {
            if (subtitle.parentUri != video.parentUri) return false;
            final String subtitleStem = _stem(subtitle.name).toLowerCase();
            return subtitleStem == videoStem ||
                subtitleStem.startsWith('$videoStem.');
          })
          .map((LibraryDocument subtitle) => subtitle.uri)
          .toList();
      return LocalEpisode(
        name: video.name,
        sourceUri: video.uri,
        folderUri: root.toString(),
        seriesTitle: parsed.seriesTitle,
        episodeNumber: parsed.episodeNumber,
        seasonNumber: parsed.seasonNumber,
        subtitleUris: sidecars,
      );
    }).toList();
  }
}

String _extension(String filename) {
  final int dot = filename.lastIndexOf('.');
  return dot < 0 ? '' : filename.substring(dot).toLowerCase();
}

String _stem(String filename) {
  final int dot = filename.lastIndexOf('.');
  return dot < 0 ? filename : filename.substring(0, dot);
}
