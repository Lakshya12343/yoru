// SPDX-License-Identifier: GPL-3.0-only

import 'package:dynamic_color/dynamic_color.dart';
import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'data/settings_controller.dart';
import 'data/yoru_audio_handler.dart';
import 'data/anilist_client.dart';
import 'models/app_settings.dart';
import 'models/yoru_theme_tokens.dart';
import 'screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  final SettingsController settings = SettingsController();
  await settings.load();
  final YoruAudioHandler audioHandler =
      await AudioService.init<YoruAudioHandler>(
        builder: () => YoruAudioHandler(
          hardwareDecoding: settings.player.hardwareDecoding,
        ),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.yoru.app.playback',
          androidNotificationChannelName: 'Yoru playback',
          androidNotificationOngoing: true,
        ),
      );
  runApp(YoruApp(settings: settings, audioHandler: audioHandler));
}

class YoruApp extends StatelessWidget {
  const YoruApp({
    super.key,
    required this.settings,
    this.audioHandler,
    this.aniListClient,
  });

  final SettingsController settings;
  final YoruAudioHandler? audioHandler;
  final AniListClient? aniListClient;

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? dynamicLight, ColorScheme? dynamicDark) {
        return AnimatedBuilder(
          animation: settings,
          builder: (BuildContext context, Widget? child) {
            final AppearanceSettings appearance = settings.appearance;
            final YoruColors colors = settings.resolveColors(
              platformBrightness: MediaQuery.platformBrightnessOf(context),
              dynamicLight: dynamicLight,
              dynamicDark: dynamicDark,
            );
            final YoruTextStyles textStyles = YoruTextStyles.from(
              fontFamily: appearance.fontChoice.fontFamily,
              textScale: appearance.textScale * appearance.pageScale / 100,
            );
            return YoruTheme(
              colors: colors,
              textStyles: textStyles,
              cornerRadius: appearance.cornerRadius,
              animationsEnabled: appearance.animationsEnabled,
              floatingBarInset: appearance.floatingBottomBar ? 88 : 0,
              child: MaterialApp(
                title: 'Yoru',
                debugShowCheckedModeBanner: false,
                theme: YoruTheme.toMaterialTheme(colors, textStyles),
                home: AppShell(
                  settings: settings,
                  audioHandler: audioHandler,
                  aniListClient: aniListClient,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
