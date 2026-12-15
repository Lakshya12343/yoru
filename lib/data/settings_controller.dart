// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';

/// Persists [AppSettings] locally and notifies listeners immediately on any change.
class SettingsController extends ChangeNotifier {
  SettingsController({AppSettings? initialSettings})
    : _settings = initialSettings ?? AppSettings.defaults();

  static const String _storageKey = 'yoru_app_settings_v1';

  AppSettings _settings;
  SharedPreferences? _prefs;

  AppSettings get settings => _settings;
  AppearanceSettings get appearance => _settings.appearance;
  LayoutSettings get layout => _settings.layout;
  PlayerSettings get player => _settings.player;
  LibrarySettings get library => _settings.library;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final String? raw = _prefs?.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _settings = AppSettings.fromJson(decoded);
        notifyListeners();
      }
    } catch (_) {
      // Keep safe defaults if stored JSON is corrupted.
    }
  }

  Future<void> update(
    AppSettings Function(AppSettings current) transform,
  ) async {
    final AppSettings next = transform(_settings);
    if (next == _settings) return;
    _settings = next;
    notifyListeners();
    await _persist();
  }

  Future<void> updateAppearance(
    AppearanceSettings Function(AppearanceSettings current) transform,
  ) {
    return update((s) => s.copyWith(appearance: transform(s.appearance)));
  }

  Future<void> updateLayout(
    LayoutSettings Function(LayoutSettings current) transform,
  ) {
    return update((s) => s.copyWith(layout: transform(s.layout)));
  }

  Future<void> updatePlayer(
    PlayerSettings Function(PlayerSettings current) transform,
  ) {
    return update((s) => s.copyWith(player: transform(s.player)));
  }

  Future<void> updateLibrary(
    LibrarySettings Function(LibrarySettings current) transform,
  ) {
    return update((s) => s.copyWith(library: transform(s.library)));
  }

  Future<void> resetAppearance() =>
      update((s) => s.copyWith(appearance: AppearanceSettings.defaults()));

  Future<void> resetLayout() =>
      update((s) => s.copyWith(layout: LayoutSettings.defaults()));

  Future<void> resetPlayer() =>
      update((s) => s.copyWith(player: PlayerSettings.defaults()));

  Future<void> resetLibrary() =>
      update((s) => s.copyWith(library: LibrarySettings.defaults()));

  Future<void> resetAll() => update((_) => AppSettings.defaults());

  /// Resolves active [YoruColors] using OpenRecorder's ThemeMode logic + optional AMOLED / accent customization.
  YoruColors resolveColors({
    required Brightness platformBrightness,
    ColorScheme? dynamicLight,
    ColorScheme? dynamicDark,
  }) {
    final YoruThemeMode mode = appearance.themeMode;
    final bool resolvedDark = switch (mode) {
      YoruThemeMode.light || YoruThemeMode.monetLight => false,
      YoruThemeMode.dark ||
      YoruThemeMode.monetDark ||
      YoruThemeMode.amoled => true,
      YoruThemeMode.system ||
      YoruThemeMode.monetSystem => platformBrightness == Brightness.dark,
    };

    YoruColors base;
    switch (mode) {
      case YoruThemeMode.light:
        base = YoruColors.light;
      case YoruThemeMode.dark:
        base = YoruColors.dark;
      case YoruThemeMode.amoled:
        base = YoruColors.amoled();
      case YoruThemeMode.system:
        base = resolvedDark ? YoruColors.dark : YoruColors.light;
      case YoruThemeMode.monetSystem:
      case YoruThemeMode.monetLight:
      case YoruThemeMode.monetDark:
        final ColorScheme? systemScheme = resolvedDark
            ? dynamicDark
            : dynamicLight;
        if (systemScheme != null) {
          base = YoruColors.fromMaterialColorScheme(systemScheme);
        } else {
          base = YoruColors.fromMonetSeed(
            seed: appearance.customAccentColor ?? YoruColors.monetFallbackSeed,
            brightness: resolvedDark ? Brightness.dark : Brightness.light,
          );
        }
    }

    final Color? customAccent = appearance.customAccentColor;
    if (customAccent != null) {
      base = base.withAccent(customAccent);
    }
    return base;
  }

  Future<void> _persist() async {
    final SharedPreferences prefs =
        _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_storageKey, jsonEncode(_settings.toJson()));
  }
}
