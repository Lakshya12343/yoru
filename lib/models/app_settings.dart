// SPDX-License-Identifier: GPL-3.0-only

import 'package:material_ui/material_ui.dart';
import 'yoru_theme_tokens.dart';

/// Matches OpenRecorder ThemeMode indices (0..5) plus optional AMOLED Black (6).
enum YoruThemeMode {
  system(0, 'Follow system'),
  light(1, 'Light'),
  dark(2, 'Dark'),
  monetSystem(3, 'Follow system (Monet)'),
  monetLight(4, 'Light (Monet)'),
  monetDark(5, 'Dark (Monet)'),
  amoled(6, 'AMOLED Black');

  const YoruThemeMode(this.id, this.label);
  final int id;
  final String label;

  static YoruThemeMode fromId(int? id) {
    return YoruThemeMode.values.firstWhere(
      (mode) => mode.id == id,
      orElse: () => YoruThemeMode.system,
    );
  }
}

enum YoruTabId {
  home('home', 'Home'),
  search('search', 'Search'),
  library('library', 'Library'),
  settings('settings', 'Settings');

  const YoruTabId(this.id, this.label);
  final String id;
  final String label;

  static YoruTabId fromId(String? id) {
    return YoruTabId.values.firstWhere(
      (tab) => tab.id == id,
      orElse: () => YoruTabId.home,
    );
  }
}

enum YoruHomeSection {
  featured('featured', 'Featured'),
  continueWatching('continue_watching', 'Continue watching'),
  trending('trending', 'Trending'),
  popular('popular', 'Popular'),
  airingNow('airing_now', 'Airing now');

  const YoruHomeSection(this.id, this.label);
  final String id;
  final String label;
}

enum YoruDetailSection {
  banner('banner', 'Banner & Header'),
  actions('actions', 'Watch & Library'),
  metadata('metadata', 'Info & Next Episode'),
  synopsis('synopsis', 'Synopsis'),
  genres('genres', 'Genres'),
  episodes('episodes', 'Local Episodes');

  const YoruDetailSection(this.id, this.label);
  final String id;
  final String label;
}

enum PosterSize {
  small('small', 'Small', 108),
  medium('medium', 'Medium', 128),
  large('large', 'Large', 152);

  const PosterSize(this.id, this.label, this.cardWidth);
  final String id;
  final String label;
  final double cardWidth;

  static PosterSize fromId(String? id) {
    return PosterSize.values.firstWhere(
      (s) => s.id == id,
      orElse: () => PosterSize.medium,
    );
  }
}

enum LibraryViewMode {
  grid('grid', 'Grid'),
  list('list', 'List');

  const LibraryViewMode(this.id, this.label);
  final String id;
  final String label;

  static LibraryViewMode fromId(String? id) {
    return LibraryViewMode.values.firstWhere(
      (v) => v.id == id,
      orElse: () => LibraryViewMode.grid,
    );
  }
}

enum YoruFontChoice {
  system('system', 'System default', null),
  sans('sans', 'Clean Sans', 'sans-serif'),
  serif('serif', 'Serif', 'serif'),
  monospace('monospace', 'Monospace', 'monospace');

  const YoruFontChoice(this.id, this.label, this.fontFamily);
  final String id;
  final String label;
  final String? fontFamily;

  static YoruFontChoice fromId(String? id) {
    return YoruFontChoice.values.firstWhere(
      (f) => f.id == id,
      orElse: () => YoruFontChoice.system,
    );
  }
}

enum PlayerButtonSlot {
  topBar('top', 'Top bar'),
  bottomBar('bottom', 'Bottom bar'),
  hidden('hidden', 'Hidden');

  const PlayerButtonSlot(this.id, this.label);
  final String id;
  final String label;

  static PlayerButtonSlot fromId(String? id) {
    return PlayerButtonSlot.values.firstWhere(
      (s) => s.id == id,
      orElse: () => PlayerButtonSlot.bottomBar,
    );
  }
}

