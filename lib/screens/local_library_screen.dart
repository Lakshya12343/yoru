// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/cover_store.dart';
import '../data/anime_library_store.dart';
import '../data/local_library.dart';
import '../data/local_library_scanner.dart';
import '../data/settings_controller.dart';
import '../data/yoru_audio_handler.dart';
import '../data/anilist_client.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_components.dart';
import '../widgets/miuix_motion.dart' show MiuixPressFeedbackMode;
import '../widgets/miuix_top_app_bar.dart';
import 'cover_crop_screen.dart';
import 'local_player_screen.dart';
import 'anilist_screens.dart';

class LocalLibraryScreen extends StatefulWidget {
  const LocalLibraryScreen({
    super.key,
    required this.settings,
    this.audioHandler,
    this.aniListClient,
    this.managementOnly = false,
  });

  final SettingsController settings;
  final YoruAudioHandler? audioHandler;
  final AniListClient? aniListClient;
  final bool managementOnly;

  @override
  State<LocalLibraryScreen> createState() => _LocalLibraryScreenState();
}

class _LocalLibraryScreenState extends State<LocalLibraryScreen> {
  final LocalLibraryStore _store = LocalLibraryStore();
  final LocalLibraryScanner _scanner = LocalLibraryScanner();
  final CoverStore _covers = const CoverStore();
  final AnimeLibraryStore _animeStore = AnimeLibraryStore();
  List<String> _folders = <String>[];
  List<LocalEpisode> _episodes = <LocalEpisode>[];
  Map<String, File?> _coverFiles = <String, File?>{};
  Map<String, File?> _bannerFiles = <String, File?>{};
  Map<String, int> _manualMatches = <String, int>{};
  List<AnimeLibraryRecord> _trackedEntries = <AnimeLibraryRecord>[];
  String? _selectedSeriesId;
  bool _loading = true;

  List<LocalSeries> get _series => groupLocalEpisodes(_episodes);
  LocalSeries? get _selectedSeries {
    for (final LocalSeries item in _series) {
      if (item.id == _selectedSeriesId) return item;
    }
    return null;
  }

