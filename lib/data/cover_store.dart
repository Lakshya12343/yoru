// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_library.dart';
import 'local_library_scanner.dart';

enum CoverAssetKind { cover, banner }

class CoverCandidate {
  const CoverCandidate({
    required this.seriesId,
    required this.seriesTitle,
    required this.kind,
    required this.assetUri,
    required this.assetName,
  });

  final String seriesId;
  final String seriesTitle;
  final CoverAssetKind kind;
  final String assetUri;
  final String assetName;
}

List<CoverCandidate> matchBulkCoverFiles({
  required Iterable<LibraryDocument> documents,
  required Iterable<LocalSeries> series,
}) {
  final Map<String, LocalSeries> byTitle = <String, LocalSeries>{};
  for (final LocalSeries item in series) {
    byTitle.putIfAbsent(normalizeLibraryTitle(item.title), () => item);
  }
  final Set<String> claimed = <String>{};
  final List<CoverCandidate> result = <CoverCandidate>[];
  for (final LibraryDocument document in documents) {
    final String extension = _extension(document.name);
    if (!const <String>{'.jpg', '.jpeg', '.png', '.webp'}.contains(extension)) {
      continue;
    }
    String stem = document.name.substring(
      0,
      document.name.length - extension.length,
    );
    final bool banner = RegExp(
      r'[_ .-]banner$',
      caseSensitive: false,
    ).hasMatch(stem);
    stem = stem.replaceFirst(
      RegExp(r'[_ .-](?:banner|cover|poster)$', caseSensitive: false),
      '',
    );
    final LocalSeries? found = byTitle[normalizeLibraryTitle(stem)];
    if (found == null) continue;
    final CoverAssetKind kind = banner
        ? CoverAssetKind.banner
        : CoverAssetKind.cover;
    final String unique = '${found.id}:${kind.name}';
    if (!claimed.add(unique)) continue;
    result.add(
      CoverCandidate(
        seriesId: found.id,
        seriesTitle: found.title,
        kind: kind,
        assetUri: document.uri,
        assetName: document.name,
      ),
    );
  }
  return result;
}

class CoverStore {
  const CoverStore({Future<Directory> Function()? documentsDirectoryProvider})
    : _documentsDirectoryProvider =
          documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documentsDirectoryProvider;

  String _key(String seriesId, CoverAssetKind kind) =>
      'yoru_cover_${kind.name}_${base64Url.encode(utf8.encode(seriesId))}';

  Future<File?> load(String seriesId, CoverAssetKind kind) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? path = prefs.getString(_key(seriesId, kind));
    if (path == null) return null;
    final File file = File(path);
    return await file.exists() ? file : null;
  }

  Future<File> saveBytes(
    String seriesId,
    CoverAssetKind kind,
    Uint8List bytes, {
    String extension = '.png',
  }) async {
    final Directory appDir = await _documentsDirectoryProvider();
    final Directory mediaDir = Directory('${appDir.path}/yoru_media');
    await mediaDir.create(recursive: true);
    final String id = base64Url
        .encode(utf8.encode(seriesId))
        .replaceAll('=', '');
    final String ext = _safeExtension(extension);
    final File destination = File(
      '${mediaDir.path}/${kind.name}_${id}_${DateTime.now().microsecondsSinceEpoch}$ext',
    );
    await destination.writeAsBytes(bytes, flush: true);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String key = _key(seriesId, kind);
    final String? oldPath = prefs.getString(key);
    if (oldPath != null && oldPath != destination.path) {
      final File old = File(oldPath);
      if (await old.exists()) await old.delete();
    }
    await prefs.setString(key, destination.path);
    return destination;
  }

  Future<File> copyFromFile(
    String seriesId,
    CoverAssetKind kind,
    File source,
  ) async => saveBytes(
    seriesId,
    kind,
    await source.readAsBytes(),
    extension: _extension(source.path),
  );

  Future<void> reset(String seriesId, CoverAssetKind kind) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String key = _key(seriesId, kind);
    final String? path = prefs.getString(key);
    if (path != null) {
      final File file = File(path);
      if (await file.exists()) await file.delete();
    }
    await prefs.remove(key);
  }
}

String _extension(String path) {
  final int dot = path.lastIndexOf('.');
  return dot < 0 ? '' : path.substring(dot).toLowerCase();
}

String _safeExtension(String value) =>
    const <String>{
      '.jpg',
      '.jpeg',
      '.png',
      '.webp',
    }.contains(value.toLowerCase())
    ? value.toLowerCase()
    : '.png';
