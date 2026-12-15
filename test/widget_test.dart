// SPDX-License-Identifier: GPL-3.0-only

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoru/data/settings_controller.dart';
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