  AndroidOptions get _persistentFolderAccess => const FilePickerAndroidOptions(
    safOptions: AndroidSAFOptions(
      grant: AndroidSAFGrant.lifetime,
      accessMode: AndroidSAFAccessMode.readOnly,
      persistGrant: true,
      copyToCache: false,
    ),
  );

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    final List<String> folders = await _store.loadFolders();
    final List<LocalEpisode> episodes = await _store.loadEpisodes();
    final Map<String, int> manualMatches = await _animeStore
        .loadManualMatches();
    final List<AnimeLibraryRecord> trackedEntries = await _animeStore
        .loadEntries();
    final List<LocalSeries> series = groupLocalEpisodes(episodes);
    final Map<String, File?> covers = <String, File?>{};
    final Map<String, File?> banners = <String, File?>{};
    for (final LocalSeries item in series) {
      covers[item.id] = await _covers.load(item.id, CoverAssetKind.cover);
      banners[item.id] = await _covers.load(item.id, CoverAssetKind.banner);
    }
    if (!mounted) return;
    setState(() {
      _folders = folders;
      _episodes = episodes;
      _coverFiles = covers;
      _bannerFiles = banners;
      _manualMatches = manualMatches;
      _trackedEntries = trackedEntries;
      _loading = false;
      if (_selectedSeriesId != null &&
          !series.any((LocalSeries item) => item.id == _selectedSeriesId)) {
        _selectedSeriesId = null;
      }
    });
  }

  Future<void> _fixLocalMatch(LocalSeries series) async {
    final AniListClient client = widget.aniListClient ?? AniListClient();
    try {
      final AniListPage page = await client.search(title: series.title);
      if (!mounted) return;
      final AniListAnime? selected = await showDialog<AniListAnime>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text('Fix match · ${series.title}'),
          content: SizedBox(
            width: 420,
            child: page.items.isEmpty
                ? const Text('No AniList results were found for this title.')
                : ListView(
                    shrinkWrap: true,
                    children: page.items
                        .map(
                          (AniListAnime anime) => ListTile(
                            title: Text(anime.title),
                            subtitle: Text(
                              '${anime.format} · ${anime.seasonYear ?? 'Year unknown'}',
                            ),
                            onTap: () => Navigator.pop(dialogContext, anime),
                          ),
                        )
                        .toList(),
                  ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (selected == null) return;
      await _animeStore.setManualMatch(series.id, selected.id);
      if (mounted) {
        setState(() => _manualMatches[series.id] = selected.id);
      }
    } catch (error) {
      _showMessage('Could not find a match: $error');
    }
  }

  String _seriesSubtitle(LocalSeries series) {
    final int? animeId = _manualMatches[series.id];
    final AnimeLibraryRecord? tracked = animeId == null
        ? null
        : _trackedEntries
              .where((AnimeLibraryRecord entry) => entry.animeId == animeId)
              .firstOrNull;
    final String count =
        '${series.episodes.length} episode${series.episodes.length == 1 ? '' : 's'}';
    if (animeId == null) return '$count · Unmatched';
    return tracked == null
        ? '$count · Matched AniList #$animeId'
        : '$count · ${tracked.category} · AniList #$animeId';
  }

  Future<void> _pickAndScanFolder() async {
    try {
      final Uri? uri = await FilePicker.pickDirectory(
        dialogTitle: 'Choose an anime folder',
        androidOptions: _persistentFolderAccess,
      );
      if (uri != null) await _scanFolder(uri.toString());
    } catch (error) {
      _showMessage('Could not open that folder: $error');
    }
  }

  Future<void> _scanFolder(String uri, {bool showResult = true}) async {
    if (mounted) setState(() => _loading = true);
    try {
      final List<LocalEpisode> found = await _scanner.scan(Uri.parse(uri));
      await _store.saveFolderScan(uri, found);
      await _loadLibrary();
      if (showResult) {
        _showMessage(
          'Found ${found.length} video${found.length == 1 ? '' : 's'}',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _loading = false);
      _showMessage('Could not scan this folder: $error');
    }
  }

  Future<void> _rescanFolders() async {
    if (_folders.isEmpty) return _pickAndScanFolder();
    setState(() => _loading = true);
    try {
      for (final String folder in _folders) {
        final List<LocalEpisode> found = await _scanner.scan(Uri.parse(folder));
        await _store.saveFolderScan(folder, found);
      }
      await _loadLibrary();
      _showMessage('Library scan complete');
    } catch (error) {
      if (mounted) setState(() => _loading = false);
      _showMessage('Could not rescan a folder: $error');
    }
  }

  Future<void> _removeFolder(String folder) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Remove library folder?'),
        content: const Text(
          'Videos from this folder will be removed from the library. Playback history is kept.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.removeFolder(folder);
    try {
      await _scanner.releaseTree(folder);
    } on PlatformException {
      // The picker grant may already have been released by Android.
    }
    await _loadLibrary();
  }

  Future<void> _playEpisode(LocalEpisode episode, LocalSeries series) async {
    final YoruAudioHandler? handler = widget.audioHandler;
    if (handler == null) return;
    try {
      final String videoPath = await _scanner.materialize(
        episode.sourceUri,
        episode.name,
      );
      final List<String> subtitles = <String>[];
      for (final String uri in episode.subtitleUris) {
        subtitles.add(
          await _scanner.materialize(uri, Uri.parse(uri).pathSegments.last),
        );
      }
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MiuixSubpageRoute<void>(
          builder: (BuildContext context) => LocalPlayerScreen(
            path: videoPath,
            settings: widget.settings,
            audioHandler: handler,
            externalSubtitlePaths: subtitles,
            localSeriesEpisodes: series.episodes,
            localSourceUri: episode.sourceUri,
          ),
        ),
      );
    } catch (error) {
      _showMessage('Could not open ${episode.name}: $error');
    }
  }

  Future<void> _pickSingleImage(String seriesId, bool banner) async {
    final List<PlatformFile> picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['jpg', 'jpeg', 'png', 'webp'],
    );
    if (picked.isEmpty || picked.single.path == null) return;
    if (!mounted) return;
    final Uint8List? cropped = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(
        fullscreenDialog: true,
        builder: (_) =>
            CoverCropScreen(image: File(picked.single.path!), banner: banner),
      ),
    );
    if (!mounted || cropped == null) return;
    await _covers.saveBytes(
      seriesId,
      banner ? CoverAssetKind.banner : CoverAssetKind.cover,
      cropped,
    );
    await _loadLibrary();
  }

  Future<void> _resetImage(String seriesId, bool banner) async {
    await _covers.reset(
      seriesId,
      banner ? CoverAssetKind.banner : CoverAssetKind.cover,
    );
    await _loadLibrary();
  }

  Future<void> _bulkImport() async {
    Uri? selectedRoot;
    try {
      selectedRoot = await FilePicker.pickDirectory(
        dialogTitle: 'Choose a folder with covers and banners',
        androidOptions: _persistentFolderAccess,
      );
      if (selectedRoot == null) return;
      final List<LibraryDocument> documents = await _scanner.listTree(
        selectedRoot,
      );
      final List<CoverCandidate> candidates = matchBulkCoverFiles(
        documents: documents,
        series: _series,
      );
      if (candidates.isEmpty) {
        _showMessage('No image filenames matched a series in your library');
        return;
      }
      await _previewBulkImport(candidates);
    } catch (error) {
      _showMessage('Could not import images: $error');
    } finally {
      if (selectedRoot != null) {
        try {
          await _scanner.releaseTree(selectedRoot.toString());
        } on PlatformException {
          // The picker grant may already have been released by Android.
        }
      }
    }
  }

  Future<void> _previewBulkImport(List<CoverCandidate> candidates) async {
    final Set<String> selected = candidates.map(_candidateKey).toSet();
    final bool? apply = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialog) => AlertDialog(
          title: Text('Preview ${candidates.length} image matches'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: candidates.map((CoverCandidate item) {
                final String key = _candidateKey(item);
                return CheckboxListTile(
                  value: selected.contains(key),
                  onChanged: (bool? value) => setDialog(() {
                    if (value == true) {
                      selected.add(key);
                    } else {
                      selected.remove(key);
                    }
                  }),
                  title: Text(item.seriesTitle),
                  subtitle: Text('${item.kind.name} ← ${item.assetName}'),
                );
              }).toList(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text('Apply ${selected.length}'),
            ),
          ],
        ),
      ),
    );
    if (apply != true) return;
    try {
      for (final CoverCandidate item in candidates.where(
        (CoverCandidate item) => selected.contains(_candidateKey(item)),
      )) {
        final String path = await _scanner.materialize(
          item.assetUri,
          item.assetName,
        );
        await _covers.copyFromFile(item.seriesId, item.kind, File(path));
      }
      await _loadLibrary();
      _showMessage(
        'Applied ${selected.length} image${selected.length == 1 ? '' : 's'}',
      );
    } catch (error) {
      _showMessage('Could not apply all images: $error');
    }
  }

  String _candidateKey(CoverCandidate item) =>
      '${item.seriesId}:${item.kind.name}';

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final LocalSeries? selected = _selectedSeries;
    return MiuixScaffold(
      title: widget.managementOnly
          ? 'Local library'
          : selected?.title ?? 'Library',
      pinned: true,
      bodyBuilder:
          (BuildContext context, ScrollController controller, double topInset) {
            if (_loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (widget.managementOnly) {
              return _buildLibraryManagement(controller, topInset);
            }
            if (selected != null) {
              return _buildSeriesDetail(selected, controller, topInset);
            }
            return _buildLibraryList(controller, topInset);
          },
    );
  }

  Widget _buildLibraryList(ScrollController controller, double topInset) {
    final List<LocalSeries> series = _series;
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(12, topInset + 12, 12, 32),
      children: <Widget>[
        AniListLibrarySection(
          settings: widget.settings,
          client: widget.aniListClient,
          onLocalMatchesChanged: _loadLibrary,
        ),
        if (series.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 64),
            child: Text(
              'No local episodes yet. Add a folder in Settings to scan your videos.',
              textAlign: TextAlign.center,
            ),
          )
        else ...<Widget>[
          const SizedBox(height: 16),
          for (final LocalSeries item in series)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MiuixCard(
                margin: EdgeInsets.zero,
                insideMargin: const EdgeInsets.all(4),
                onTap: () => setState(() => _selectedSeriesId = item.id),
                pressFeedback: MiuixPressFeedbackMode.indicationOnly,
                child: ListTile(
                  leading: _coverFiles[item.id] != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _coverFiles[item.id]!,
                            width: 48,
                            height: 68,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(Icons.movie_outlined, size: 40),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(_seriesSubtitle(item)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextButton(
                        onPressed: () => _fixLocalMatch(item),
                        child: const Text('Fix match'),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildLibraryManagement(
    ScrollController controller,
    double topInset,
  ) => ListView(
    controller: controller,
    padding: EdgeInsets.fromLTRB(12, topInset + 12, 12, 32),
    children: <Widget>[
      FilledButton.icon(
        onPressed: _pickAndScanFolder,
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('Add folder'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: _rescanFolders,
        icon: const Icon(Icons.refresh),
        label: const Text('Rescan'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: _series.isEmpty ? null : _bulkImport,
        icon: const Icon(Icons.image_search_outlined),
        label: const Text('Import covers'),
      ),
      const SizedBox(height: 16),
      const MiuixSmallTitle('Folders'),
      if (_folders.isEmpty)
        const MiuixCard(
          insideMargin: EdgeInsets.all(16),
          child: Text('No folders added. Choose Add folder to scan videos.'),
        )
      else
        for (final String folder in _folders)
          MiuixCard(
            margin: const EdgeInsets.only(bottom: 8),
            insideMargin: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            child: ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(
                Uri.tryParse(folder)?.pathSegments.lastOrNull ?? folder,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: const Text('Folder access is saved on this device'),
              trailing: IconButton(
                tooltip: 'Remove folder',
                onPressed: () => _removeFolder(folder),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
    ],
  );

  Widget _buildSeriesDetail(
    LocalSeries item,
    ScrollController controller,
    double topInset,
  ) => ListView(
    controller: controller,
    padding: EdgeInsets.fromLTRB(12, topInset + 12, 12, 32),
    children: <Widget>[
      Row(
        children: <Widget>[
          IconButton(
            tooltip: 'All series',
            onPressed: () => setState(() => _selectedSeriesId = null),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              item.title,
              style: YoruTheme.textStylesOf(context).headline1,
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (String value) {
              if (value == 'cover') _pickSingleImage(item.id, false);
              if (value == 'banner') _pickSingleImage(item.id, true);
              if (value == 'resetCover') _resetImage(item.id, false);
              if (value == 'resetBanner') _resetImage(item.id, true);
            },
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem(value: 'cover', child: Text('Change cover')),
              PopupMenuItem(value: 'banner', child: Text('Change banner')),
              PopupMenuItem(value: 'resetCover', child: Text('Reset cover')),
              PopupMenuItem(value: 'resetBanner', child: Text('Reset banner')),
            ],
          ),
        ],
      ),
      if (_bannerFiles[item.id] != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.file(
            _bannerFiles[item.id]!,
            height: 160,
            fit: BoxFit.cover,
          ),
        ),
      const SizedBox(height: 8),
      Text('${item.episodes.length} local episodes'),
      const SizedBox(height: 8),
      for (final LocalEpisode episode in item.episodes)
        MiuixCard(
          margin: const EdgeInsets.only(bottom: 6),
          insideMargin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: ListTile(
            leading: const Icon(Icons.play_circle_outline),
            title: Text(
              episode.episodeNumber == null
                  ? episode.name
                  : 'Episode ${episode.episodeNumber}${episode.name.contains(episode.episodeNumber.toString()) ? '' : ' · ${episode.name}'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: episode.subtitleUris.isEmpty
                ? null
                : Text(
                    '${episode.subtitleUris.length} sidecar subtitle${episode.subtitleUris.length == 1 ? '' : 's'}',
                  ),
            trailing: widget.audioHandler == null
                ? null
                : const Icon(Icons.play_arrow),
            onTap: widget.audioHandler == null
                ? null
                : () => _playEpisode(episode, item),
          ),
        ),
    ],
  );
}