@immutable
class AppearanceSettings {
  const AppearanceSettings({
    this.themeMode = YoruThemeMode.system,
    this.customAccentArgb,
    this.fontChoice = YoruFontChoice.system,
    this.pageScale = 100,
    this.textScale = 1.0,
    this.posterSize = PosterSize.medium,
    this.libraryViewMode = LibraryViewMode.grid,
    this.cornerRadius = YoruMetrics.cardCornerRadius,
    this.animationsEnabled = true,
    this.enablePredictiveBack = false,
    this.floatingBottomBar = false,
  });

  final YoruThemeMode themeMode;
  final int? customAccentArgb;
  final YoruFontChoice fontChoice;
  final int pageScale; // 90..110 (OpenRecorder exact range)
  final double textScale; // 0.85..1.30
  final PosterSize posterSize;
  final LibraryViewMode libraryViewMode;
  final double cornerRadius; // 0..24 (default 16 matching MIUIX CardDefaults)
  final bool animationsEnabled;
  final bool enablePredictiveBack;
  final bool floatingBottomBar;

  factory AppearanceSettings.defaults() => const AppearanceSettings();

  Color? get customAccentColor =>
      customAccentArgb == null ? null : Color(customAccentArgb!);

  AppearanceSettings copyWith({
    YoruThemeMode? themeMode,
    int? customAccentArgb,
    bool clearCustomAccent = false,
    YoruFontChoice? fontChoice,
    int? pageScale,
    double? textScale,
    PosterSize? posterSize,
    LibraryViewMode? libraryViewMode,
    double? cornerRadius,
    bool? animationsEnabled,
    bool? enablePredictiveBack,
    bool? floatingBottomBar,
  }) {
    return AppearanceSettings(
      themeMode: themeMode ?? this.themeMode,
      customAccentArgb: clearCustomAccent
          ? null
          : (customAccentArgb ?? this.customAccentArgb),
      fontChoice: fontChoice ?? this.fontChoice,
      pageScale: (pageScale ?? this.pageScale).clamp(90, 110),
      textScale: (textScale ?? this.textScale).clamp(0.85, 1.30),
      posterSize: posterSize ?? this.posterSize,
      libraryViewMode: libraryViewMode ?? this.libraryViewMode,
      cornerRadius: (cornerRadius ?? this.cornerRadius).clamp(0.0, 24.0),
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      enablePredictiveBack: enablePredictiveBack ?? this.enablePredictiveBack,
      floatingBottomBar: floatingBottomBar ?? this.floatingBottomBar,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'themeMode': themeMode.id,
    'customAccentArgb': customAccentArgb,
    'fontChoice': fontChoice.id,
    'pageScale': pageScale,
    'textScale': textScale,
    'posterSize': posterSize.id,
    'libraryViewMode': libraryViewMode.id,
    'cornerRadius': cornerRadius,
    'animationsEnabled': animationsEnabled,
    'enablePredictiveBack': enablePredictiveBack,
    'floatingBottomBar': floatingBottomBar,
  };

  factory AppearanceSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return AppearanceSettings.defaults();
    return AppearanceSettings(
      themeMode: YoruThemeMode.fromId(json['themeMode'] as int?),
      customAccentArgb: json['customAccentArgb'] as int?,
      fontChoice: YoruFontChoice.fromId(json['fontChoice'] as String?),
      pageScale: ((json['pageScale'] as num?)?.toInt() ?? 100).clamp(90, 110),
      textScale: ((json['textScale'] as num?)?.toDouble() ?? 1.0).clamp(
        0.85,
        1.30,
      ),
      posterSize: PosterSize.fromId(json['posterSize'] as String?),
      libraryViewMode: LibraryViewMode.fromId(
        json['libraryViewMode'] as String?,
      ),
      cornerRadius:
          ((json['cornerRadius'] as num?)?.toDouble() ??
                  YoruMetrics.cardCornerRadius)
              .clamp(0.0, 24.0),
      animationsEnabled: json['animationsEnabled'] as bool? ?? true,
      enablePredictiveBack: json['enablePredictiveBack'] as bool? ?? false,
      floatingBottomBar: json['floatingBottomBar'] as bool? ?? false,
    );
  }
}

