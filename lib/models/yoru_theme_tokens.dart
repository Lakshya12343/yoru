// SPDX-License-Identifier: GPL-3.0-only
// Color tokens, typography, and metrics reproduced from OpenRecorder (NoneBaiano)
// and compose-miuix-ui 0.9.3.

import 'package:material_ui/material_ui.dart';

/// Exact MIUIX 0.9.3 color scheme tokens used by OpenRecorder.
@immutable
class YoruColors {
  const YoruColors({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.primaryVariant,
    required this.onPrimaryVariant,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.disabledPrimary,
    required this.disabledOnPrimary,
    required this.disabledPrimaryButton,
    required this.disabledOnPrimaryButton,
    required this.disabledPrimarySlider,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryVariant,
    required this.onSecondaryVariant,
    required this.disabledSecondary,
    required this.disabledOnSecondary,
    required this.disabledSecondaryVariant,
    required this.disabledOnSecondaryVariant,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.secondaryContainerVariant,
    required this.onSecondaryContainerVariant,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.tertiaryContainerVariant,
    required this.background,
    required this.onBackground,
    required this.onBackgroundVariant,
    required this.surface,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceSecondary,
    required this.onSurfaceVariantSummary,
    required this.onSurfaceVariantActions,
    required this.disabledOnSurface,
    required this.surfaceContainer,
    required this.onSurfaceContainer,
    required this.onSurfaceContainerVariant,
    required this.surfaceContainerHigh,
    required this.onSurfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurfaceContainerHighest,
    required this.outline,
    required this.dividerLine,
    required this.windowDimming,
    required this.sliderKeyPoint,
    required this.sliderKeyPointForeground,
    required this.sliderBackground,
    this.isDynamic = false,
  });

  final Brightness brightness;
  final Color primary;
  final Color onPrimary;
  final Color primaryVariant;
  final Color onPrimaryVariant;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color disabledPrimary;
  final Color disabledOnPrimary;
  final Color disabledPrimaryButton;
  final Color disabledOnPrimaryButton;
  final Color disabledPrimarySlider;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryVariant;
  final Color onSecondaryVariant;
  final Color disabledSecondary;
  final Color disabledOnSecondary;
  final Color disabledSecondaryVariant;
  final Color disabledOnSecondaryVariant;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color secondaryContainerVariant;
  final Color onSecondaryContainerVariant;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color tertiaryContainerVariant;
  final Color background;
  final Color onBackground;
  final Color onBackgroundVariant;
  final Color surface;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceSecondary;
  final Color onSurfaceVariantSummary;
  final Color onSurfaceVariantActions;
  final Color disabledOnSurface;
  final Color surfaceContainer;
  final Color onSurfaceContainer;
  final Color onSurfaceContainerVariant;
  final Color surfaceContainerHigh;
  final Color onSurfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurfaceContainerHighest;
  final Color outline;
  final Color dividerLine;
  final Color windowDimming;
  final Color sliderKeyPoint;
  final Color sliderKeyPointForeground;
  final Color sliderBackground;
  final bool isDynamic;

