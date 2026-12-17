// SPDX-License-Identifier: GPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../data/anilist_client.dart';
import '../data/anime_library_store.dart';
import '../data/local_library.dart';
import '../data/settings_controller.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/anime_swipe_deck.dart';
import '../widgets/miuix_components.dart';
import '../widgets/miuix_motion.dart' show MiuixPressFeedbackMode;
import '../widgets/miuix_top_app_bar.dart';
import 'anilist_screens.dart';

/// Anime hidden by a left swipe. Held in memory only, so a restart clears it.
final Set<int> sessionSkippedAnime = <int>{};

class _Album {
  const _Album(this.name, this.entries);
  final String name;
  final List<AnimeLibraryRecord> entries;
}

class AniListLibrarySection extends StatefulWidget {
  const AniListLibrarySection({
    super.key,
    required this.settings,
    this.client,
    this.onLocalMatchesChanged,
    required this.locals,
  });
  final SettingsController settings;
  final AniListClient? client;
  final VoidCallback? onLocalMatchesChanged;

  /// Content of the Locals tab.
  final Widget locals;

  @override
  State<AniListLibrarySection> createState() => _AniListLibrarySectionState();
}

class _AniListLibrarySectionState extends State<AniListLibrarySection> {
  late final AniListClient _client = widget.client ?? AniListClient();
  final AnimeLibraryStore _store = AnimeLibraryStore();
  final LocalLibraryStore _localStore = LocalLibraryStore();
  List<AnimeLibraryRecord> _entries = <AnimeLibraryRecord>[];
  List<LocalSeries> _series = <LocalSeries>[];
  final Map<int, AniListAnime> _anime = <int, AniListAnime>{};
  bool _loading = true;
  bool _matching = false;
  bool _showLocals = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final List<LocalEpisode> episodes = await _localStore.loadEpisodes();
    final List<AnimeLibraryRecord> entries = await _store.loadEntries();
    if (!mounted) return;
    setState(() {
      _series = groupLocalEpisodes(episodes);
      _entries = entries;
    });
    for (final AnimeLibraryRecord entry in entries) {
      if (_anime.containsKey(entry.animeId)) continue;
      try {
        final AniListAnime anime = await _client.anime(entry.animeId);
        if (!mounted) return;
        setState(() => _anime[entry.animeId] = anime);
      } on Object {
        // Without details the anime is listed under Others.
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  List<String> _genresOf(AnimeLibraryRecord entry) =>
      entry.genres?.isNotEmpty == true
      ? entry.genres!
      : _anime[entry.animeId]?.genres ?? const <String>[];

  List<_Album> _albums() {
    // Finished anime leave every album except Favourites.
    final List<AnimeLibraryRecord> open = _entries
        .where(
          (AnimeLibraryRecord e) =>
              !sessionSkippedAnime.contains(e.animeId) &&
              e.category != 'Completed',
        )
        .toList();
    final Set<String> genres = <String>{
      for (final AnimeLibraryRecord entry in open) ..._genresOf(entry),
    };
    final List<AnimeLibraryRecord> others = open
        .where((AnimeLibraryRecord e) => _genresOf(e).isEmpty)
        .toList();
    return <_Album>[
      _Album(
        'Favourites',
        _entries
            .where(
              (AnimeLibraryRecord e) =>
                  e.favourite && !sessionSkippedAnime.contains(e.animeId),
            )
            .toList(),
      ),
      _Album(
        'My Picks',
        open.where((AnimeLibraryRecord e) => e.pick).toList(),
      ),
      for (final String genre in genres.toList()..sort())
        _Album(
          genre,
          open
              .where((AnimeLibraryRecord e) => _genresOf(e).contains(genre))
              .toList(),
        ),
      // Saved anime without a genre would otherwise be unreachable.
      if (others.isNotEmpty) _Album('Others', others),
    ];
  }

  Future<void> _openAlbum(_Album album) async {
    await Navigator.of(context).push<void>(
      MiuixSubpageRoute<void>(
        builder: (BuildContext context) => _AlbumDeckScreen(
          title: album.name,
          entries: album.entries,
          settings: widget.settings,
          client: _client,
          store: _store,
        ),
      ),
    );
    await _refresh();
  }

  Future<void> _createCategory() async {
    final TextEditingController controller = TextEditingController();
    final String? value = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('New library category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Category name'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.isEmpty) return;
    final List<String> categories = <String>[
      ...widget.settings.library.customCategories,
      value,
    ];
    await widget.settings.updateLibrary(
      (LibrarySettings current) =>
          current.copyWith(customCategories: categories),
    );
  }

  Future<void> _autoMatch() async {
    setState(() => _matching = true);
    final Map<String, int> matches = await _store.loadManualMatches();
    int matched = 0;
    for (final LocalSeries series in _series) {
      if (matches.containsKey(series.id)) continue;
      try {
        final AniListPage page = await _client.search(title: series.title);
        final AniListAnime? candidate = confidentAnimeMatch(
          series.title,
          page.items,
        );
        if (candidate != null) {
          await _store.setManualMatch(series.id, candidate.id);
          matched++;
        }
      } on Object {
        // Leave this series unmatched; the user can resolve it explicitly.
      }
    }
    await _refresh();
    widget.onLocalMatchesChanged?.call();
    if (mounted) {
      setState(() => _matching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Matched $matched high-confidence series.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: <Widget>[
                      _tab('Albums', false),
                      _tab('Locals', true),
                    ],
                  ),
                ),
              ),
            ),
            if (_showLocals)
            TextButton.icon(
              onPressed: _series.isEmpty || _matching ? null : _autoMatch,
              icon: _matching
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: const Text('Auto-match'),
            ),
            if (!_showLocals)
              IconButton(
              tooltip: 'Add category',
              onPressed: _createCategory,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (_loading) const LinearProgressIndicator(),
        _tabContent(),
      ],
    );
  }

  /// Slides and fades between the tabs, in the direction of the tapped tab.
  Widget _tabContent() {
    final Duration duration = YoruTheme.of(context).animationsEnabled
        ? const Duration(milliseconds: 300)
        : Duration.zero;
    final Key current = ValueKey<bool>(_showLocals);
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: Curves.easeInOut,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> animation) {
            // Locals lives to the right of Albums, coming and going.
            final double side = child.key == const ValueKey<bool>(true)
                ? 1
                : -1;
            return SlideTransition(
              position: Tween<Offset>(
                begin: Offset(side * .25, 0),
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          layoutBuilder: (Widget? child, List<Widget> previous) => Stack(
            alignment: Alignment.topCenter,
            children: <Widget>[...previous, ?child],
          ),
          child: SizedBox(
            key: current,
            width: double.infinity,
            child: _showLocals ? widget.locals : _albumGrid(),
          ),
        ),
      ),
    );
  }

  Widget _albumGrid() {
    final List<_Album> albums = _albums();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Two columns upright, more when the screen is wider.
        final int columns = (constraints.maxWidth / 300).ceil().clamp(2, 6);
        final double width =
            (constraints.maxWidth - 10 * (columns - 1)) / columns - .01;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (final _Album album in albums)
              SizedBox(
                width: width,
                height: width,
                child: _AlbumTile(
                  album: album,
                  cover: album.entries.isEmpty
                      ? ''
                      : _anime[album.entries.first.animeId]?.coverImage ?? '',
                  onTap: () => _openAlbum(album),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _tab(String label, bool locals) {
    final bool selected = _showLocals == locals;
    final Color accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: () => setState(() => _showLocals = locals),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: selected ? accent : Colors.transparent,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? accent : Theme.of(context).hintColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlbumTile extends StatelessWidget {
  const _AlbumTile({
    required this.album,
    required this.cover,
    required this.onTap,
  });
  final _Album album;
  final String cover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MiuixCard(
    margin: EdgeInsets.zero,
    insideMargin: EdgeInsets.zero,
    onTap: onTap,
    pressFeedback: MiuixPressFeedbackMode.indicationOnly,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(YoruTheme.of(context).cornerRadius),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DeckCover(url: cover),
          const DeckScrim(),
          Positioned(
            left: 12,
            right: 12,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  album.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${album.entries.length} anime',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AlbumDeckScreen extends StatefulWidget {
  const _AlbumDeckScreen({
    required this.title,
    required this.entries,
    required this.settings,
    required this.client,
    required this.store,
  });
  final String title;
  final List<AnimeLibraryRecord> entries;
  final SettingsController settings;
  final AniListClient client;
  final AnimeLibraryStore store;

  @override
  State<_AlbumDeckScreen> createState() => _AlbumDeckScreenState();
}

class _AlbumDeckScreenState extends State<_AlbumDeckScreen> {
  // Saves run in swipe order, so a quick Undo cannot be overtaken.
  Future<void> _saves = Future<void>.value();

  void _save(int animeId, String category) {
    _saves = _saves.then(
      (_) => widget.store.setCategory(animeId, category),
    );
  }

  Future<void> _openDetails(AnimeLibraryRecord entry) async {
    await _saves;
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MiuixSubpageRoute<void>(
        builder: (BuildContext context) => AniListDetailScreen(
          animeId: entry.animeId,
          settings: widget.settings,
          client: widget.client,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: widget.title,
    pinned: true,
    navigationIcon: IconButton(
      tooltip: 'Back',
      onPressed: () async {
        await _saves;
        if (context.mounted) Navigator.of(context).pop();
      },
      icon: const Icon(Icons.arrow_back),
    ),
    bodyBuilder:
        (BuildContext context, ScrollController controller, double topInset) =>
            Padding(
              padding: EdgeInsets.only(
                top: topInset,
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              child: AnimeSwipeDeck(
                entries: widget.entries,
                client: widget.client,
                onTap: _openDetails,
                onSkip: (AnimeLibraryRecord entry) =>
                    sessionSkippedAnime.add(entry.animeId),
                onComplete: (AnimeLibraryRecord entry) =>
                    _save(entry.animeId, 'Completed'),
                onUndo: (AnimeLibraryRecord entry, bool completed) {
                  if (completed) {
                    _save(entry.animeId, entry.category);
                  } else {
                    sessionSkippedAnime.remove(entry.animeId);
                  }
                },
              ),
            ),
  );
}
