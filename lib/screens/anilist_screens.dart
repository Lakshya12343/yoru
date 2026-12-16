// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/anilist_client.dart';
import '../data/anime_library_store.dart';
import '../data/local_library.dart';
import '../data/playback_continuity.dart';
import '../data/settings_controller.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_components.dart';
import '../widgets/miuix_motion.dart' show MiuixPressFeedbackMode;
import '../widgets/miuix_top_app_bar.dart';

class AniListHomeFeed extends StatefulWidget {
  const AniListHomeFeed({super.key, required this.settings, this.client});
  final SettingsController settings;
  final AniListClient? client;

  @override
  State<AniListHomeFeed> createState() => _AniListHomeFeedState();
}

class _AniListHomeFeedState extends State<AniListHomeFeed> {
  late final AniListClient _client = widget.client ?? AniListClient();
  late Future<Map<String, List<AniListAnime>>> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<Map<String, List<AniListAnime>>> _load() async {
    final List<String> keys = <String>['trending', 'popular', 'airing'];
    final List<List<AniListAnime>> rows = await Future.wait(
      keys.map(_client.fetchHome),
    );
    return Map<String, List<AniListAnime>>.fromIterables(keys, rows);
  }

  void _retry() => setState(() => _data = _load());

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<Map<String, List<AniListAnime>>>(
    future: _data,
    builder:
        (
          BuildContext context,
          AsyncSnapshot<Map<String, List<AniListAnime>>> snapshot,
        ) {
          if (snapshot.hasError) {
            return MiuixCard(
              margin: EdgeInsets.zero,
              insideMargin: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('Could not load anime'),
                  const SizedBox(height: 6),
                  Text(
                    snapshot.error.toString(),
                    style: YoruTheme.textStylesOf(context).body2,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _retry,
                      child: const Text('Retry'),
                    ),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) return const _HomeSkeleton();
          final Map<String, List<AniListAnime>> rows = snapshot.data!;
          final AniListAnime? featured = rows['trending']?.firstOrNull;
          final List<String> order = widget.settings.layout.homeRowOrder;
          final Map<String, String> labels = <String, String>{
            'trending': 'Trending',
            'popular': 'Popular',
            'airing_now': 'Airing now',
          };
          final List<String> visible = order
              .where(
                (String id) =>
                    !widget.settings.layout.hiddenHomeRows.contains(id) &&
                    labels.containsKey(id),
              )
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (featured != null &&
                  !widget.settings.layout.hiddenHomeRows.contains('featured'))
                _FeaturedAnime(
                  anime: featured,
                  settings: widget.settings,
                  client: _client,
                ),
              for (final String id in visible)
                _AnimeRow(
                  title: labels[id]!,
                  items: rows[id == 'airing_now' ? 'airing' : id] ?? const [],
                  settings: widget.settings,
                  client: _client,
                ),
              if (order.contains('continue_watching') &&
                  !widget.settings.layout.hiddenHomeRows.contains(
                    'continue_watching',
                  ))
                _ContinueWatchingRow(
                  settings: widget.settings,
                  client: _client,
                ),
            ],
          );
        },
  );
}

class _ContinueEntry {
  const _ContinueEntry(this.series, this.episode, this.position, this.animeId);
  final LocalSeries series;
  final LocalEpisode episode;
  final Duration position;
  final int animeId;
}

class _ContinueWatchingRow extends StatefulWidget {
  const _ContinueWatchingRow({required this.settings, required this.client});
  final SettingsController settings;
  final AniListClient client;
  @override
  State<_ContinueWatchingRow> createState() => _ContinueWatchingRowState();
}

class _ContinueWatchingRowState extends State<_ContinueWatchingRow> {
  final LocalLibraryStore _local = LocalLibraryStore();
  final AnimeLibraryStore _library = AnimeLibraryStore();
  final PlaybackContinuityStore _continuity = const PlaybackContinuityStore();
  late final Future<List<_ContinueEntry>> _entries = _load();