  /// Exact MIUIX lightColorScheme() from Colors.kt.
  static const YoruColors light = YoruColors(
    brightness: Brightness.light,
    primary: Color(0xFF3482FF),
    onPrimary: Color(0xFFFFFFFF),
    primaryVariant: Color(0xFF3482FF),
    onPrimaryVariant: Color(0xFFAECDFF),
    error: Color(0xFFE94634),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDF6F4),
    onErrorContainer: Color(0xFF410002),
    disabledPrimary: Color(0xFFC2D9FF),
    disabledOnPrimary: Color(0xFFF3F8FF),
    disabledPrimaryButton: Color(0xFFC2D9FF),
    disabledOnPrimaryButton: Color(0xFFFFFFFF),
    disabledPrimarySlider: Color(0xFFB8CFF5),
    primaryContainer: Color(0xFF5D9BFF),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFFE6E6E6),
    onSecondary: Color(0xFFFFFFFF),
    secondaryVariant: Color(0xFFF0F0F0),
    onSecondaryVariant: Color(0xFF303030),
    disabledSecondary: Color(0xFFF0F0F0),
    disabledOnSecondary: Color(0xFFFCFCFC),
    disabledSecondaryVariant: Color(0xFFF2F2F2),
    disabledOnSecondaryVariant: Color(0xFFB2B2B2),
    secondaryContainer: Color(0xFFF0F0F0),
    onSecondaryContainer: Color(0xFFA9A9A9),
    secondaryContainerVariant: Color(0xFFF0F0F0),
    onSecondaryContainerVariant: Color(0xFFA8A8A8),
    tertiaryContainer: Color(0xFFEAF2FF),
    onTertiaryContainer: Color(0xFF3482FF),
    tertiaryContainerVariant: Color(0xFFEAF2FF),
    background: Color(0xFFFFFFFF),
    onBackground: Color(0xFF000000),
    onBackgroundVariant: Color(0xFF8C93B0),
    surface: Color(0xFFF7F7F7),
    onSurface: Color(0xFF000000),
    surfaceVariant: Color(0xFFFFFFFF),
    onSurfaceSecondary: Color(0xCC000000),
    onSurfaceVariantSummary: Color(0x99000000),
    onSurfaceVariantActions: Color(0x66000000),
    disabledOnSurface: Color(0xFFB2B2B2),
    surfaceContainer: Color(0xFFFFFFFF),
    onSurfaceContainer: Color(0xFF000000),
    onSurfaceContainerVariant: Color(0xFF959595),
    surfaceContainerHigh: Color(0xFFE8E8E8),
    onSurfaceContainerHigh: Color(0xFFA2A2A2),
    surfaceContainerHighest: Color(0xFFE8E8E8),
    onSurfaceContainerHighest: Color(0xFF000000),
    outline: Color(0xFFD9D9D9),
    dividerLine: Color(0xFFE0E0E0),
    windowDimming: Color(0x4D000000),
    sliderKeyPoint: Color(0x4DA3B3CD),
    sliderKeyPointForeground: Color(0xFF6EB5FF),
    sliderBackground: Color(0x0F000000),
  );

  /// Exact MIUIX darkColorScheme() from Colors.kt.
  static const YoruColors dark = YoruColors(
    brightness: Brightness.dark,
    primary: Color(0xFF277AF7),
    onPrimary: Color(0xFFFFFFFF),
    primaryVariant: Color(0xFF0073DD),
    onPrimaryVariant: Color(0xFF99C7F1),
    error: Color(0xFFF12522),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFF2E0603),
    onErrorContainer: Color(0xFFFFDAD6),
    disabledPrimary: Color(0xFF253E64),
    disabledOnPrimary: Color(0xFF677993),
    disabledPrimaryButton: Color(0xFF253E64),
    disabledOnPrimaryButton: Color(0xFF677893),
    disabledPrimarySlider: Color(0xFF44587C),
    primaryContainer: Color(0xFF338FE4),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFF505050),
    onSecondary: Color(0xFFFFFFFF),
    secondaryVariant: Color(0xFF434343),
    onSecondaryVariant: Color(0xFFD9D9D9),
    disabledSecondary: Color(0xFF3F3F3F),
    disabledOnSecondary: Color(0xFF797979),
    disabledSecondaryVariant: Color(0xFF404040),
    disabledOnSecondaryVariant: Color(0xFF707170),
    secondaryContainer: Color(0xFF434343),
    onSecondaryContainer: Color(0xFF7C7C7C),
    secondaryContainerVariant: Color(0xFF4F4F4F),
    onSecondaryContainerVariant: Color(0xFF959595),
    tertiaryContainer: Color(0xFF2B3B54),
    onTertiaryContainer: Color(0xFF4788FF),
    tertiaryContainerVariant: Color(0xFF505050),
    background: Color(0xFF242424),
    onBackground: Color(0xE6FFFFFF),
    onBackgroundVariant: Color(0xFF787E96),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFF2F2F2),
    surfaceVariant: Color(0xFF242424),
    onSurfaceSecondary: Color(0xCCFFFFFF),
    onSurfaceVariantSummary: Color(0x80FFFFFF),
    onSurfaceVariantActions: Color(0x66FFFFFF),
    disabledOnSurface: Color(0xFF666666),
    surfaceContainer: Color(0xFF242424),
    onSurfaceContainer: Color(0xE6FFFFFF),
    onSurfaceContainerVariant: Color(0xFF737373),
    surfaceContainerHigh: Color(0xFF242424),
    onSurfaceContainerHigh: Color(0xFF666666),
    surfaceContainerHighest: Color(0xFF2D2D2D),
    onSurfaceContainerHighest: Color(0xFFE9E9E9),
    outline: Color(0xFF404040),
    dividerLine: Color(0xFF393939),
    windowDimming: Color(0x99000000),
    sliderKeyPoint: Color(0x4D7A8AA6),
    sliderKeyPointForeground: Color(0xFF5DAAFF),
    sliderBackground: Color(0x26FFFFFF),
  );

  /// AMOLED black variant for customization (pure black scaffold + #0E0E0E cards).
  static YoruColors amoled() => dark.copyWith(
    background: const Color(0xFF101010),
    surface: const Color(0xFF000000),
    surfaceVariant: const Color(0xFF0E0E0E),
    surfaceContainer: const Color(0xFF0E0E0E),
    surfaceContainerHigh: const Color(0xFF161616),
    surfaceContainerHighest: const Color(0xFF1E1E1E),
    outline: const Color(0xFF262626),
    dividerLine: const Color(0xFF222222),
  );

  /// Fallback Monet seed used by MIUIX ThemeController.kt when dynamic color is unavailable.
  static const Color monetFallbackSeed = Color(0xFF6750A4);

  /// Reproduces MIUIX MonetMapping.kt `mapMd3RolesToMiuixColorsCommon`.
  factory YoruColors.fromMaterialColorScheme(ColorScheme scheme) {
    final bool isDark = scheme.brightness == Brightness.dark;
    final Color baseSurface = scheme.surface;
    final Color baseSurfaceContainerHigh = scheme.surfaceContainerHigh;

    Color ensureOpaqueOver(Color fg, Color bg) {
      if (fg.a >= 1.0) return fg;
      return Color.alphaBlend(
        fg,
        Color.from(alpha: 1.0, red: bg.r, green: bg.g, blue: bg.b),
      );
    }

    final Color onSurfaceSecondaryOpaque = ensureOpaqueOver(
      scheme.onSurface.withValues(alpha: 0.80),
      baseSurface,
    );
    final Color onSurfaceContainerHighOpaque = ensureOpaqueOver(
      scheme.onSurface.withValues(alpha: 0.80),
      baseSurfaceContainerHigh,
    );
    final Color sliderBg = ensureOpaqueOver(
      scheme.primary.withValues(alpha: 0.20),
      baseSurface,
    );
    final Color disabledPrim = ensureOpaqueOver(
      scheme.primary.withValues(alpha: 0.38),
      baseSurface,
    );
    final Color disabledOnPrim = ensureOpaqueOver(
      scheme.onPrimary.withValues(alpha: 0.38),
      disabledPrim,
    );
    final Color disabledPrimBtn = ensureOpaqueOver(
      scheme.primary.withValues(alpha: 0.38),
      baseSurface,
    );
    final Color disabledOnPrimBtn = ensureOpaqueOver(
      scheme.onPrimary.withValues(alpha: 0.60),
      disabledPrimBtn,
    );
    final Color disabledPrimSlider = ensureOpaqueOver(
      scheme.primary.withValues(alpha: 0.38),
      baseSurface,
    );
    final Color disabledSec = ensureOpaqueOver(
      scheme.outlineVariant.withValues(alpha: 0.50),
      baseSurface,
    );
    final Color disabledOnSec = ensureOpaqueOver(
      scheme.onSurface.withValues(alpha: 0.38),
      disabledSec,
    );
    final Color disabledSecVar = ensureOpaqueOver(
      scheme.surfaceContainerHigh.withValues(alpha: 0.60),
      baseSurface,
    );
    final Color disabledOnSecVar = ensureOpaqueOver(
      scheme.onSurface.withValues(alpha: 0.38),
      disabledSecVar,
    );

    return YoruColors(
      brightness: scheme.brightness,
      primary: scheme.primary,
      onPrimary: scheme.onPrimary,
      primaryVariant: scheme.primaryFixed,
      onPrimaryVariant: scheme.onPrimaryFixed,
      error: scheme.error,
      onError: scheme.onError,
      errorContainer: scheme.errorContainer,
      onErrorContainer: scheme.onErrorContainer,
      disabledPrimary: disabledPrim,
      disabledOnPrimary: disabledOnPrim,
      disabledPrimaryButton: disabledPrimBtn,
      disabledOnPrimaryButton: disabledOnPrimBtn,
      disabledPrimarySlider: disabledPrimSlider,
      primaryContainer: scheme.primaryContainer,
      onPrimaryContainer: scheme.onPrimaryContainer,
      secondary: scheme.outlineVariant,
      onSecondary: scheme.outline,
      secondaryVariant: scheme.surfaceContainerHigh,
      onSecondaryVariant: scheme.onSurface,
      disabledSecondary: disabledSec,
      disabledOnSecondary: disabledOnSec,
      disabledSecondaryVariant: disabledSecVar,
      disabledOnSecondaryVariant: disabledOnSecVar,
      secondaryContainer: scheme.secondaryContainer,
      onSecondaryContainer: scheme.onSecondaryContainer,
      secondaryContainerVariant: scheme.surfaceContainerHighest,
      onSecondaryContainerVariant: scheme.onSurfaceVariant,
      tertiaryContainer: scheme.tertiaryContainer,
      onTertiaryContainer: scheme.onTertiaryContainer,
      tertiaryContainerVariant: scheme.onTertiaryContainer,
      background: scheme.surface,
      onBackground: scheme.onSurface,
      onBackgroundVariant: scheme.primary,
      surface: scheme.surface,
      onSurface: scheme.onSurface,
      surfaceVariant: scheme.surfaceContainerLowest,
      onSurfaceSecondary: onSurfaceSecondaryOpaque,
      onSurfaceVariantSummary: scheme.onSurfaceVariant,
      onSurfaceVariantActions: scheme.onSurfaceVariant,
      disabledOnSurface: scheme.onSurface.withValues(alpha: 0.38),
      surfaceContainer: scheme.surfaceContainer,
      onSurfaceContainer: scheme.onSurface,
      onSurfaceContainerVariant: scheme.onSurfaceVariant,
      surfaceContainerHigh: scheme.surfaceContainerHigh,
      onSurfaceContainerHigh: onSurfaceContainerHighOpaque,
      surfaceContainerHighest: scheme.surfaceContainerHighest,
      onSurfaceContainerHighest: scheme.onSurface,
      outline: scheme.outline,
      dividerLine: scheme.outlineVariant,
      windowDimming: Color.fromRGBO(0, 0, 0, isDark ? 0.60 : 0.30),
      sliderKeyPoint: scheme.primary,
      sliderKeyPointForeground: scheme.surfaceContainerHigh,
      sliderBackground: sliderBg,
      isDynamic: true,
    );
  }

  /// Generates Monet/TonalSpot colors from a seed color when platform dynamic color isn't used.
  factory YoruColors.fromMonetSeed({
    required Color seed,
    required Brightness brightness,
  }) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
    );
    return YoruColors.fromMaterialColorScheme(scheme);
  }

  YoruColors withAccent(Color accent) {
    final Brightness accentBrightness = ThemeData.estimateBrightnessForColor(
      accent,
    );
    final Color onAccent = accentBrightness == Brightness.dark
        ? Colors.white
        : Colors.black;
    final Color disabled = Color.alphaBlend(
      accent.withValues(alpha: 0.38),
      surface,
    );
    final Color tertiaryBg = Color.alphaBlend(
      accent.withValues(alpha: brightness == Brightness.dark ? 0.18 : 0.12),
      surfaceContainer,
    );
    return copyWith(
      primary: accent,
      onPrimary: onAccent,
      primaryVariant: accent,
      primaryContainer: accent,
      onPrimaryContainer: onAccent,
      disabledPrimary: disabled,
      disabledPrimaryButton: disabled,
      disabledPrimarySlider: disabled,
      tertiaryContainer: tertiaryBg,
      onTertiaryContainer: accent,
      sliderKeyPointForeground: accent,
    );
  }

  YoruColors copyWith({
    Brightness? brightness,
    Color? primary,
    Color? onPrimary,
    Color? primaryVariant,
    Color? onPrimaryVariant,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? disabledPrimary,
    Color? disabledOnPrimary,
    Color? disabledPrimaryButton,
    Color? disabledOnPrimaryButton,
    Color? disabledPrimarySlider,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryVariant,
    Color? onSecondaryVariant,
    Color? disabledSecondary,
    Color? disabledOnSecondary,
    Color? disabledSecondaryVariant,
    Color? disabledOnSecondaryVariant,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? secondaryContainerVariant,
    Color? onSecondaryContainerVariant,
    Color? tertiaryContainer,
    Color? onTertiaryContainer,
    Color? tertiaryContainerVariant,
    Color? background,
    Color? onBackground,
    Color? onBackgroundVariant,
    Color? surface,
    Color? onSurface,
    Color? surfaceVariant,
    Color? onSurfaceSecondary,
    Color? onSurfaceVariantSummary,
    Color? onSurfaceVariantActions,
    Color? disabledOnSurface,
    Color? surfaceContainer,
    Color? onSurfaceContainer,
    Color? onSurfaceContainerVariant,
    Color? surfaceContainerHigh,
    Color? onSurfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? onSurfaceContainerHighest,
    Color? outline,
    Color? dividerLine,
    Color? windowDimming,
    Color? sliderKeyPoint,
    Color? sliderKeyPointForeground,
    Color? sliderBackground,
    bool? isDynamic,
  }) {
    return YoruColors(
      brightness: brightness ?? this.brightness,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryVariant: primaryVariant ?? this.primaryVariant,
      onPrimaryVariant: onPrimaryVariant ?? this.onPrimaryVariant,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      disabledPrimary: disabledPrimary ?? this.disabledPrimary,
      disabledOnPrimary: disabledOnPrimary ?? this.disabledOnPrimary,
      disabledPrimaryButton:
          disabledPrimaryButton ?? this.disabledPrimaryButton,
      disabledOnPrimaryButton:
          disabledOnPrimaryButton ?? this.disabledOnPrimaryButton,
      disabledPrimarySlider:
          disabledPrimarySlider ?? this.disabledPrimarySlider,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      secondaryVariant: secondaryVariant ?? this.secondaryVariant,
      onSecondaryVariant: onSecondaryVariant ?? this.onSecondaryVariant,
      disabledSecondary: disabledSecondary ?? this.disabledSecondary,
      disabledOnSecondary: disabledOnSecondary ?? this.disabledOnSecondary,
      disabledSecondaryVariant:
          disabledSecondaryVariant ?? this.disabledSecondaryVariant,
      disabledOnSecondaryVariant:
          disabledOnSecondaryVariant ?? this.disabledOnSecondaryVariant,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      secondaryContainerVariant:
          secondaryContainerVariant ?? this.secondaryContainerVariant,
      onSecondaryContainerVariant:
          onSecondaryContainerVariant ?? this.onSecondaryContainerVariant,
      tertiaryContainer: tertiaryContainer ?? this.tertiaryContainer,
      onTertiaryContainer: onTertiaryContainer ?? this.onTertiaryContainer,
      tertiaryContainerVariant:
          tertiaryContainerVariant ?? this.tertiaryContainerVariant,
      background: background ?? this.background,
      onBackground: onBackground ?? this.onBackground,
      onBackgroundVariant: onBackgroundVariant ?? this.onBackgroundVariant,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      onSurfaceSecondary: onSurfaceSecondary ?? this.onSurfaceSecondary,
      onSurfaceVariantSummary:
          onSurfaceVariantSummary ?? this.onSurfaceVariantSummary,
      onSurfaceVariantActions:
          onSurfaceVariantActions ?? this.onSurfaceVariantActions,
      disabledOnSurface: disabledOnSurface ?? this.disabledOnSurface,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      onSurfaceContainer: onSurfaceContainer ?? this.onSurfaceContainer,
      onSurfaceContainerVariant:
          onSurfaceContainerVariant ?? this.onSurfaceContainerVariant,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      onSurfaceContainerHigh:
          onSurfaceContainerHigh ?? this.onSurfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      onSurfaceContainerHighest:
          onSurfaceContainerHighest ?? this.onSurfaceContainerHighest,
      outline: outline ?? this.outline,
      dividerLine: dividerLine ?? this.dividerLine,
      windowDimming: windowDimming ?? this.windowDimming,
      sliderKeyPoint: sliderKeyPoint ?? this.sliderKeyPoint,
      sliderKeyPointForeground:
          sliderKeyPointForeground ?? this.sliderKeyPointForeground,
      sliderBackground: sliderBackground ?? this.sliderBackground,
      isDynamic: isDynamic ?? this.isDynamic,
    );
  }
}