@immutable
class LayoutSettings {
  const LayoutSettings({
    this.startTab = YoruTabId.home,
    this.tabOrder = const <String>['home', 'search', 'library', 'settings'],
    this.hiddenTabs = const <String>[],
    this.homeRowOrder = const <String>[
      'featured',
      'continue_watching',
      'trending',
      'popular',
      'airing_now',
    ],
    this.hiddenHomeRows = const <String>[],
    this.detailSectionOrder = const <String>[
      'banner',
      'actions',
      'metadata',
      'synopsis',
      'genres',
      'episodes',
    ],
  });

  final YoruTabId startTab;
  final List<String> tabOrder;
  final List<String> hiddenTabs;
  final List<String> homeRowOrder;
  final List<String> hiddenHomeRows;
  final List<String> detailSectionOrder;

  factory LayoutSettings.defaults() => const LayoutSettings();

  List<YoruTabId> get visibleTabs {
    final Set<String> hidden = hiddenTabs.toSet();
    final List<YoruTabId> tabs = tabOrder
        .where((id) => !hidden.contains(id) || id == YoruTabId.settings.id)
        .map(YoruTabId.fromId)
        .toList();
    if (!tabs.contains(YoruTabId.settings)) {
      tabs.add(YoruTabId.settings);
    }
    return tabs;
  }

  LayoutSettings copyWith({
    YoruTabId? startTab,
    List<String>? tabOrder,
    List<String>? hiddenTabs,
    List<String>? homeRowOrder,
    List<String>? hiddenHomeRows,
    List<String>? detailSectionOrder,
  }) {
    return LayoutSettings(
      startTab: startTab ?? this.startTab,
      tabOrder: tabOrder ?? this.tabOrder,
      hiddenTabs: hiddenTabs ?? this.hiddenTabs,
      homeRowOrder: homeRowOrder ?? this.homeRowOrder,
      hiddenHomeRows: hiddenHomeRows ?? this.hiddenHomeRows,
      detailSectionOrder: detailSectionOrder ?? this.detailSectionOrder,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'startTab': startTab.id,
    'tabOrder': tabOrder,
    'hiddenTabs': hiddenTabs,
    'homeRowOrder': homeRowOrder,
    'hiddenHomeRows': hiddenHomeRows,
    'detailSectionOrder': detailSectionOrder,
  };

  factory LayoutSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return LayoutSettings.defaults();
    List<String> readStringList(String key, List<String> fallback) {
      final dynamic raw = json[key];
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return fallback;
    }

    const LayoutSettings d = LayoutSettings();
    return LayoutSettings(
      startTab: YoruTabId.fromId(json['startTab'] as String?),
      tabOrder: readStringList('tabOrder', d.tabOrder),
      hiddenTabs: readStringList('hiddenTabs', d.hiddenTabs),
      homeRowOrder: readStringList('homeRowOrder', d.homeRowOrder),
      hiddenHomeRows: readStringList('hiddenHomeRows', d.hiddenHomeRows),
      detailSectionOrder: readStringList(
        'detailSectionOrder',
        d.detailSectionOrder,
      ),
    );
  }
}

