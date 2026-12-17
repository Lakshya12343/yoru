// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoru/data/settings_controller.dart';
import 'package:yoru/data/recent_videos_store.dart';
import 'package:yoru/data/playback_continuity.dart';
import 'package:yoru/data/local_library.dart';
import 'package:yoru/data/cover_store.dart';
import 'package:yoru/data/episode_label.dart';
import 'package:yoru/data/local_library_scanner.dart';
import 'package:yoru/data/subtitle_renderer_config.dart';
import 'package:yoru/data/anilist_client.dart';
import 'package:yoru/data/anime_library_store.dart';
import 'package:yoru/main.dart';
import 'package:yoru/models/app_settings.dart';
import 'package:yoru/widgets/miuix_navigation_bar.dart';
import 'package:yoru/widgets/anime_swipe_deck.dart';
import 'package:yoru/models/yoru_theme_tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'AniList client parses anime fields and caches GraphQL responses',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      int requests = 0;
      final AniListClient client = AniListClient(
        preferences: prefs,
        transport: (String query, Map<String, Object?> variables) async {
          requests++;
          expect(query, contains('isAdult: false'));
          return const GraphQlResponse(200, '''{"data":{"Page":{"media":[{
          "id":42,"title":{"romaji":"Test Anime","english":"Test Anime","native":"試験"},
          "coverImage":{"large":"cover.jpg"},"bannerImage":"banner.jpg",
          "description":"About","averageScore":87,"genres":["Action"],
          "status":"RELEASING","format":"TV","season":"FALL","seasonYear":2026,
          "episodes":12,"duration":24,"studios":{"nodes":[{"name":"Studio"}]},
          "nextAiringEpisode":{"timeUntilAiring":3600,"episode":4},"streamingEpisodes":[]
        }]}}}''');
        },
      );
      final List<AniListAnime> first = await client.fetchHome('trending');
      final List<AniListAnime> cached = await client.fetchHome('trending');
      expect(requests, 1);
      expect(first.single.id, 42);
      expect(first.single.title, 'Test Anime');
      expect(first.single.score, 87);
      expect(first.single.genres, <String>['Action']);
      expect(first.single.nextAiringEpisode, 3600);
      expect(cached.single.coverImage, 'cover.jpg');
    },
  );

  test(
    'AniList client applies search filters and retries rate limits',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      int requests = 0;
      final List<Duration> waits = <Duration>[];
      final AniListClient client = AniListClient(
        preferences: prefs,
        wait: (Duration duration) async => waits.add(duration),
        transport: (String query, Map<String, Object?> variables) async {
          requests++;
          expect(query, contains(r'seasonYear: $year'));
          expect(variables, containsPair('genre', 'Action'));
          expect(variables, containsPair('season', 'FALL'));
          expect(variables, containsPair('year', 2026));
          if (requests == 1) {
            return const GraphQlResponse(
              429,
              '',
              headers: <String, String>{'retry-after': '3'},
            );
          }
          return const GraphQlResponse(
            200,
            '{"data":{"Page":{"pageInfo":{"hasNextPage":true},"media":[]}}}',
          );
        },
      );
      final AniListPage page = await client.search(
        genre: 'Action',
        season: 'FALL',
        year: 2026,
      );
      expect(requests, 2);
      expect(waits, <Duration>[const Duration(seconds: 3)]);
      expect(page.hasNextPage, isTrue);
    },
  );

  test('AniList client serves cached data when refresh is offline', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    DateTime now = DateTime.utc(2026, 12, 16);
    int requests = 0;
    final AniListClient client = AniListClient(
      preferences: prefs,
      cacheTtl: const Duration(seconds: 1),
      clock: () => now,
      transport: (String query, Map<String, Object?> variables) async {
        requests++;
        if (requests > 1) return const GraphQlResponse(503, '');
        return const GraphQlResponse(
          200,
          '{"data":{"Page":{"media":[{"id":7,"title":{"romaji":"Cached"}}]}}}',
        );
      },
    );
    expect((await client.fetchHome('popular')).single.title, 'Cached');
    now = now.add(const Duration(seconds: 2));
    expect((await client.fetchHome('popular')).single.id, 7);
    expect(requests, 2);
  });

  test(
    'AniList matches require confidence and saved matches survive rescans',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AnimeLibraryStore store = AnimeLibraryStore(preferences: prefs);
      const AniListAnime known = AniListAnime(
        id: 42,
        title: 'Sintel',
        nativeTitle: 'Sintel',
        score: 87,
        genres: <String>['Fantasy'],
      );
      expect(confidentAnimeMatch('Sintel', <AniListAnime>[known])?.id, 42);
      expect(
        confidentAnimeMatch('Sintel Movie', <AniListAnime>[known]),
        isNull,
      );
      expect(
        confidentAnimeMatch('Unrelated Bunny', <AniListAnime>[known]),
        isNull,
      );

      const LocalEpisode episode = LocalEpisode(
        name: 'Sintel - 01.mp4',
        sourceUri: 'content://folder/sintel-01',
        folderUri: 'content://folder',
        seriesTitle: 'Sintel',
        episodeNumber: 1,
      );
      await store.setCategory(42, 'Watching', localSeriesId: episode.seriesId);
      await store.saveOverrides(
        42,
        title: 'Sintel (edited)',
        rating: 91,
        about: 'My synopsis',
        genres: const <String>['Drama'],
      );
      await store.setManualMatch(episode.seriesId, 42);
      final List<LocalSeries> series = groupLocalEpisodes(<LocalEpisode>[
        episode,
      ]);
      expect(
        localEpisodesForAnime(
          anime: known,
          animeId: 42,
          series: series,
          manualMatches: await store.loadManualMatches(),
        ),
        <LocalEpisode>[episode],
      );
      final LocalLibraryStore localStore = LocalLibraryStore();
      await localStore.saveFolderScan('content://folder', <LocalEpisode>[
        episode,
      ]);
      await localStore.saveFolderScan('content://folder', <LocalEpisode>[
        episode,
      ]);

      final AnimeLibraryRecord record = (await store.loadEntries()).single;
      expect(record.category, 'Watching');
      expect(record.apply(known).title, 'Sintel (edited)');
      expect(record.apply(known).score, 91);
      expect(record.apply(known).description, 'My synopsis');
      expect(record.apply(known).genres, <String>['Drama']);
      expect(await store.loadManualMatches(), <String, int>{
        episode.seriesId: 42,
      });
      expect(
        (await localStore.loadEpisodes()).single.seriesId,
        episode.seriesId,
      );

      const PlaybackContinuityStore continuity = PlaybackContinuityStore();
      await continuity.setEpisodeWatched(
        '/app-private/episode.mp4',
        true,
        sourceUri: episode.sourceUri,
      );
      expect(await continuity.isWatched('/app-private/episode.mp4'), isTrue);
      expect(await continuity.isWatched(episode.sourceUri), isTrue);
      expect(
        countWatchedLocalEpisodes(
          <LocalEpisode>[episode],
          <String>{episode.sourceUri},
        ),
        1,
      );
      await store.resetOverrides(42);
      final AnimeLibraryRecord reset = (await store.loadEntries()).single;
      expect(reset.category, 'Watching');
      expect(reset.apply(known).title, 'Sintel');
      expect(await store.loadManualMatches(), <String, int>{
        episode.seriesId: 42,
      });
    },
  );

  test('AppSettings round-trips and uses OpenRecorder defaults', () {
    final AppSettings defaults = AppSettings.defaults();
    final AppSettings restored = AppSettings.fromJson(defaults.toJson());

    expect(restored.appearance.themeMode, YoruThemeMode.system);
    expect(restored.appearance.cornerRadius, 16);
    expect(restored.appearance.animationsEnabled, isTrue);
    expect(restored.layout.visibleTabs, YoruTabId.values);
    expect(restored.player.hardwareDecoding, isTrue);
    expect(restored.player.seekLengthSeconds, 10);
    expect(restored.player.fitMode, 'contain');
    final AppSettings customized = restored.copyWith(
      player: restored.player.copyWith(fitMode: 'cover', seekLengthSeconds: 20),
    );
    final AppSettings customizedRestored = AppSettings.fromJson(
      customized.toJson(),
    );
    expect(customizedRestored.player.fitMode, 'cover');
    expect(customizedRestored.player.seekLengthSeconds, 20);
  });

  test('settings update persists and reset restores defaults', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await settings.updateAppearance(
      (AppearanceSettings current) =>
          current.copyWith(themeMode: YoruThemeMode.amoled, cornerRadius: 8),
    );
    expect(settings.appearance.themeMode, YoruThemeMode.amoled);
    await settings.resetAppearance();
    expect(settings.appearance.themeMode, YoruThemeMode.system);
    expect(settings.appearance.cornerRadius, 16);
  });

  test('recent video history remembers order and removes duplicates', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final RecentVideosStore store = RecentVideosStore();
    await store.add('/videos/one.mp4');
    await store.add('/videos/two.mkv');
    await store.add('/videos/one.mp4');
    expect(await store.load(), <String>['/videos/one.mp4', '/videos/two.mkv']);
    await store.remove('/videos/one.mp4');
    expect(await store.load(), <String>['/videos/two.mkv']);
  });

  test('playback resume position persists for each file', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const PlaybackContinuityStore store = PlaybackContinuityStore();
    const String episode = '/series/episode-01.mkv';
    await store.savePosition(episode, const Duration(seconds: 42));
    await store.saveMarkers(
      episode,
      const EpisodeMarkers(
        introStart: Duration(seconds: 3),
        introEnd: Duration(seconds: 88),
      ),
    );
    expect(
      await store.loadPosition('/series/episode-01.mkv'),
      const Duration(seconds: 42),
    );
    expect(await store.loadPosition('/series/episode-02.mkv'), Duration.zero);
    expect(
      (await store.loadMarkers('/series/episode-02.mkv')).introEnd,
      const Duration(seconds: 88),
    );
  });

  test(
    'subtitle style and delay settings round-trip within supported bounds',
    () {
      final PlayerSettings restored = PlayerSettings.fromJson(
        const PlayerSettings(
          subtitleFont: 'serif',
          subtitleSize: 52,
          subtitleColorArgb: 0xFFFFCC00,
          subtitleOutlineColorArgb: 0xFF112233,
          subtitleOutlineSize: 3,
          subtitleBackgroundOpacity: .4,
          subtitlePosition: 82,
          subtitleDelaySeconds: -1.25,
          overrideAssStyles: true,
        ).toJson(),
      );
      expect(restored.subtitleFont, 'serif');
      expect(restored.subtitleSize, 52);
      expect(restored.subtitleColorArgb, 0xFFFFCC00);
      expect(restored.subtitleOutlineColorArgb, 0xFF112233);
      expect(restored.subtitleOutlineSize, 3);
      expect(restored.subtitleBackgroundOpacity, .4);
      expect(restored.subtitlePosition, 82);
      expect(restored.subtitleDelaySeconds, -1.25);
      expect(restored.overrideAssStyles, isTrue);
      expect(
        const PlayerSettings()
            .copyWith(subtitleDelaySeconds: 60)
            .subtitleDelaySeconds,
        10,
      );
    },
  );

  test('system PiP is opt-in and persists across settings reloads', () {
    expect(const PlayerSettings().systemPipEnabled, isFalse);
    final PlayerSettings restored = PlayerSettings.fromJson(
      const PlayerSettings(systemPipEnabled: true).toJson(),
    );
    expect(restored.systemPipEnabled, isTrue);
  });

  test('subtitle settings map to Flutter overlay and libmpv properties', () {
    const PlayerSettings settings = PlayerSettings(
      subtitleFont: 'serif',
      subtitleSize: 48,
      subtitleColorArgb: 0xFFFFCC00,
      subtitleOutlineColorArgb: 0xFF112233,
      subtitleOutlineSize: 3,
      subtitleBackgroundOpacity: .4,
      subtitlePosition: 80,
      subtitleDelaySeconds: -1.25,
      overrideAssStyles: true,
    );

    final SubtitleViewConfiguration flutter =
        SubtitleRendererConfig.flutterView(settings, viewportHeight: 800);
    expect(flutter.style.fontFamily, 'serif');
    expect(flutter.style.fontSize, 48);
    expect(flutter.style.color, const Color(0xFFFFCC00));
    expect(flutter.style.backgroundColor, const Color(0x66000000));
    expect(flutter.style.shadows, hasLength(8));
    expect(flutter.padding.bottom, 160);

    expect(SubtitleRendererConfig.mpvProperties(settings), <String, String>{
      'sub-font': 'serif',
      'sub-font-size': '48.0',
      'sub-color': '1.0000/0.8000/0.0000/1.0000',
      'sub-outline-color': '0.0667/0.1333/0.2000/1.0000',
      'sub-border-size': '3.0',
      'sub-back-color': '0/0/0/0.4',
      'sub-pos': '80',
      'sub-delay': '-1.25',
      'sub-ass-override': 'force',
    });
  });

  test('player titles never show file names', () {
    expect(
      episodeLabel('/a/[Group] Blue Lock - 03 (1080p).mkv').title,
      'Blue Lock · Episode 3',
    );
    expect(
      episodeLabel('/a/0123456789abcdef01234567_Blue_Lock_-_04.mp4').title,
      'Blue Lock · Episode 4',
    );
    expect(episodeLabel('/a/07.mkv').title, 'Episode 7');
    expect(episodeLabel('/a/Sintel.mp4').title, 'Sintel');
  });

  test('skip intro is offered only inside a marked intro', () {
    const EpisodeMarkers markers = EpisodeMarkers(
      introStart: Duration(seconds: 4),
      introEnd: Duration(seconds: 92),
    );
    bool at(int seconds, EpisodeMarkers value) => inKnownIntro(
      position: Duration(seconds: seconds),
      markers: value,
    );
    expect(at(10, markers), isTrue);
    expect(at(2, markers), isFalse);
    expect(at(92, markers), isFalse);
    expect(at(10, const EpisodeMarkers()), isFalse);
  });

  test('intro and outro marker windows return correct skip targets', () {
    const EpisodeMarkers markers = EpisodeMarkers(
      introStart: Duration(seconds: 4),
      introEnd: Duration(seconds: 92),
      outroStart: Duration(minutes: 21),
      outroEnd: Duration(minutes: 22),
    );
    expect(
      introSkipTarget(
        position: const Duration(seconds: 30),
        markers: markers,
        defaultSkipSeconds: 85,
      ),
      const Duration(seconds: 92),
    );
    expect(
      introSkipTarget(
        position: const Duration(seconds: 100),
        markers: markers,
        defaultSkipSeconds: 85,
      ),
      isNull,
    );
    expect(
      outroSkipTarget(
        position: const Duration(minutes: 21, seconds: 30),
        duration: const Duration(minutes: 23),
        markers: markers,
      ),
      const Duration(minutes: 23),
    );
    expect(
      introSkipTarget(
        position: const Duration(seconds: 10),
        markers: const EpisodeMarkers(),
        defaultSkipSeconds: 85,
      ),
      const Duration(seconds: 85),
    );
  });

  test(
    'sibling episode sequence excludes other series and subtitle sidecars',
    () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'yoru-episodes-',
      );
      try {
        for (final String name in <String>[
          'Sintel - 02.mp4',
          'Sintel - 10.mp4',
          'Big Buck Bunny - 01.mp4',
          'Sintel - 01.mp4',
          'Sintel - 01.srt',
        ]) {
          await File('${directory.path}/$name').create();
        }
        final List<String> episodes = await findSiblingEpisodes(
          '${directory.path}/Sintel - 01.mp4',
        );
        expect(
          episodes.map((String path) => File(path).uri.pathSegments.last),
          <String>['Sintel - 01.mp4', 'Sintel - 02.mp4', 'Sintel - 10.mp4'],
        );
        final List<String> bunny = await findSiblingEpisodes(
          '${directory.path}/Big Buck Bunny - 01.mp4',
        );
        expect(bunny, <String>['${directory.path}/Big Buck Bunny - 01.mp4']);
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test(
    'library next episode stays in its series and follows episode number',
    () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'yoru-library-next-',
      );
      try {
        await File('${directory.path}/Sintel - 02.mp4').create();
        await File('${directory.path}/Sintel - 10.mp4').create();
        await File('${directory.path}/Big Buck Bunny - 01.mp4').create();
        await File('${directory.path}/Sintel - 01.mp4').create();
        await File('${directory.path}/Sintel - 01.srt').create();
        final List<LocalEpisode> episodes = await LocalLibraryScanner().scan(
          directory.uri,
        );
        final LocalEpisode sintelOne = episodes.singleWhere(
          (LocalEpisode episode) => episode.name == 'Sintel - 01.mp4',
        );
        expect(sintelOne.subtitleUris, hasLength(1));
        expect(
          nextEpisodeInSeries(episodes, sintelOne.sourceUri)?.name,
          'Sintel - 02.mp4',
        );
        final LocalEpisode sintelTwo = episodes.singleWhere(
          (LocalEpisode episode) => episode.name == 'Sintel - 02.mp4',
        );
        expect(
          nextEpisodeInSeries(episodes, sintelTwo.sourceUri)?.name,
          'Sintel - 10.mp4',
        );

        final LocalEpisode bunny = episodes.singleWhere(
          (LocalEpisode episode) => episode.seriesTitle == 'Big Buck Bunny',
        );
        expect(nextEpisodeInSeries(episodes, bunny.sourceUri), isNull);
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test('watched threshold uses the configured percentage', () {
    const Duration duration = Duration(minutes: 24);
    expect(
      reachedWatchedThreshold(
        position: const Duration(minutes: 21, seconds: 35),
        duration: duration,
        thresholdPercent: 90,
      ),
      isFalse,
    );
    expect(
      reachedWatchedThreshold(
        position: const Duration(minutes: 21, seconds: 36),
        duration: duration,
        thresholdPercent: 90,
      ),
      isTrue,
    );
  });

  test('episode filenames parse and group into naturally ordered series', () {
    final ParsedEpisodeName tagged = parseEpisodeFilename(
      '[SubsPlease] Blue Lock - 02 [1080p].mkv',
    );
    expect(tagged.seriesTitle, 'Blue Lock');
    expect(tagged.episodeNumber, 2);
    final ParsedEpisodeName season = parseEpisodeFilename(
      'Blue Lock S02E03 WEB-DL.mkv',
    );
    expect(season.seasonNumber, 2);
    expect(season.episodeNumber, 3);
    final List<LocalSeries> groups = groupLocalEpisodes(<LocalEpisode>[
      const LocalEpisode(
        name: 'Show 10.mkv',
        sourceUri: 'file:///10',
        folderUri: 'root',
        seriesTitle: 'Show',
        episodeNumber: 10,
      ),
      const LocalEpisode(
        name: 'Show 2.mkv',
        sourceUri: 'file:///2',
        folderUri: 'root',
        seriesTitle: 'Show',
        episodeNumber: 2,
      ),
    ]);
    expect(groups.single.episodes.map((e) => e.episodeNumber), <int?>[2, 10]);
  });

  test('local scan attaches adjacent SRT and ASS sidecars', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'yoru-library-scan-',
    );
    try {
      await File('${directory.path}/Blue Lock - 01.mkv').create();
      await File('${directory.path}/Blue Lock - 01.srt').create();
      await File('${directory.path}/Blue Lock - 01.en.ass').create();
      await File('${directory.path}/Blue Lock - 02.srt').create();
      final List<LocalEpisode> episodes = await LocalLibraryScanner().scan(
        directory.uri,
      );
      expect(episodes, hasLength(1));
      expect(episodes.single.episodeNumber, 1);
      expect(episodes.single.subtitleUris, hasLength(2));
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test(
    'local library scans replace a folder and remove it independently',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalLibraryStore store = LocalLibraryStore();
      const LocalEpisode first = LocalEpisode(
        name: 'Show 1.mp4',
        sourceUri: 'file:///one',
        folderUri: 'folder',
        seriesTitle: 'Show',
        episodeNumber: 1,
      );
      const LocalEpisode second = LocalEpisode(
        name: 'Show 2.mp4',
        sourceUri: 'file:///two',
        folderUri: 'folder',
        seriesTitle: 'Show',
        episodeNumber: 2,
      );
      await store.saveFolderScan('folder', <LocalEpisode>[first]);
      await store.saveFolderScan('folder', <LocalEpisode>[second]);
      expect((await store.loadEpisodes()).single.episodeNumber, 2);
      expect(await store.loadFolders(), <String>['folder']);
      await store.removeFolder('folder');
      expect(await store.loadFolders(), isEmpty);
      expect(await store.loadEpisodes(), isEmpty);
    },
  );

  test('bulk cover matcher recognizes cover and banner filenames', () {
    const LocalSeries series = LocalSeries(
      id: 'blue_lock_s1',
      title: 'Blue Lock',
      episodes: <LocalEpisode>[],
    );
    final List<CoverCandidate> matches = matchBulkCoverFiles(
      documents: const <LibraryDocument>[
        LibraryDocument(
          name: 'Blue Lock.jpg',
          uri: 'content://cover',
          parentUri: 'root',
        ),
        LibraryDocument(
          name: 'Blue Lock_banner.png',
          uri: 'content://banner',
          parentUri: 'root',
        ),
        LibraryDocument(
          name: 'Unknown.jpg',
          uri: 'content://other',
          parentUri: 'root',
        ),
      ],
      series: <LocalSeries>[series],
    );
    expect(matches.map((e) => e.kind), <CoverAssetKind>[
      CoverAssetKind.cover,
      CoverAssetKind.banner,
    ]);
  });

  test('cover overrides persist and reset cleanly', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final Directory directory = await Directory.systemTemp.createTemp(
      'yoru-covers-',
    );
    try {
      final CoverStore store = CoverStore(
        documentsDirectoryProvider: () async => directory,
      );
      final File saved = await store.saveBytes(
        'blue_lock_s1',
        CoverAssetKind.cover,
        Uint8List.fromList(<int>[1, 2, 3]),
      );
      expect(
        (await store.load('blue_lock_s1', CoverAssetKind.cover))?.path,
        saved.path,
      );
      expect(await saved.readAsBytes(), <int>[1, 2, 3]);
      await store.reset('blue_lock_s1', CoverAssetKind.cover);
      expect(await store.load('blue_lock_s1', CoverAssetKind.cover), isNull);
      expect(await saved.exists(), isFalse);
    } finally {
      await directory.delete(recursive: true);
    }
  });

  testWidgets('home shows videos saved in recent history', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'yoru_recent_videos_v1': <String>['/videos/episode-one.mkv'],
    });
    final SettingsController settings = SettingsController(
      initialSettings: AppSettings.defaults().copyWith(
        layout: const LayoutSettings(
          hiddenHomeRows: <String>[
            'featured',
            'trending',
            'popular',
            'airing_now',
          ],
        ),
      ),
    );
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent videos'), findsOneWidget);
    expect(find.text('episode-one.mkv'), findsOneWidget);
  });

  testWidgets('AniList search opens an anime detail page', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _sampleAniListClient()),
    );
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Test Anime');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Test Anime'), findsWidgets);

    await tester.tap(find.text('Test Anime').last);
    await tester.pumpAndSettle();
    expect(find.text('Anime details'), findsOneWidget);
    expect(find.textContaining('Next episode in'), findsOneWidget);
    // The synopsis sits below the fold on the test screen.
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Test synopsis'), findsOneWidget);
  });

  testWidgets('app shell shows Yoru tabs and searchable settings', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );

    expect(find.text('Yoru'), findsWidgets);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Search settings'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'animations');
    await tester.pumpAndSettle();
    expect(find.text('Animations'), findsOneWidget);
    expect(find.text('Corner roundness'), findsNothing);
  });

  testWidgets('local library management actions live under Settings', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Add folder'), findsNothing);
    expect(find.text('Rescan'), findsNothing);
    expect(find.text('Import covers'), findsNothing);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'local library');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Manage local library'));
    await tester.pumpAndSettle();
    expect(find.text('Add folder'), findsOneWidget);
    expect(find.text('Rescan'), findsOneWidget);
    expect(find.text('Import covers'), findsOneWidget);
  });

  testWidgets('Library shows albums', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Favourites'), findsOneWidget);
    expect(find.text('My Picks'), findsOneWidget);
    expect(find.text('Locals'), findsOneWidget);
    expect(find.text('Others'), findsNothing);
    expect(find.text('Auto-match'), findsNothing);
  });

  testWidgets('a local series opens from the Locals tab and returns', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalLibraryStore().saveFolderScan('content://anime', <LocalEpisode>[
      const LocalEpisode(
        name: 'Sintel - 01.mp4',
        sourceUri: 'content://anime/1',
        folderUri: 'content://anime',
        seriesTitle: 'Sintel',
        episodeNumber: 1,
      ),
    ]);
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Sintel'), findsNothing);

    await tester.tap(find.text('Locals'));
    await tester.pumpAndSettle();
    expect(find.text('Favourites'), findsNothing);
    await tester.tap(find.text('Sintel'));
    await tester.pumpAndSettle();
    expect(find.text('1 local episode'), findsOneWidget);

    await tester.tap(find.byTooltip('All series'));
    await tester.pumpAndSettle();
    expect(find.text('Fix match'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('album tiles stay small in landscape', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 600);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    // Four columns: the first two titles are less than 300 apart.
    final double gap =
        tester.getTopLeft(find.text('My Picks')).dx -
        tester.getTopLeft(find.text('Favourites')).dx;
    expect(gap, lessThan(300));
  });

  testWidgets('swipe deck skips left, completes right and undoes', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    final List<String> events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: YoruTheme(
          colors: settings.resolveColors(platformBrightness: Brightness.dark),
          textStyles: YoruTextStyles.from(),
          cornerRadius: 16,
          animationsEnabled: true,
          floatingBarInset: 0,
          child: Scaffold(
            body: AnimeSwipeDeck(
              entries: const <AnimeLibraryRecord>[
                AnimeLibraryRecord(animeId: 1, category: 'Planned', title: 'A'),
                AnimeLibraryRecord(animeId: 2, category: 'Planned', title: 'B'),
              ],
              client: _offlineAniListClient(),
              onTap: (_) => events.add('tap'),
              onSkip: (e) => events.add('skip ${e.animeId}'),
              onComplete: (e) => events.add('complete ${e.animeId}'),
              onUndo: (e, completed) => events.add('undo ${e.animeId}'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.text('A'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.text('B'), const Offset(600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B'));
    expect(events, <String>['skip 1', 'complete 2', 'undo 2', 'tap']);
  });

  testWidgets('floating navigation reserves space below scroll content', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController(
      initialSettings: AppSettings.defaults().copyWith(
        appearance: const AppearanceSettings(floatingBottomBar: true),
      ),
    );
    await settings.load();
    await tester.pumpWidget(
      YoruApp(settings: settings, aniListClient: _offlineAniListClient()),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(MiuixFloatingNavigationBar), findsOneWidget);
    expect(
      tester
          .widget<MiuixFloatingNavigationBar>(
            find.byType(MiuixFloatingNavigationBar),
          )
          .selectedIndex,
      3,
    );
    expect(find.text('Search settings'), findsOneWidget);
    final Finder allSearchFields = find.byType(TextField, skipOffstage: false);
    expect(allSearchFields, findsOneWidget);
    expect(tester.getRect(allSearchFields).top, greaterThanOrEqualTo(40));
    expect(tester.takeException(), isNull);
  });
}

AniListClient _offlineAniListClient() => AniListClient(
  transport: (String query, Map<String, Object?> variables) async =>
      const GraphQlResponse(
        200,
        '{"data":{"Page":{"pageInfo":{"hasNextPage":false},"media":[]}}}',
      ),
);

AniListClient _sampleAniListClient() => AniListClient(
  transport: (String query, Map<String, Object?> variables) async {
    if (query.contains('Media(id:')) {
      return const GraphQlResponse(
        200,
        '{"data":{"Media":{"id":42,"title":{"romaji":"Test Anime","english":"Test Anime","native":"試験"},"coverImage":{"large":""},"bannerImage":"","description":"Test synopsis","averageScore":87,"genres":["Action"],"status":"RELEASING","format":"TV","season":"FALL","seasonYear":2026,"episodes":12,"duration":24,"studios":{"nodes":[{"name":"Studio"}]},"nextAiringEpisode":{"timeUntilAiring":3600,"episode":4},"streamingEpisodes":[]}}}',
      );
    }
    return const GraphQlResponse(
      200,
      '{"data":{"Page":{"pageInfo":{"hasNextPage":false},"media":[{"id":42,"title":{"romaji":"Test Anime","english":"Test Anime","native":"試験"},"coverImage":{"large":""},"bannerImage":"","description":"Test synopsis","averageScore":87,"genres":["Action"],"status":"RELEASING","format":"TV","season":"FALL","seasonYear":2026,"episodes":12,"duration":24,"studios":{"nodes":[{"name":"Studio"}]},"nextAiringEpisode":{"timeUntilAiring":3600,"episode":4},"streamingEpisodes":[]}]}}}',
    );
  },
);