/// Exact MIUIX TextStyles from TextStyles.kt.
@immutable
class YoruTextStyles {
  const YoruTextStyles({
    required this.main,
    required this.paragraph,
    required this.body1,
    required this.body2,
    required this.button,
    required this.footnote1,
    required this.footnote2,
    required this.headline1,
    required this.headline2,
    required this.subtitle,
    required this.title1,
    required this.title2,
    required this.title3,
    required this.title4,
  });

  final TextStyle main;
  final TextStyle paragraph;
  final TextStyle body1;
  final TextStyle body2;
  final TextStyle button;
  final TextStyle footnote1;
  final TextStyle footnote2;
  final TextStyle headline1;
  final TextStyle headline2;
  final TextStyle subtitle;
  final TextStyle title1;
  final TextStyle title2;
  final TextStyle title3;
  final TextStyle title4;

  static YoruTextStyles from({String? fontFamily, double textScale = 1.0}) {
    TextStyle style(double size, {FontWeight? weight, double? height}) =>
        TextStyle(
          fontFamily: fontFamily,
          fontSize: size * textScale,
          fontWeight: weight,
          height: height,
        );

    return YoruTextStyles(
      main: style(17),
      paragraph: style(17, height: 1.2),
      body1: style(16),
      body2: style(14),
      button: style(17),
      footnote1: style(13),
      footnote2: style(11),
      headline1: style(17),
      headline2: style(16),
      subtitle: style(14, weight: FontWeight.bold),
      title1: style(32),
      title2: style(24),
      title3: style(20),
      title4: style(18),
    );
  }
}