@immutable
class PlayerSettings {
  const PlayerSettings({
    this.hardwareDecoding = true,
    this.doubleTapSeekEnabled = true,
    this.seekLengthSeconds = 10,
    this.brightnessSwipeEnabled = true,
    this.volumeSwipeEnabled = true,
    this.scrubSwipeEnabled = true,
    this.gestureSensitivity = 1.0,
    this.holdSpeedEnabled = true,
    this.holdSpeed = 2.0,
    this.pinchZoomEnabled = true,
    this.fitMode = 'contain',
    this.skipIntroSeconds = 85,
    this.autoplayNext = true,
    this.autoplayCountdownSeconds = 5,
    this.watchedThresholdPercent = 90,
    this.backgroundAudio = true,
    this.systemPipEnabled = false,
    this.subtitleFont = 'sans-serif',
    this.subtitleSize = 44.0,
    this.subtitleColorArgb = 0xFFFFFFFF,
    this.subtitleOutlineColorArgb = 0xFF000000,
    this.subtitleOutlineSize = 2.5,
    this.subtitleBackgroundOpacity = 0.0,
    this.subtitlePosition = 96,
    this.subtitleDelaySeconds = 0.0,
    this.overrideAssStyles = false,
    this.buttonSlots = const <String, String>{
      'lock': 'top',
      'pip': 'top',
      'screenshot': 'top',
      'aspect': 'bottom',
      'speed': 'bottom',
      'audio': 'bottom',
      'subtitles': 'bottom',
    },
  });

  final bool hardwareDecoding;
  final bool doubleTapSeekEnabled;
  final int seekLengthSeconds;
  final bool brightnessSwipeEnabled;
  final bool volumeSwipeEnabled;
  final bool scrubSwipeEnabled;
  final double gestureSensitivity;
  final bool holdSpeedEnabled;
  final double holdSpeed;
  final bool pinchZoomEnabled;
  final String fitMode;
  final int skipIntroSeconds;
  final bool autoplayNext;
  final int autoplayCountdownSeconds;
  final int watchedThresholdPercent;
  final bool backgroundAudio;
  final bool systemPipEnabled;
  final String subtitleFont;
  final double subtitleSize;
  final int subtitleColorArgb;
  final int subtitleOutlineColorArgb;
  final double subtitleOutlineSize;
  final double subtitleBackgroundOpacity;
  final int subtitlePosition;
  final double subtitleDelaySeconds;
  final bool overrideAssStyles;
  final Map<String, String> buttonSlots;

  factory PlayerSettings.defaults() => const PlayerSettings();

  PlayerButtonSlot slotFor(String buttonKey) =>
      PlayerButtonSlot.fromId(buttonSlots[buttonKey]);

