// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/anilist_client.dart';
import '../data/settings_controller.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_components.dart';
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
            ],
          );
        },
  );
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
  Timer? _debounce;
  Future<AniListPage>? _results;
  String? _genre;
  String? _season;
  int? _year;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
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
                TextField(
                  controller: _query,
                  onChanged: (_) => _search(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search anime titles',
                    border: OutlineInputBorder(),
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
  ) => PopupMenuButton<T?>(
    tooltip: label,
    initialValue: current,
    onSelected: onChanged,
    itemBuilder: (BuildContext context) => <PopupMenuEntry<T?>>[
      PopupMenuItem<T?>(value: null, child: Text('Any $label')),
      ...values.map(
        (T value) => PopupMenuItem<T?>(value: value, child: Text('$value')),
      ),
    ],
    child: Chip(
      label: Text(current == null ? label : '$label: $current'),
      deleteIcon: current == null ? null : const Icon(Icons.close),
      onDeleted: current == null ? null : () => onChanged(null),
    ),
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
  late Future<AniListAnime> _anime = _client.anime(widget.animeId);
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
            final AniListAnime anime = snapshot.data!;
            final String metadata = <String>[
              if (anime.format.isNotEmpty) anime.format,
              if (anime.status.isNotEmpty) anime.status.replaceAll('_', ' '),
              if (anime.season.isNotEmpty || anime.seasonYear != null)
                '${anime.season} ${anime.seasonYear ?? ''}'.trim(),
              if (anime.episodes != null) '${anime.episodes} episodes',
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
                const Text('No linked local episodes yet.'),
              ],
            );
          },
        ),
  );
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
    MaterialPageRoute<void>(
      builder: (_) =>
          AniListDetailScreen(animeId: id, settings: settings, client: client),
    ),
  );
}