/// Exact layout, spacing, radius, and animation timing constants from OpenRecorder + MIUIX 0.9.3.
abstract final class YoruMetrics {
  // TopAppBarDefaults
  static const double topAppBarCollapsedHeight = 52;
  static const double smallTopAppBarCenterHeight = 50;
  static const double topAppBarTitlePadding = 26;
  static const double topAppBarNavigationIconPadding = 16;
  static const double topAppBarActionIconPadding = 16;
  static const double topAppBarLargeTitleBottomPadding = 4;
  static const double topAppBarSubtitleBottomPadding = 8;
  static const double topAppBarTitleWidthFraction = 0.9;

  // SmallTitleDefaults
  static const EdgeInsets smallTitleMargin = EdgeInsets.symmetric(
    horizontal: 28,
    vertical: 8,
  );

  // CardDefaults & Screen list spacing
  static const double cardCornerRadius = 16;
  static const double cardHorizontalMargin = 12;
  static const double cardBottomMargin = 12;
  static const double listItemBottomMargin = 10;
  static const double listBottomPadding = 28;
  static const double recordingsListBottomPadding = 24;

  // BasicComponentDefaults
  static const double basicComponentMinHeight = 56;
  static const EdgeInsets basicComponentMargin = EdgeInsets.all(16);
  static const double basicComponentSpacer = 8;