  PlayerSettings copyWith({
    bool? hardwareDecoding,
    bool? doubleTapSeekEnabled,
    int? seekLengthSeconds,
    bool? brightnessSwipeEnabled,
    bool? volumeSwipeEnabled,
    bool? scrubSwipeEnabled,
    double? gestureSensitivity,
    bool? holdSpeedEnabled,
    double? holdSpeed,
    bool? pinchZoomEnabled,
    String? fitMode,
    int? skipIntroSeconds,
    bool? autoplayNext,
    int? autoplayCountdownSeconds,
    int? watchedThresholdPercent,
    bool? backgroundAudio,
    bool? systemPipEnabled,
    String? subtitleFont,
    double? subtitleSize,
    int? subtitleColorArgb,
    int? subtitleOutlineColorArgb,
    double? subtitleOutlineSize,
    double? subtitleBackgroundOpacity,
    int? subtitlePosition,
    double? subtitleDelaySeconds,
    bool? overrideAssStyles,
    Map<String, String>? buttonSlots,
  }) {
    return PlayerSettings(
      hardwareDecoding: hardwareDecoding ?? this.hardwareDecoding,
      doubleTapSeekEnabled: doubleTapSeekEnabled ?? this.doubleTapSeekEnabled,
      seekLengthSeconds: (seekLengthSeconds ?? this.seekLengthSeconds).clamp(
        5,
        60,
      ),
      brightnessSwipeEnabled:
          brightnessSwipeEnabled ?? this.brightnessSwipeEnabled,
      volumeSwipeEnabled: volumeSwipeEnabled ?? this.volumeSwipeEnabled,
      scrubSwipeEnabled: scrubSwipeEnabled ?? this.scrubSwipeEnabled,
      gestureSensitivity: (gestureSensitivity ?? this.gestureSensitivity).clamp(
        0.3,
        2.0,
      ),
      holdSpeedEnabled: holdSpeedEnabled ?? this.holdSpeedEnabled,
      holdSpeed: (holdSpeed ?? this.holdSpeed).clamp(1.25, 3.0),
      pinchZoomEnabled: pinchZoomEnabled ?? this.pinchZoomEnabled,
      fitMode: fitMode ?? this.fitMode,
      skipIntroSeconds: (skipIntroSeconds ?? this.skipIntroSeconds).clamp(
        10,
        150,
      ),
      autoplayNext: autoplayNext ?? this.autoplayNext,
      autoplayCountdownSeconds:
          (autoplayCountdownSeconds ?? this.autoplayCountdownSeconds).clamp(
            1,
            15,
          ),
      watchedThresholdPercent:
          (watchedThresholdPercent ?? this.watchedThresholdPercent).clamp(
            70,
            99,
          ),
      backgroundAudio: backgroundAudio ?? this.backgroundAudio,
      systemPipEnabled: systemPipEnabled ?? this.systemPipEnabled,
      subtitleFont: subtitleFont ?? this.subtitleFont,
      subtitleSize: (subtitleSize ?? this.subtitleSize).clamp(18.0, 80.0),
      subtitleColorArgb: subtitleColorArgb ?? this.subtitleColorArgb,
      subtitleOutlineColorArgb:
          subtitleOutlineColorArgb ?? this.subtitleOutlineColorArgb,
      subtitleOutlineSize: (subtitleOutlineSize ?? this.subtitleOutlineSize)
          .clamp(0.0, 6.0),
      subtitleBackgroundOpacity:
          (subtitleBackgroundOpacity ?? this.subtitleBackgroundOpacity).clamp(
            0.0,
            1.0,
          ),
      subtitlePosition: (subtitlePosition ?? this.subtitlePosition).clamp(
        50,
        100,
      ),
      subtitleDelaySeconds: (subtitleDelaySeconds ?? this.subtitleDelaySeconds)
          .clamp(-10.0, 10.0),
      overrideAssStyles: overrideAssStyles ?? this.overrideAssStyles,
      buttonSlots: buttonSlots ?? this.buttonSlots,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'hardwareDecoding': hardwareDecoding,
    'doubleTapSeekEnabled': doubleTapSeekEnabled,
    'seekLengthSeconds': seekLengthSeconds,
    'brightnessSwipeEnabled': brightnessSwipeEnabled,
    'volumeSwipeEnabled': volumeSwipeEnabled,
    'scrubSwipeEnabled': scrubSwipeEnabled,
    'gestureSensitivity': gestureSensitivity,
    'holdSpeedEnabled': holdSpeedEnabled,
    'holdSpeed': holdSpeed,
    'pinchZoomEnabled': pinchZoomEnabled,
    'fitMode': fitMode,
    'skipIntroSeconds': skipIntroSeconds,
    'autoplayNext': autoplayNext,
    'autoplayCountdownSeconds': autoplayCountdownSeconds,
    'watchedThresholdPercent': watchedThresholdPercent,
    'backgroundAudio': backgroundAudio,
    'systemPipEnabled': systemPipEnabled,
    'subtitleFont': subtitleFont,
    'subtitleSize': subtitleSize,
    'subtitleColorArgb': subtitleColorArgb,
    'subtitleOutlineColorArgb': subtitleOutlineColorArgb,
    'subtitleOutlineSize': subtitleOutlineSize,
    'subtitleBackgroundOpacity': subtitleBackgroundOpacity,
    'subtitlePosition': subtitlePosition,
    'subtitleDelaySeconds': subtitleDelaySeconds,
    'overrideAssStyles': overrideAssStyles,
    'buttonSlots': buttonSlots,
  };

  factory PlayerSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return PlayerSettings.defaults();
    const PlayerSettings d = PlayerSettings();
    final Map<String, String> slots = Map<String, String>.from(d.buttonSlots);
    if (json['buttonSlots'] is Map) {
      (json['buttonSlots'] as Map).forEach((dynamic k, dynamic v) {
        slots[k.toString()] = v.toString();
      });
    }
    return PlayerSettings(
      hardwareDecoding: json['hardwareDecoding'] as bool? ?? d.hardwareDecoding,
      doubleTapSeekEnabled:
          json['doubleTapSeekEnabled'] as bool? ?? d.doubleTapSeekEnabled,
      seekLengthSeconds:
          ((json['seekLengthSeconds'] as num?)?.toInt() ?? d.seekLengthSeconds)
              .clamp(5, 60),
      brightnessSwipeEnabled:
          json['brightnessSwipeEnabled'] as bool? ?? d.brightnessSwipeEnabled,
      volumeSwipeEnabled:
          json['volumeSwipeEnabled'] as bool? ?? d.volumeSwipeEnabled,
      scrubSwipeEnabled:
          json['scrubSwipeEnabled'] as bool? ?? d.scrubSwipeEnabled,
      gestureSensitivity:
          ((json['gestureSensitivity'] as num?)?.toDouble() ??
                  d.gestureSensitivity)
              .clamp(0.3, 2.0),
      holdSpeedEnabled: json['holdSpeedEnabled'] as bool? ?? d.holdSpeedEnabled,
      holdSpeed: ((json['holdSpeed'] as num?)?.toDouble() ?? d.holdSpeed).clamp(
        1.25,
        3.0,
      ),
      pinchZoomEnabled: json['pinchZoomEnabled'] as bool? ?? d.pinchZoomEnabled,
      fitMode:
          const <String>['contain', 'cover', 'fill'].contains(json['fitMode'])
          ? json['fitMode'] as String
          : d.fitMode,
      skipIntroSeconds:
          ((json['skipIntroSeconds'] as num?)?.toInt() ?? d.skipIntroSeconds)
              .clamp(10, 150),
      autoplayNext: json['autoplayNext'] as bool? ?? d.autoplayNext,
      autoplayCountdownSeconds:
          ((json['autoplayCountdownSeconds'] as num?)?.toInt() ??
                  d.autoplayCountdownSeconds)
              .clamp(1, 15),
      watchedThresholdPercent:
          ((json['watchedThresholdPercent'] as num?)?.toInt() ??
                  d.watchedThresholdPercent)
              .clamp(70, 99),
      backgroundAudio: json['backgroundAudio'] as bool? ?? d.backgroundAudio,
      systemPipEnabled: json['systemPipEnabled'] as bool? ?? d.systemPipEnabled,
      subtitleFont: json['subtitleFont'] as String? ?? d.subtitleFont,
      subtitleSize:
          ((json['subtitleSize'] as num?)?.toDouble() ?? d.subtitleSize).clamp(
            18.0,
            80.0,
          ),
      subtitleColorArgb:
          (json['subtitleColorArgb'] as int?) ?? d.subtitleColorArgb,
      subtitleOutlineColorArgb:
          (json['subtitleOutlineColorArgb'] as int?) ??
          d.subtitleOutlineColorArgb,
      subtitleOutlineSize:
          ((json['subtitleOutlineSize'] as num?)?.toDouble() ??
                  d.subtitleOutlineSize)
              .clamp(0.0, 6.0),
      subtitleBackgroundOpacity:
          ((json['subtitleBackgroundOpacity'] as num?)?.toDouble() ??
                  d.subtitleBackgroundOpacity)
              .clamp(0.0, 1.0),
      subtitlePosition:
          ((json['subtitlePosition'] as num?)?.toInt() ?? d.subtitlePosition)
              .clamp(50, 100),
      subtitleDelaySeconds:
          ((json['subtitleDelaySeconds'] as num?)?.toDouble() ??
                  d.subtitleDelaySeconds)
              .clamp(-10.0, 10.0),
      overrideAssStyles:
          json['overrideAssStyles'] as bool? ?? d.overrideAssStyles,
      buttonSlots: slots,
    );
  }
}

