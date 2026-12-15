// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoru/data/settings_controller.dart';
import 'package:yoru/data/recent_videos_store.dart';
import 'package:yoru/data/playback_continuity.dart';
import 'package:yoru/main.dart';
import 'package:yoru/models/app_settings.dart';
import 'package:yoru/widgets/miuix_navigation_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('sibling episodes are naturally sorted for autoplay', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'yoru-episodes-',
    );
    try {
      for (final String name in <String>[
        'Show Episode 10.mkv',
        'Show Episode 2.mkv',
        'Show Episode 1.mkv',
      ]) {
        await File('${directory.path}/$name').create();
      }
      final List<String> episodes = await findSiblingEpisodes(
        '${directory.path}/Show Episode 2.mkv',
      );
      expect(
        episodes.map((String path) => File(path).uri.pathSegments.last),
        <String>[
          'Show Episode 1.mkv',
          'Show Episode 2.mkv',
          'Show Episode 10.mkv',
        ],
      );
    } finally {
      await directory.delete(recursive: true);
    }
  });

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

  testWidgets('home shows videos saved in recent history', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'yoru_recent_videos_v1': <String>['/videos/episode-one.mkv'],
    });
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(YoruApp(settings: settings));
    await tester.pumpAndSettle();

    expect(find.text('Recent videos'), findsOneWidget);
    expect(find.text('episode-one.mkv'), findsOneWidget);
  });

  testWidgets('app shell shows Yoru tabs and searchable settings', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController();
    await settings.load();
    await tester.pumpWidget(YoruApp(settings: settings));

    expect(find.text('Yoru'), findsWidgets);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Search settings'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'animations');
    await tester.pumpAndSettle();
    expect(find.text('Animations'), findsOneWidget);
    expect(find.text('Corner roundness'), findsNothing);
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
    await tester.pumpWidget(YoruApp(settings: settings));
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