  // Switch
  static const double switchTrackWidth = 49;
  static const double switchTrackHeight = 28;
  static const double switchThumbSize = 20;
  static const double switchThumbOffsetOff = 4;
  static const double switchThumbOffsetOn = 25;
  static const double switchPressScale = 1.127;

  // SliderDefaults
  static const double sliderMinHeight = 28;
  static const double sliderKeyPointRadius = 3.855;
  static const double sliderThumbRadiusRatio = 0.72;
  static const double sliderThumbPressScale = 1.127;

  // IconButtonDefaults & ButtonDefaults
  static const double iconButtonMinSize = 40;
  static const double buttonMinWidth = 58;
  static const double buttonMinHeight = 40;
  static const double buttonCornerRadius = 16;
  static const EdgeInsets buttonInsideMargin = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 13,
  );

  // SearchBarDefaults
  static const double searchInputMinHeight = 45;
  static const double searchInputFontSize = 17;
  static const double searchLeadingStartPadding = 16;
  static const double searchLeadingEndPadding = 8;
  static const double searchTrailingStartPadding = 8;
  static const double searchTrailingEndPadding = 16;

  // NavigationBarDefaults
  static const double navBarItemHeight = 64;
  static const double navBarIconSize = 26;
  static const double navBarLabelFontSize = 12;
  static const double navBarIconTopPadding = 8;
  static const double navBarBottomPadding = 8;
  static const double navBarSelectedPressedAlpha = 0.5;
  static const double navBarUnselectedPressedAlpha = 0.6;
  static const double navBarUnselectedAlpha = 0.4;
  static const double dividerThickness = 0.75;

  // RecorderFloatingNavigationBar
  static const double floatingBarHeight = 64;
  static const double floatingBarMaxWidth = 480;
  static const double floatingBarHorizontalPadding = 36;
  static const double floatingBarBottomSpacing = 12;
  static const double floatingBarInnerPadding = 4;
  static const double floatingBarElevation = 3;
  static const double floatingBarIconSize = 24;
  static const double floatingBarIconLabelGap = 2;
  static const double floatingBarIndicatorAlpha = 0.16;
  static const double floatingBarPressScale = 0.94;

  // Popups / Dialogs / BottomSheet / Subpage
  static const double popupCornerRadius = 16;
  static const double popupMinWidth = 200;
  static const double popupMaxWidth = 288;
  static const double popupHorizontalPadding = 20;
  static const double popupFirstLastVerticalPadding = 20;
  static const double popupMiddleVerticalPadding = 12;
  static const double dialogMaxWidth = 420;
  static const double dialogOutsideMargin = 12;
  static const double dialogInsideMargin = 24;
  static const double dialogMinCornerRadius = 32;
  static const double bottomSheetCornerRadius = 28;
  static const double bottomSheetMaxWidth = 640;
  static const double bottomSheetInsideHorizontalMargin = 24;
  static const double subpageCornerRadius = 28;
  static const double subpageParallaxFraction = 0.2;
  static const double subpageDimAmount = 0.5;

  // ProgressIndicators
  static const double linearProgressHeight = 6;
  static const double circularProgressSize = 30;
  static const double circularProgressStrokeWidth = 4;
  static const double infiniteProgressSize = 20;
  static const double infiniteProgressLargeSize = 28;
  static const double infiniteProgressStrokeWidth = 2;
  static const double infiniteProgressDotSize = 2;

  // Durations
  static const Duration subpageTransitionDuration = Duration(milliseconds: 300);
  static const Duration subpageSettleDuration = Duration(milliseconds: 180);
  static const Duration statusColorDuration = Duration(milliseconds: 220);
  static const Duration selectionColorDuration = Duration(milliseconds: 180);
  static const Duration statusContentInDuration = Duration(milliseconds: 180);
  static const Duration statusContentInDelay = Duration(milliseconds: 40);
  static const Duration statusContentOutDuration = Duration(milliseconds: 120);
  static const Duration popupAlphaEnterDuration = Duration(milliseconds: 200);
  static const Duration popupAlphaExitDuration = Duration(milliseconds: 150);
  static const Duration popupDimEnterDuration = Duration(milliseconds: 300);
  static const Duration popupDimExitDuration = Duration(milliseconds: 150);
  static const Duration dialogExitDuration = Duration(milliseconds: 260);
  static const Duration dialogDimEnterDuration = Duration(milliseconds: 300);
  static const Duration dialogDimExitDuration = Duration(milliseconds: 250);
  static const Duration infiniteProgressRotationDuration = Duration(
    milliseconds: 800,
  );
}