@immutable
class LibrarySettings {
  const LibrarySettings({
    this.customCategories = const <String>[],
    this.localFolderPaths = const <String>[],
    this.excludeAdultContent = true,
    this.preferEnglishTitles = true,
  });

  final List<String> customCategories;
  final List<String> localFolderPaths;
  final bool excludeAdultContent;
  final bool preferEnglishTitles;

  static const List<String> defaultCategories = <String>[
    'Watching',
    'Planned',
    'Completed',
    'Dropped',
  ];

  List<String> get allCategories => <String>[
    ...defaultCategories,
    ...customCategories,
  ];

  factory LibrarySettings.defaults() => const LibrarySettings();

  LibrarySettings copyWith({
    List<String>? customCategories,
    List<String>? localFolderPaths,
    bool? excludeAdultContent,
    bool? preferEnglishTitles,
  }) {
    return LibrarySettings(
      customCategories: customCategories ?? this.customCategories,
      localFolderPaths: localFolderPaths ?? this.localFolderPaths,
      excludeAdultContent: excludeAdultContent ?? this.excludeAdultContent,
      preferEnglishTitles: preferEnglishTitles ?? this.preferEnglishTitles,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'customCategories': customCategories,
    'localFolderPaths': localFolderPaths,
    'excludeAdultContent': excludeAdultContent,
    'preferEnglishTitles': preferEnglishTitles,
  };

  factory LibrarySettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return LibrarySettings.defaults();
    List<String> readStrings(String key) {
      final dynamic raw = json[key];
      if (raw is List) return raw.map((e) => e.toString()).toList();
      return const <String>[];
    }

    return LibrarySettings(
      customCategories: readStrings('customCategories'),
      localFolderPaths: readStrings('localFolderPaths'),
      excludeAdultContent: json['excludeAdultContent'] as bool? ?? true,
      preferEnglishTitles: json['preferEnglishTitles'] as bool? ?? true,
    );
  }
}