  Future<List<_ContinueEntry>> _load() async {
    final List<LocalEpisode> episodes = await _local.loadEpisodes();
    final List<LocalSeries> series = groupLocalEpisodes(episodes);
    final Map<String, int> matches = await _library.loadManualMatches();
    final List<_ContinueEntry> results = <_ContinueEntry>[];
    for (final LocalSeries item in series) {
      final int? animeId = matches[item.id];
      if (animeId == null) continue;
      for (final LocalEpisode episode in item.episodes) {
        if (await _continuity.isWatched(episode.sourceUri)) continue;
        final Duration position = await _continuity.loadPosition(
          episode.sourceUri,
        );
        if (position > Duration.zero) {
          results.add(_ContinueEntry(item, episode, position, animeId));
        }
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_ContinueEntry>>(
    future: _entries,
    builder: (BuildContext context, AsyncSnapshot<List<_ContinueEntry>> snapshot) {
      if (!snapshot.hasData || snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final List<_ContinueEntry> entries = snapshot.data!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const MiuixSmallTitle('Continue watching'),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int index) {
                final _ContinueEntry entry = entries[index];
                return SizedBox(
                  width: 250,
                  child: MiuixCard(
                    margin: EdgeInsets.zero,
                    onTap: () => Navigator.of(context).push<void>(
                      MiuixSubpageRoute<void>(
                        builder: (_) => AniListDetailScreen(
                          animeId: entry.animeId,
                          settings: widget.settings,
                          client: widget.client,
                        ),
                      ),
                    ),
                    insideMargin: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          entry.series.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Episode ${entry.episode.episodeNumber ?? '—'} · ${_formatShortDuration(entry.position)}',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );
}

String _formatShortDuration(Duration duration) {
  final int hours = duration.inHours;
  final int minutes = duration.inMinutes.remainder(60);
  final int seconds = duration.inSeconds.remainder(60);
  return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m ${seconds}s';
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();
  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Container(
        height: 180,
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: YoruTheme.colorsOf(context).surfaceContainer,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      for (int i = 0; i < 2; i++) ...<Widget>[
        const MiuixSmallTitle('Loading anime'),
        SizedBox(
          height: 195,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            itemBuilder: (_, _) => Container(
              width: 118,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: YoruTheme.colorsOf(context).surfaceContainer,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _FeaturedAnime extends StatelessWidget {
  const _FeaturedAnime({
    required this.anime,
    required this.settings,
    required this.client,
  });
  final AniListAnime anime;
  final SettingsController settings;
  final AniListClient client;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: SizedBox(
      height: 220,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _AnimeImage(
            url: anime.bannerImage.isEmpty
                ? anime.coverImage
                : anime.bannerImage,
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.transparent,
                  Colors.black.withValues(alpha: .88),
                ],
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  anime.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed: () =>
                      _openAnime(context, anime.id, settings, client),
                  child: const Text('View details'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AnimeRow extends StatelessWidget {
  const _AnimeRow({
    required this.title,
    required this.items,
    required this.settings,
    required this.client,
  });
  final String title;
  final List<AniListAnime> items;
  final SettingsController settings;
  final AniListClient client;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      MiuixSmallTitle(title),
      SizedBox(
        height: 206,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (BuildContext context, int index) {
            final AniListAnime anime = items[index];
            final double width = settings.appearance.posterSize.cardWidth;
            return SizedBox(
              width: width,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openAnime(context, anime.id, settings, client),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: width,
                          child: _AnimeImage(
                            url: anime.coverImage,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      anime.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: YoruTheme.textStylesOf(context).body2,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}

class _AnimeImage extends StatelessWidget {
  const _AnimeImage({required this.url, required this.fit});
  final String url;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return ColoredBox(
        color: YoruTheme.colorsOf(context).surfaceContainerHigh,
        child: const Center(child: Icon(Icons.movie_outlined)),
      );
    }
    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, _, _) => ColoredBox(
        color: YoruTheme.colorsOf(context).surfaceContainerHigh,
        child: const Center(child: Icon(Icons.broken_image_outlined)),
      ),
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : ColoredBox(
              color: YoruTheme.colorsOf(context).surfaceContainer,
              child: const Center(child: CircularProgressIndicator()),
            ),
    );
  }
}

class AniListSearchScreen extends StatefulWidget {
  const AniListSearchScreen({super.key, required this.settings, this.client});
  final SettingsController settings;
  final AniListClient? client;
  @override
  State<AniListSearchScreen> createState() => _AniListSearchScreenState();
}

class _AniListSearchScreenState extends State<AniListSearchScreen> {
  late final AniListClient _client = widget.client ?? AniListClient();
  final TextEditingController _query = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;
  Future<AniListPage>? _results;
  String? _genre;
  String? _season;
  int? _year;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _searchFocus.removeListener(_onSearchFocusChanged);
    _searchFocus.dispose();
    super.dispose();
  }

  void _search() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _error = null;
        _results = _client.search(
          title: _query.text,
          genre: _genre,
          season: _season,
          year: _year,
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: 'Search',
    pinned: true,
    bodyBuilder:
        (BuildContext context, ScrollController controller, double topInset) =>
            ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(12, topInset + 12, 12, 24),
              children: <Widget>[
                AnimatedScale(
                  scale: _searchFocus.hasFocus ? 1.025 : 1,
                  duration: YoruTheme.of(context).animationsEnabled
                      ? const Duration(milliseconds: 300)
                      : Duration.zero,
                  curve: Curves.easeInOut,
                  child: MiuixSearchBar(
                    controller: _query,
                    focusNode: _searchFocus,
                    hint: 'Search anime titles',
                    margin: EdgeInsets.zero,
                    onChanged: (_) => _search(),
                    showClose: _searchFocus.hasFocus,
                    onClose: () {
                      _searchFocus.unfocus();
                      FocusScope.of(context).unfocus();
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    _filterMenu<String>(
                      'Genre',
                      _genre,
                      const <String>[
                        'Action',
                        'Adventure',
                        'Comedy',
                        'Drama',
                        'Fantasy',
                        'Romance',
                        'Sci-Fi',
                      ],
                      (String? value) {
                        _genre = value;
                        _search();
                      },
                    ),
                    _filterMenu<String>(
                      'Season',
                      _season,
                      const <String>['WINTER', 'SPRING', 'SUMMER', 'FALL'],
                      (String? value) {
                        _season = value;
                        _search();
                      },
                    ),
                    _filterMenu<int>(
                      'Year',
                      _year,
                      List<int>.generate(
                        35,
                        (int i) => DateTime.now().year + 1 - i,
                      ),
                      (int? value) {
                        _year = value;
                        _search();
                      },
                    ),
                  ],
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(color: YoruTheme.colorsOf(context).error),
                  ),
                if (_results == null)
                  const Padding(
                    padding: EdgeInsets.all(34),
                    child: Center(
                      child: Text('Search by title or choose filters.'),
                    ),
                  )
                else
                  FutureBuilder<AniListPage>(
                    future: _results,
                    builder:
                        (
                          BuildContext context,
                          AsyncSnapshot<AniListPage> snapshot,
                        ) {
                          if (snapshot.hasError) {
                            return _RetryError(
                              message: snapshot.error.toString(),
                              onRetry: _search,
                            );
                          }
                          if (!snapshot.hasData) return const _SearchSkeleton();
                          if (snapshot.data!.items.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(30),
                              child: Center(child: Text('No anime found.')),
                            );
                          }
                          return Column(
                            children: snapshot.data!.items
                                .map(
                                  (AniListAnime anime) => _SearchResult(
                                    anime: anime,
                                    settings: widget.settings,
                                    client: _client,
                                  ),
                                )
                                .toList(),
                          );
                        },
                  ),
              ],
            ),
  );

  Widget _filterMenu<T>(
    String label,
    T? current,
    List<T> values,
    ValueChanged<T?> onChanged,
  ) => _MiuixFilterChip<T>(
    label: label,
    current: current,
    values: values,
    onChanged: onChanged,
  );
}

class _MiuixFilterChip<T> extends StatefulWidget {
  const _MiuixFilterChip({
    required this.label,
    required this.current,
    required this.values,
    required this.onChanged,
  });
  final String label;
  final T? current;
  final List<T> values;
  final ValueChanged<T?> onChanged;

  @override
  State<_MiuixFilterChip<T>> createState() => _MiuixFilterChipState<T>();
}

class _MiuixFilterChipState<T> extends State<_MiuixFilterChip<T>> {
  final GlobalKey _anchor = GlobalKey();

  Future<void> _open() async {
    final RenderBox? box =
        _anchor.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || widget.values.isEmpty) return;
    final Offset topLeft = box.localToGlobal(Offset.zero);
    final int selected = widget.current == null
        ? 0
        : widget.values.indexOf(widget.current as T) + 1;
    final int? value = await showMiuixPopupMenu(
      context: context,
      anchorRect: topLeft & box.size,
      items: <String>[
        'Any ${widget.label}',
        ...widget.values.map((T item) => '$item'),
      ],
      selectedIndex: selected,
    );
    if (value == null || !mounted) return;
    widget.onChanged(value == 0 ? null : widget.values[value - 1]);
  }

  @override
  Widget build(BuildContext context) => MiuixButton(
    key: _anchor,
    label: widget.current == null
        ? widget.label
        : '${widget.label}: ${widget.current}',
    onPressed: _open,
    primary: widget.current != null,
    minHeight: 38,
    insideMargin: const EdgeInsets.symmetric(horizontal: 14),
  );
}

class _SearchSkeleton extends StatelessWidget {
  const _SearchSkeleton();
  @override
  Widget build(BuildContext context) => Column(
    children: List<Widget>.generate(
      5,
      (int i) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Container(
          height: 82,
          decoration: BoxDecoration(
            color: YoruTheme.colorsOf(context).surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
  );
}

class _RetryError extends StatelessWidget {
  const _RetryError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Text(message),
      TextButton(onPressed: onRetry, child: const Text('Retry')),
    ],
  );
}

class _SearchResult extends StatelessWidget {
  const _SearchResult({
    required this.anime,
    required this.settings,
    required this.client,
  });
  final AniListAnime anime;
  final SettingsController settings;
  final AniListClient client;
  @override
  Widget build(BuildContext context) => MiuixCard(
    margin: const EdgeInsets.only(bottom: 8),
    onTap: () => _openAnime(context, anime.id, settings, client),
    pressFeedback: MiuixPressFeedbackMode.indicationOnly,
    insideMargin: const EdgeInsets.all(8),
    child: Row(
      children: <Widget>[
        SizedBox(
          width: 50,
          height: 68,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _AnimeImage(url: anime.coverImage, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(anime.title, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(
                '${anime.format} · ${anime.seasonYear ?? 'Year unknown'} · ${anime.score == null ? 'No score' : '${anime.score}%'}',
                style: YoruTheme.textStylesOf(context).body2,
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right),
      ],
    ),
  );
}

class AniListLibrarySection extends StatefulWidget {
  const AniListLibrarySection({
    super.key,
    required this.settings,
    this.client,
    this.onLocalMatchesChanged,
  });
  final SettingsController settings;
  final AniListClient? client;
  final VoidCallback? onLocalMatchesChanged;
  @override
  State<AniListLibrarySection> createState() => _AniListLibrarySectionState();
}

class _AniListLibrarySectionState extends State<AniListLibrarySection> {
  late final AniListClient _client = widget.client ?? AniListClient();
  final AnimeLibraryStore _store = AnimeLibraryStore();
  final LocalLibraryStore _localStore = LocalLibraryStore();
  final PlaybackContinuityStore _continuity = const PlaybackContinuityStore();
  List<AnimeLibraryRecord> _entries = <AnimeLibraryRecord>[];
  List<LocalSeries> _series = <LocalSeries>[];
  Map<String, int> _matches = <String, int>{};
  Map<String, int> _watchedCounts = <String, int>{};
  String _category = 'All';
  bool _loading = true;
  bool _matching = false;
  bool _swipeCards = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final List<LocalEpisode> episodes = await _localStore.loadEpisodes();
    final List<AnimeLibraryRecord> entries = await _store.loadEntries();
    final Map<String, int> matches = await _store.loadManualMatches();
    final Map<String, int> watched = <String, int>{};
    for (final LocalSeries series in groupLocalEpisodes(episodes)) {
      final Set<String> watchedUris = <String>{};
      for (final LocalEpisode episode in series.episodes) {
        if (await _continuity.isWatched(episode.sourceUri)) {
          watchedUris.add(episode.sourceUri);
        }
      }
      watched[series.id] = countWatchedLocalEpisodes(
        series.episodes,
        watchedUris,
      );
    }
    if (mounted) {
      setState(() {
        _series = groupLocalEpisodes(episodes);
        _entries = entries;
        _matches = matches;
        _watchedCounts = watched;
        _loading = false;
      });
    }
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
    int matched = 0;
    for (final LocalSeries series in _series) {
      if (_matches.containsKey(series.id)) continue;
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

  void _openDetails(int animeId) {
    Navigator.of(context)
        .push<void>(
          MiuixSubpageRoute<void>(
            builder: (BuildContext context) => AniListDetailScreen(
              animeId: animeId,
              settings: widget.settings,
              client: _client,
            ),
          ),
        )
        .then((_) => _refresh());
  }

  @override
  Widget build(BuildContext context) {
    final List<String> categories = <String>[
      'All',
      ...widget.settings.library.allCategories,
    ];
    final List<AnimeLibraryRecord> visible =
        (_category == 'All'
              ? _entries.toList()
              : _entries
                    .where(
                      (AnimeLibraryRecord entry) => entry.category == _category,
                    )
                    .toList())
          ..removeWhere(
            (AnimeLibraryRecord entry) =>
                _matches.values.contains(entry.animeId),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(child: MiuixSmallTitle('Anime tracker')),
            IconButton(
              tooltip: _swipeCards ? 'Show list view' : 'Show swipe cards',
              onPressed: () => setState(() => _swipeCards = !_swipeCards),
              icon: Icon(_swipeCards ? Icons.view_list : Icons.style_outlined),
            ),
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
            IconButton(
              tooltip: 'Add category',
              onPressed: _createCategory,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: categories
                .map(
                  (String category) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: MiuixButton(
                      label: category,
                      primary: _category == category,
                      minHeight: 38,
                      insideMargin: const EdgeInsets.symmetric(horizontal: 14),
                      onPressed: () => setState(() => _category = category),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (!_loading && visible.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              _category == 'All'
                  ? 'Add anime from its detail page. Local series are shown below.'
                  : 'No anime in $_category yet.',
            ),
          ),
        if (_swipeCards && visible.isNotEmpty)
          _SwipeAnimeDeck(
            key: ValueKey<String>(
              '$_category-${visible.map((e) => e.animeId).join(',')}',
            ),
            entries: visible,
            client: _client,
            onTap: _openDetails,
            onAction: (AnimeLibraryRecord entry, String category) async {
              await _store.setCategory(entry.animeId, category);
              await _refresh();
            },
          ),
        if (!_swipeCards)
          for (final AnimeLibraryRecord entry in visible)
            _TrackedAnimeTile(
              entry: entry,
              localSeries: _series
                  .where(
                    (LocalSeries series) =>
                        _matches[series.id] == entry.animeId,
                  )
                  .firstOrNull,
              watchedCounts: _watchedCounts,
              client: _client,
              onTap: () => _openDetails(entry.animeId),
              onRemove: () async {
                await _store.remove(entry.animeId);
                await _refresh();
              },
            ),
      ],
    );
  }
}

class _SwipeAnimeDeck extends StatefulWidget {
  const _SwipeAnimeDeck({
    super.key,
    required this.entries,
    required this.client,
    required this.onTap,
    required this.onAction,
  });
  final List<AnimeLibraryRecord> entries;
  final AniListClient client;
  final ValueChanged<int> onTap;
  final Future<void> Function(AnimeLibraryRecord, String) onAction;

  @override
  State<_SwipeAnimeDeck> createState() => _SwipeAnimeDeckState();
}

class _SwipeAnimeDeckState extends State<_SwipeAnimeDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  final Set<int> _dismissed = <int>{};
  final Map<int, Future<AniListAnime>> _animeFutures =
      <int, Future<AniListAnime>>{};
  double _dragX = 0;
  double _dragY = 0;
  double _returnStartX = 0;
  double _returnStartY = 0;
  double _flyDirection = 1;
  bool _isFlying = false;
  bool _isReturning = false;

  @override
  void initState() {
    super.initState();
    _fly.addListener(_onMotionTick);
  }

  void _onMotionTick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _fly.removeListener(_onMotionTick);
    _fly.dispose();
    super.dispose();
  }

  Future<void> _settle(double width, double velocity) async {
    final double distance = _dragX.abs();
    final bool fling = velocity.abs() > 850;
    if (distance < width * .35 && !fling) {
      _returnStartX = _dragX;
      _returnStartY = _dragY;
      _isReturning = true;
      await _fly.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
      );
      if (mounted) {
        setState(() {
          _dragX = 0;
          _dragY = 0;
          _isReturning = false;
        });
      }
      return;
    }
    final AnimeLibraryRecord? current = _current;
    if (current == null) return;
    _flyDirection = fling ? velocity.sign : _dragX.sign;
    if (_flyDirection == 0) _flyDirection = 1;
    _isFlying = true;
    await _fly.forward(from: 0);
    if (!mounted) return;
    final String category = _flyDirection < 0 ? 'Dropped' : 'Completed';
    setState(() {
      _dismissed.add(current.animeId);
      _dragX = 0;
      _dragY = 0;
      _isFlying = false;
      _fly.value = 0;
    });
    await widget.onAction(current, category);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(category),
          behavior: SnackBarBehavior.floating,
          width: 190,
          duration: const Duration(milliseconds: 1100),
          shape: const StadiumBorder(),
        ),
      );
    }
  }

  AnimeLibraryRecord? get _current => widget.entries
      .where((AnimeLibraryRecord entry) => !_dismissed.contains(entry.animeId))
      .firstOrNull;

  Future<AniListAnime> _anime(int id) =>
      _animeFutures.putIfAbsent(id, () => widget.client.anime(id));

  @override
  Widget build(BuildContext context) {
    final List<AnimeLibraryRecord> remaining = widget.entries
        .where(
          (AnimeLibraryRecord entry) => !_dismissed.contains(entry.animeId),
        )
        .take(3)
        .toList();
    if (remaining.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: Text('You have reached the end of this list.')),
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double rotation = _isReturning
            ? (_returnStartX / width * .1745 * _fly.value).clamp(-.1745, .1745)
            : (_dragX / width * .1745).clamp(-.1745, .1745);
        final double animationOffset = _isFlying
            ? _flyDirection * width * 1.15 * _fly.value
            : 0;
        final double dragOffsetX = _isReturning
            ? _returnStartX * _fly.value
            : _dragX;
        final double dragOffsetY = _isReturning
            ? _returnStartY * _fly.value
            : _dragY;
        final double opacity = (_dragX.abs() / (width * .35)).clamp(0.0, 1.0);
        return SizedBox(
          height: 438,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              for (int index = remaining.length - 1; index > 0; index--)
                Positioned.fill(
                  top: index * 13,
                  child: Transform.scale(
                    scale: 1 - index * .035,
                    child: MiuixCard(
                      margin: EdgeInsets.zero,
                      insideMargin: EdgeInsets.zero,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder:
                    (Widget child, Animation<double> animation) =>
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, .08),
                            end: Offset.zero,
                          ).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        ),
                child: remaining.isEmpty
                    ? const SizedBox.shrink()
                    : GestureDetector(
                        key: ValueKey<int>(remaining.first.animeId),
                        onTap: () => widget.onTap(remaining.first.animeId),
                        onPanUpdate: (DragUpdateDetails details) {
                          if (_isFlying || _isReturning) return;
                          setState(() {
                            _dragX += details.delta.dx;
                            _dragY += details.delta.dy;
                          });
                        },
                        onPanEnd: (DragEndDetails details) =>
                            _settle(width, details.velocity.pixelsPerSecond.dx),
                        child: Transform.translate(
                          offset: Offset(
                            dragOffsetX + animationOffset,
                            dragOffsetY,
                          ),
                          child: Transform.rotate(
                            angle: rotation,
                            child: Stack(
                              children: <Widget>[
                                MiuixCard(
                                  margin: EdgeInsets.zero,
                                  insideMargin: EdgeInsets.zero,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(
                                              YoruTheme.of(
                                                context,
                                              ).cornerRadius,
                                            ),
                                          ),
                                          child: FutureBuilder<AniListAnime>(
                                            future: _anime(
                                              remaining.first.animeId,
                                            ),
                                            builder:
                                                (
                                                  BuildContext context,
                                                  AsyncSnapshot<AniListAnime>
                                                  snapshot,
                                                ) => _AnimeImage(
                                                  url:
                                                      snapshot
                                                          .data
                                                          ?.coverImage ??
                                                      '',
                                                  fit: BoxFit.cover,
                                                ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          18,
                                          14,
                                          18,
                                          18,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            FutureBuilder<AniListAnime>(
                                              future: _anime(
                                                remaining.first.animeId,
                                              ),
                                              builder:
                                                  (
                                                    BuildContext context,
                                                    AsyncSnapshot<AniListAnime>
                                                    snapshot,
                                                  ) => Text(
                                                    snapshot.data?.title ??
                                                        remaining.first.title ??
                                                        'Anime #${remaining.first.animeId}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style:
                                                        YoruTheme.textStylesOf(
                                                          context,
                                                        ).headline2,
                                                  ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              remaining.first.category,
                                              style: YoruTheme.textStylesOf(
                                                context,
                                              ).body2,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Swipe left to drop · right to complete',
                                              style: YoruTheme.textStylesOf(
                                                context,
                                              ).body2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  top: 28,
                                  left: _dragX < 0 ? 22 : null,
                                  right: _dragX >= 0 ? 22 : null,
                                  child: Opacity(
                                    opacity: opacity,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: YoruTheme.colorsOf(
                                          context,
                                        ).primary,
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 9,
                                        ),
                                        child: Text(
                                          _dragX < 0 ? 'Dropped' : 'Completed',
                                          style: TextStyle(
                                            color: YoruTheme.colorsOf(
                                              context,
                                            ).onPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrackedAnimeTile extends StatelessWidget {
  const _TrackedAnimeTile({
    required this.entry,
    required this.localSeries,
    required this.watchedCounts,
    required this.client,
    required this.onTap,
    required this.onRemove,
  });
  final AnimeLibraryRecord entry;
  final LocalSeries? localSeries;
  final Map<String, int> watchedCounts;
  final AniListClient client;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) => MiuixCard(
    margin: const EdgeInsets.only(bottom: 6),
    insideMargin: const EdgeInsets.all(8),
    onTap: onTap,
    pressFeedback: MiuixPressFeedbackMode.indicationOnly,
    child: FutureBuilder<AniListAnime>(
      future: client.anime(entry.animeId),
      builder: (BuildContext context, AsyncSnapshot<AniListAnime> snapshot) {
        final AniListAnime? anime = snapshot.data == null
            ? null
            : entry.apply(snapshot.data!);
        final int watched = localSeries == null
            ? 0
            : watchedCounts[localSeries!.id] ?? 0;
        final int total = localSeries?.episodes.length ?? anime?.episodes ?? 0;
        return ListTile(
          leading: SizedBox(
            width: 44,
            height: 60,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: _AnimeImage(
                url: anime?.coverImage ?? '',
                fit: BoxFit.cover,
              ),
            ),
          ),
          title: Text(
            anime?.title ?? entry.title ?? 'Anime #${entry.animeId}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(entry.category),
              if (total > 0) ...<Widget>[
                Text(
                  '$watched / $total episode${total == 1 ? '' : 's'} watched',
                ),
                LinearProgressIndicator(
                  value: (watched / total).clamp(0.0, 1.0),
                ),
              ],
            ],
          ),
          trailing: IconButton(
            tooltip: 'Remove from library',
            onPressed: onRemove,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        );
      },
    ),
  );
}

class AniListDetailScreen extends StatefulWidget {
  const AniListDetailScreen({
    super.key,
    required this.animeId,
    required this.settings,
    this.client,
  });
  final int animeId;
  final SettingsController settings;
  final AniListClient? client;
  @override
  State<AniListDetailScreen> createState() => _AniListDetailScreenState();
}

class _AniListDetailScreenState extends State<AniListDetailScreen> {
  late final AniListClient _client = widget.client ?? AniListClient();
  final AnimeLibraryStore _libraryStore = AnimeLibraryStore();
  final LocalLibraryStore _localStore = LocalLibraryStore();
  late Future<AniListAnime> _anime = _client.anime(widget.animeId);
  AnimeLibraryRecord? _record;

  @override
  void initState() {
    super.initState();
    _loadRecord();
  }

  Future<void> _loadRecord() async {
    final AnimeLibraryRecord? record = (await _libraryStore.loadEntries())
        .where((AnimeLibraryRecord entry) => entry.animeId == widget.animeId)
        .firstOrNull;
    if (mounted) setState(() => _record = record);
  }

  Future<void> _saveCategory(String category) async {
    await _libraryStore.setCategory(widget.animeId, category);
    await _loadRecord();
  }

  Future<void> _editAnime(AniListAnime anime) async {
    final TextEditingController title = TextEditingController(
      text: _record?.title ?? anime.title,
    );
    final TextEditingController rating = TextEditingController(
      text: (_record?.rating ?? anime.score)?.toString() ?? '',
    );
    final TextEditingController status = TextEditingController(
      text: _record?.status ?? anime.status,
    );
    final TextEditingController about = TextEditingController(
      text: _record?.about ?? _plainDescription(anime.description),
    );
    final TextEditingController genres = TextEditingController(
      text: (_record?.genres ?? anime.genres).join(', '),
    );
    final bool? save = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Edit anime details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: rating,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rating (0–100)'),
              ),
              TextField(
                controller: status,
                decoration: const InputDecoration(labelText: 'Status'),
              ),
              TextField(
                controller: about,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'About'),
              ),
              TextField(
                controller: genres,
                decoration: const InputDecoration(
                  labelText: 'Genres (comma separated)',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save == true) {
      await _libraryStore.saveOverrides(
        anime.id,
        title: title.text,
        rating: int.tryParse(rating.text),
        about: about.text,
        genres: genres.text
            .split(',')
            .map((String value) => value.trim())
            .where((String value) => value.isNotEmpty)
            .toList(),
        status: status.text,
      );
      await _loadRecord();
    }
    title.dispose();
    rating.dispose();
    status.dispose();
    about.dispose();
    genres.dispose();
  }

  Future<void> _fixLocalMatch() async {
    final List<LocalEpisode> episodes = await _localStore.loadEpisodes();
    final List<LocalSeries> series = groupLocalEpisodes(episodes);
    if (!mounted || series.isEmpty) return;
    final LocalSeries? selected = await showDialog<LocalSeries>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Fix local series match'),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: series
                .map(
                  (LocalSeries item) => ListTile(
                    title: Text(item.title),
                    subtitle: Text('${item.episodes.length} episodes'),
                    onTap: () => Navigator.pop(context, item),
                  ),
                )
                .toList(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selected != null) {
      await _libraryStore.setManualMatch(selected.id, widget.animeId);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: 'Anime details',
    pinned: true,
    bodyBuilder:
        (
          BuildContext context,
          ScrollController controller,
          double topInset,
        ) => FutureBuilder<AniListAnime>(
          future: _anime,
          builder: (BuildContext context, AsyncSnapshot<AniListAnime> snapshot) {
            if (snapshot.hasError) {
              return ListView(
                padding: EdgeInsets.only(top: topInset + 24),
                children: <Widget>[
                  _RetryError(
                    message: snapshot.error.toString(),
                    onRetry: () =>
                        setState(() => _anime = _client.anime(widget.animeId)),
                  ),
                ],
              );
            }
            if (!snapshot.hasData) return const _SearchSkeleton();
            final AniListAnime originalAnime = snapshot.data!;
            final AniListAnime anime =
                _record?.apply(originalAnime) ?? originalAnime;
            final String metadata = <String>[
              if (anime.format.isNotEmpty) anime.format,
              if (anime.status.isNotEmpty) anime.status.replaceAll('_', ' '),
              if (anime.season.isNotEmpty || anime.seasonYear != null)
                '${anime.season} ${anime.seasonYear ?? ''}'.trim(),
              if (anime.episodes != null)
                '${anime.episodes} episode${anime.episodes == 1 ? '' : 's'}',
              if (anime.duration != null) '${anime.duration} min/episode',
              if (anime.score != null) 'Score ${anime.score}%',
            ].join('  ·  ');
            return ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(12, topInset + 8, 12, 24),
              children: <Widget>[
                SizedBox(
                  height: 210,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        _AnimeImage(
                          url: anime.bannerImage.isEmpty
                              ? anime.coverImage
                              : anime.bannerImage,
                          fit: BoxFit.cover,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Colors.transparent,
                                Colors.black.withValues(alpha: .8),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  anime.title,
                  style: YoruTheme.textStylesOf(context).headline1,
                ),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    PopupMenuButton<String>(
                      tooltip: 'Add to library or change category',
                      onSelected: _saveCategory,
                      itemBuilder: (BuildContext context) => widget
                          .settings
                          .library
                          .allCategories
                          .map(
                            (String category) => PopupMenuItem<String>(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      child: Chip(
                        avatar: const Icon(Icons.bookmark_add_outlined),
                        label: Text(_record?.category ?? 'Add to Library'),
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.edit_outlined),
                      label: const Text('Edit details'),
                      onPressed: () => _editAnime(originalAnime),
                    ),
                    if (_record != null)
                      ActionChip(
                        avatar: const Icon(Icons.restart_alt),
                        label: const Text('Reset edits'),
                        onPressed: () async {
                          await _libraryStore.resetOverrides(anime.id);
                          await _loadRecord();
                        },
                      ),
                  ],
                ),
                if (anime.nativeTitle.isNotEmpty)
                  Text(
                    anime.nativeTitle,
                    style: YoruTheme.textStylesOf(context).body2,
                  ),
                const SizedBox(height: 8),
                Text(metadata, style: YoruTheme.textStylesOf(context).body2),
                if (anime.studios.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Studio: ${anime.studios.join(', ')}'),
                  ),
                if (anime.nextAiringEpisode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Next episode in ${_formatCountdown(anime.nextAiringEpisode!)}',
                    ),
                  ),
                if (anime.genres.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Wrap(
                      spacing: 6,
                      children: anime.genres
                          .map((String genre) => Chip(label: Text(genre)))
                          .toList(),
                    ),
                  ),
                if (anime.streamingEpisodes.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () =>
                        _openStreaming(anime.streamingEpisodes.first.url),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(
                      'Watch on ${anime.streamingEpisodes.first.site}',
                    ),
                  ),
                MiuixSmallTitle('Synopsis'),
                Text(
                  _plainDescription(anime.description).isEmpty
                      ? 'No synopsis available.'
                      : _plainDescription(anime.description),
                ),
                const MiuixSmallTitle('Local episodes'),
                FutureBuilder<List<LocalEpisode>>(
                  future: _linkedEpisodes(anime),
                  builder:
                      (
                        BuildContext context,
                        AsyncSnapshot<List<LocalEpisode>> local,
                      ) {
                        if (local.hasError) {
                          return const Text('Could not load local episodes.');
                        }
                        if (!local.hasData) {
                          return const LinearProgressIndicator();
                        }
                        if (local.data!.isEmpty) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'No local episodes matched with high confidence.',
                              ),
                              OutlinedButton.icon(
                                onPressed: _fixLocalMatch,
                                icon: const Icon(Icons.link),
                                label: const Text('Fix match'),
                              ),
                            ],
                          );
                        }
                        return Column(
                          children: <Widget>[
                            for (final LocalEpisode episode in local.data!)
                              ListTile(
                                dense: true,
                                leading: const Icon(Icons.play_circle_outline),
                                title: Text(
                                  episode.episodeNumber == null
                                      ? episode.name
                                      : 'Episode ${episode.episodeNumber} · ${episode.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: FutureBuilder<bool>(
                                  future: const PlaybackContinuityStore()
                                      .isWatched(episode.sourceUri),
                                  builder: (_, AsyncSnapshot<bool> watched) =>
                                      Text(
                                        watched.data == true
                                            ? 'Watched'
                                            : 'Not watched',
                                      ),
                                ),
                              ),
                            TextButton.icon(
                              onPressed: _fixLocalMatch,
                              icon: const Icon(Icons.link),
                              label: const Text('Fix match'),
                            ),
                          ],
                        );
                      },
                ),
              ],
            );
          },
        ),
  );

  Future<List<LocalEpisode>> _linkedEpisodes(AniListAnime anime) async {
    final List<LocalEpisode> episodes = await _localStore.loadEpisodes();
    final List<LocalSeries> series = groupLocalEpisodes(episodes);
    final Map<String, int> matches = await _libraryStore.loadManualMatches();
    return localEpisodesForAnime(
      anime: anime,
      animeId: anime.id,
      series: series,
      manualMatches: matches,
    );
  }
}

String _formatCountdown(int seconds) {
  final Duration d = Duration(seconds: seconds);
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours.remainder(24)}h';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
  return '${d.inMinutes}m';
}

String _plainDescription(String value) => value
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .trim();

Future<void> _openStreaming(String url) async {
  final Uri? uri = Uri.tryParse(url);
  if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

void _openAnime(
  BuildContext context,
  int id,
  SettingsController settings,
  AniListClient client,
) {
  Navigator.of(context).push<void>(
    MiuixSubpageRoute<void>(
      builder: (_) =>
          AniListDetailScreen(animeId: id, settings: settings, client: client),
    ),
  );
}