/// Provides [YoruColors], [YoruTextStyles], effective corner radius, and animations flag down the tree.
class YoruTheme extends InheritedWidget {
  const YoruTheme({
    super.key,
    required this.colors,
    required this.textStyles,
    required this.cornerRadius,
    required this.animationsEnabled,
    required this.floatingBarInset,
    required super.child,
  });

  final YoruColors colors;
  final YoruTextStyles textStyles;
  final double cornerRadius;
  final bool animationsEnabled;
  final double floatingBarInset;

  static YoruTheme of(BuildContext context) {
    final YoruTheme? theme = context
        .dependOnInheritedWidgetOfExactType<YoruTheme>();
    assert(theme != null, 'YoruTheme not found in widget tree');
    return theme!;
  }

  static YoruColors colorsOf(BuildContext context) => of(context).colors;
  static YoruTextStyles textStylesOf(BuildContext context) =>
      of(context).textStyles;

  YoruTheme copyWith({
    YoruColors? colors,
    YoruTextStyles? textStyles,
    double? cornerRadius,
    bool? animationsEnabled,
    double? floatingBarInset,
    Widget? child,
  }) {
    return YoruTheme(
      colors: colors ?? this.colors,
      textStyles: textStyles ?? this.textStyles,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      floatingBarInset: floatingBarInset ?? this.floatingBarInset,
      child: child ?? this.child,
    );
  }