/// Central immutable settings model for the entire Yoru app.
@immutable
class AppSettings {
  const AppSettings({
    this.appearance = const AppearanceSettings(),
    this.layout = const LayoutSettings(),
    this.player = const PlayerSettings(),
    this.library = const LibrarySettings(),
  });

  final AppearanceSettings appearance;
  final LayoutSettings layout;
  final PlayerSettings player;
  final LibrarySettings library;

  factory AppSettings.defaults() => const AppSettings();

  AppSettings copyWith({
    AppearanceSettings? appearance,
    LayoutSettings? layout,
    PlayerSettings? player,
    LibrarySettings? library,
  }) {
    return AppSettings(
      appearance: appearance ?? this.appearance,
      layout: layout ?? this.layout,
      player: player ?? this.player,
      library: library ?? this.library,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'version': 1,
    'appearance': appearance.toJson(),
    'layout': layout.toJson(),
    'player': player.toJson(),
    'library': library.toJson(),
  };

  factory AppSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return AppSettings.defaults();
    return AppSettings(
      appearance: AppearanceSettings.fromJson(
        json['appearance'] as Map<String, dynamic>?,
      ),
      layout: LayoutSettings.fromJson(json['layout'] as Map<String, dynamic>?),
      player: PlayerSettings.fromJson(json['player'] as Map<String, dynamic>?),
      library: LibrarySettings.fromJson(
        json['library'] as Map<String, dynamic>?,
      ),
    );
  }
}
