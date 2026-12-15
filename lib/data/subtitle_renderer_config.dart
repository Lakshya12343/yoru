// SPDX-License-Identifier: GPL-3.0-only

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../models/app_settings.dart';

/// Maps Yoru's persisted subtitle controls to media_kit's Flutter subtitle
/// overlay and its libmpv subtitle properties.
class SubtitleRendererConfig {
  const SubtitleRendererConfig._();

  static SubtitleViewConfiguration flutterView(
    PlayerSettings settings, {
    required double viewportHeight,
  }) {
    final double outline = settings.subtitleOutlineSize;
    final List<Shadow> outlineShadows = outline <= 0
        ? const <Shadow>[]
        : List<Shadow>.generate(8, (int index) {
            final double angle = index * math.pi / 4;
            return Shadow(
              color: Color(settings.subtitleOutlineColorArgb),
              offset: Offset(
                math.cos(angle) * outline,
                math.sin(angle) * outline,
              ),
            );
          });

    return SubtitleViewConfiguration(
      style: TextStyle(
        fontFamily: settings.subtitleFont,
        fontSize: settings.subtitleSize,
        color: Color(settings.subtitleColorArgb),
        backgroundColor: Color.fromARGB(
          (settings.subtitleBackgroundOpacity * 255).round(),
          0,
          0,
          0,
        ),
        shadows: outlineShadows,
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        viewportHeight * (100 - settings.subtitlePosition) / 100,
      ),
    );
  }

  static Map<String, String> mpvProperties(PlayerSettings settings) {
    String mpvColor(int argb) {
      final Color color = Color(argb);
      return <double>[
        color.r,
        color.g,
        color.b,
        color.a,
      ].map((double component) => component.toStringAsFixed(4)).join('/');
    }

    return <String, String>{
      'sub-font': settings.subtitleFont,
      'sub-font-size': settings.subtitleSize.toString(),
      'sub-color': mpvColor(settings.subtitleColorArgb),
      'sub-outline-color': mpvColor(settings.subtitleOutlineColorArgb),
      'sub-border-size': settings.subtitleOutlineSize.toString(),
      'sub-back-color': '0/0/0/${settings.subtitleBackgroundOpacity}',
      'sub-pos': settings.subtitlePosition.toString(),
      'sub-delay': settings.subtitleDelaySeconds.toString(),
      'sub-ass-override': settings.overrideAssStyles ? 'force' : 'no',
    };
  }
}