  @override
  bool updateShouldNotify(YoruTheme oldWidget) {
    return colors != oldWidget.colors ||
        textStyles != oldWidget.textStyles ||
        cornerRadius != oldWidget.cornerRadius ||
        animationsEnabled != oldWidget.animationsEnabled ||
        floatingBarInset != oldWidget.floatingBarInset;
  }

  /// Builds a matching Flutter [ThemeData] so Material text fields, selections, and system dialogs stay consistent.
  static ThemeData toMaterialTheme(
    YoruColors colors,
    YoruTextStyles textStyles,
  ) {
    final ColorScheme colorScheme = ColorScheme(
      brightness: colors.brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.secondary,
      onSecondary: colors.onSecondary,
      error: colors.error,
      onError: colors.onError,
      surface: colors.surface,
      onSurface: colors.onSurface,
      surfaceContainerHighest: colors.surfaceContainerHighest,
      surfaceContainerHigh: colors.surfaceContainerHigh,
      surfaceContainer: colors.surfaceContainer,
      outline: colors.outline,
      outlineVariant: colors.dividerLine,
      primaryContainer: colors.primaryContainer,
      onPrimaryContainer: colors.onPrimaryContainer,
      secondaryContainer: colors.secondaryContainer,
      onSecondaryContainer: colors.onSecondaryContainer,
      tertiaryContainer: colors.tertiaryContainer,
      onTertiaryContainer: colors.onTertiaryContainer,
      errorContainer: colors.errorContainer,
      onErrorContainer: colors.onErrorContainer,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: colors.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.surface,
      dividerColor: colors.dividerLine,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textTheme: TextTheme(
        displaySmall: textStyles.title1.copyWith(color: colors.onSurface),
        headlineMedium: textStyles.title2.copyWith(color: colors.onSurface),
        titleLarge: textStyles.title3.copyWith(color: colors.onSurface),
        titleMedium: textStyles.headline1.copyWith(color: colors.onSurface),
        bodyLarge: textStyles.body1.copyWith(color: colors.onSurface),
        bodyMedium: textStyles.body2.copyWith(
          color: colors.onSurfaceVariantSummary,
        ),
        labelLarge: textStyles.button.copyWith(color: colors.onPrimary),
      ),
    );
  }
}
