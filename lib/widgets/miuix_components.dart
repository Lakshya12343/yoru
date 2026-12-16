// SPDX-License-Identifier: GPL-3.0-only
// Components reproduced from compose-miuix-ui 0.9.3 and OpenRecorder (NoneBaiano).

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../models/yoru_theme_tokens.dart';
import 'miuix_motion.dart';
import 'yoru_icons.dart';

class MiuixHorizontalDivider extends StatelessWidget {
  const MiuixHorizontalDivider({
    super.key,
    this.thickness = YoruMetrics.dividerThickness,
    this.color,
  });

  final double thickness;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: thickness,
      width: double.infinity,
      color: color ?? YoruTheme.colorsOf(context).dividerLine,
    );
  }
}

/// MIUIX `SmallTitle` (`28.dp` horizontal, `8.dp` vertical, `subtitle` 14sp Bold).
class MiuixSmallTitle extends StatelessWidget {
  const MiuixSmallTitle(
    this.text, {
    super.key,
    this.textColor,
    this.margin = YoruMetrics.smallTitleMargin,
  });

  final String text;
  final Color? textColor;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    return Padding(
      padding: margin,
      child: Text(
        text,
        style: textStyles.subtitle.copyWith(
          color: textColor ?? colors.onBackgroundVariant,
        ),
      ),
    );
  }
}

/// MIUIX `Card` (`16.dp` squircle-like continuous corners, `12.dp` horizontal margin by default).
class MiuixCard extends StatelessWidget {
  const MiuixCard({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.only(
      left: YoruMetrics.cardHorizontalMargin,
      right: YoruMetrics.cardHorizontalMargin,
      bottom: YoruMetrics.cardBottomMargin,
    ),
    this.insideMargin = EdgeInsets.zero,
    this.color,
    this.cornerRadius,
    this.onTap,
    this.onLongPress,
    this.holdDown = false,
    this.pressFeedback = MiuixPressFeedbackMode.none,
  });

  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry insideMargin;
  final Color? color;
  final double? cornerRadius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool holdDown;
  final MiuixPressFeedbackMode pressFeedback;

  @override
  Widget build(BuildContext context) {
    final YoruTheme theme = YoruTheme.of(context);
    final double radius = cornerRadius ?? theme.cornerRadius;
    final BorderRadius borderRadius = BorderRadius.circular(radius);

    Widget content = Container(
      decoration: ShapeDecoration(
        color: color ?? theme.colors.surfaceContainer,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(radius * 1.45),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: insideMargin, child: child),
    );

    if (onTap != null || onLongPress != null || holdDown) {
      content = MiuixPressable(
        onTap: onTap,
        onLongPress: onLongPress,
        holdDown: holdDown,
        mode: pressFeedback,
        borderRadius: borderRadius,
        child: content,
      );
    }

    return Padding(padding: margin, child: content);
  }
}

/// MIUIX `BasicComponent` (`minHeight: 56.dp`, `16.dp` padding, `8.dp` spacing).
class MiuixBasicComponent extends StatelessWidget {
  const MiuixBasicComponent({
    super.key,
    this.title,
    this.summary,
    this.titleColor,
    this.summaryColor,
    this.startAction,
    this.endActions,
    this.bottomAction,
    this.insideMargin = YoruMetrics.basicComponentMargin,
    this.onTap,
    this.onLongPress,
    this.holdDown = false,
    this.enabled = true,
  });

  final String? title;
  final String? summary;
  final Color? titleColor;
  final Color? summaryColor;
  final Widget? startAction;
  final Widget? endActions;
  final Widget? bottomAction;
  final EdgeInsetsGeometry insideMargin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool holdDown;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);

    final Color resolvedTitleColor = enabled
        ? (titleColor ?? colors.onBackground)
        : colors.disabledOnSecondaryVariant;
    final Color resolvedSummaryColor = enabled
        ? (summaryColor ?? colors.onSurfaceVariantSummary)
        : colors.disabledOnSecondaryVariant;

    final Widget textColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (title != null)
          Text(
            title!,
            style: textStyles.headline1.copyWith(
              fontWeight: FontWeight.w500,
              color: resolvedTitleColor,
            ),
          ),
        if (summary != null) ...<Widget>[
          if (title != null) const SizedBox(height: 1),
          Text(
            summary!,
            style: textStyles.body2.copyWith(color: resolvedSummaryColor),
          ),
        ],
      ],
    );

    final Widget rowContent = (startAction == null && endActions == null)
        ? textColumn
        : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (startAction != null) ...<Widget>[
                startAction!,
                const SizedBox(width: YoruMetrics.basicComponentSpacer),
              ],
              Expanded(child: textColumn),
              if (endActions != null) ...<Widget>[
                const SizedBox(width: YoruMetrics.basicComponentSpacer),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 210),
                  child: endActions!,
                ),
              ],
            ],
          );

    final Widget body = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: YoruMetrics.basicComponentMinHeight,
      ),
      child: Padding(
        padding: insideMargin,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            rowContent,
            if (bottomAction != null) ...<Widget>[
              const SizedBox(height: YoruMetrics.basicComponentSpacer),
              bottomAction!,
            ],
          ],
        ),
      ),
    );

    if (onTap == null && onLongPress == null && !holdDown) {
      return SizedBox(width: double.infinity, child: body);
    }

    return SizedBox(
      width: double.infinity,
      child: MiuixPressable(
        enabled: enabled,
        holdDown: holdDown,
        onTap: onTap,
        onLongPress: onLongPress,
        child: body,
      ),
    );
  }
}

/// MIUIX `ArrowPreference` (`10x16.dp` `ArrowRight` trailing icon).
class MiuixArrowPreference extends StatelessWidget {
  const MiuixArrowPreference({
    super.key,
    required this.title,
    this.summary,
    this.startAction,
    this.endText,
    this.endAction,
    this.onTap,
    this.enabled = true,
  });

  final String title;
  final String? summary;
  final Widget? startAction;
  final String? endText;
  final Widget? endAction;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    final Color arrowColor = enabled
        ? colors.onSurfaceVariantActions
        : colors.disabledOnSecondaryVariant;

    return MiuixBasicComponent(
      title: title,
      summary: summary,
      startAction: startAction,
      enabled: enabled,
      onTap: onTap,
      endActions: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (endText != null)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  endText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.body2.copyWith(
                    color: colors.onSurfaceVariantActions,
                  ),
                ),
              ),
            ),
          if (endAction != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: endAction!,
            ),
          YoruIcon(
            YoruIconKind.arrowRight,
            color: arrowColor,
            mirrorInRtl: true,
          ),
        ],
      ),
    );
  }
}

/// MIUIX `Switch` (`49x28.dp` track, `20.dp` thumb, spring(0.7, 987), scale 1.127 on press/drag).
class MiuixSwitch extends StatefulWidget {
  const MiuixSwitch({
    super.key,
    required this.checked,
    required this.onChanged,
    this.enabled = true,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  State<MiuixSwitch> createState() => _MiuixSwitchState();
}

class _MiuixSwitchState extends State<MiuixSwitch>
    with TickerProviderStateMixin {
  late final AnimationController _thumbOffset;
  late final AnimationController _thumbScale;
  double _dragDelta = 0;
  bool _dragging = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _thumbOffset = AnimationController(
      vsync: this,
      value: widget.checked
          ? YoruMetrics.switchThumbOffsetOn
          : YoruMetrics.switchThumbOffsetOff,
      lowerBound: YoruMetrics.switchThumbOffsetOff,
      upperBound: YoruMetrics.switchThumbOffsetOn,
    );
    _thumbScale = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.9,
      upperBound: 1.25,
    );
  }

  @override
  void didUpdateWidget(MiuixSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked != widget.checked && !_dragging) {
      _animateThumbTo(
        widget.checked
            ? YoruMetrics.switchThumbOffsetOn
            : YoruMetrics.switchThumbOffsetOff,
      );
    }
  }

  void _animateThumbTo(double target) {
    final bool animations = YoruTheme.of(context).animationsEnabled;
    if (!animations) {
      _thumbOffset.value = target;
      return;
    }
    final SpringDescription spring = miuixSpring(
      dampingRatio: 0.7,
      stiffness: 987,
    );
    _thumbOffset.animateWith(
      SpringSimulation(spring, _thumbOffset.value, target, 0),
    );
  }

  void _animateScale(bool active) {
    final bool animations = YoruTheme.of(context).animationsEnabled;
    final double target = (widget.enabled && active)
        ? YoruMetrics.switchPressScale
        : 1.0;
    if (!animations) {
      _thumbScale.value = target;
      return;
    }
    final SpringDescription spring = miuixSpring(
      dampingRatio: 0.6,
      stiffness: 987,
    );
    _thumbScale.animateWith(
      SpringSimulation(spring, _thumbScale.value, target, 0),
    );
  }

  @override
  void dispose() {
    _thumbOffset.dispose();
    _thumbScale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final bool enabled = widget.enabled && widget.onChanged != null;

    final Color trackColor = widget.checked
        ? (enabled ? colors.primary : colors.disabledPrimary)
        : (enabled ? colors.secondary : colors.disabledSecondary);

    final Color thumbColor = widget.checked
        ? (enabled
              ? colors.onPrimary
              : (colors.isDynamic ? colors.surface : colors.disabledOnPrimary))
        : (enabled
              ? (colors.isDynamic
                    ? colors.onSurface.withValues(alpha: 0.38)
                    : colors.onSecondary)
              : colors.disabledOnSecondary);

    return Semantics(
      toggled: widget.checked,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (!enabled) return;
          _pressed = true;
          _animateScale(true);
        },
        onTapUp: (_) {
          _pressed = false;
          _animateScale(_dragging);
        },
        onTapCancel: () {
          _pressed = false;
          _animateScale(_dragging);
        },
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onChanged?.call(!widget.checked);
              }
            : null,
        onHorizontalDragStart: enabled
            ? (_) {
                _dragging = true;
                _dragDelta = 0;
                _animateScale(true);
              }
            : null,
        onHorizontalDragUpdate: enabled
            ? (DragUpdateDetails details) {
                _dragDelta += details.delta.dx / 2.0;
                final double base = widget.checked
                    ? YoruMetrics.switchThumbOffsetOn
                    : YoruMetrics.switchThumbOffsetOff;
                final double clamped = (base + _dragDelta).clamp(
                  YoruMetrics.switchThumbOffsetOff,
                  YoruMetrics.switchThumbOffsetOn,
                );
                _thumbOffset.value = clamped;
              }
            : null,
        onHorizontalDragEnd: enabled
            ? (_) {
                _dragging = false;
                _animateScale(_pressed);
                final double mid =
                    (YoruMetrics.switchThumbOffsetOff +
                        YoruMetrics.switchThumbOffsetOn) /
                    2.0;
                final bool next = _thumbOffset.value >= mid;
                if (next != widget.checked) {
                  HapticFeedback.selectionClick();
                  widget.onChanged?.call(next);
                } else {
                  _animateThumbTo(
                    widget.checked
                        ? YoruMetrics.switchThumbOffsetOn
                        : YoruMetrics.switchThumbOffsetOff,
                  );
                }
              }
            : null,
        child: AnimatedContainer(
          duration: YoruTheme.of(context).animationsEnabled
              ? const Duration(milliseconds: 180)
              : Duration.zero,
          curve: Curves.easeOut,
          width: YoruMetrics.switchTrackWidth,
          height: YoruMetrics.switchTrackHeight,
          decoration: ShapeDecoration(
            color: trackColor,
            shape: const StadiumBorder(),
          ),
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[
              _thumbOffset,
              _thumbScale,
            ]),
            builder: (BuildContext context, Widget? child) {
              return Stack(
                children: <Widget>[
                  Positioned(
                    left: _thumbOffset.value,
                    top:
                        (YoruMetrics.switchTrackHeight -
                            YoruMetrics.switchThumbSize) /
                        2,
                    child: Transform.scale(
                      scale: _thumbScale.value,
                      child: child,
                    ),
                  ),
                ],
              );
            },
            child: Container(
              width: YoruMetrics.switchThumbSize,
              height: YoruMetrics.switchThumbSize,
              decoration: BoxDecoration(
                color: thumbColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// MIUIX `SwitchPreference`.
class MiuixSwitchPreference extends StatelessWidget {
  const MiuixSwitchPreference({
    super.key,
    required this.title,
    this.summary,
    required this.checked,
    required this.onChanged,
    this.startAction,
    this.enabled = true,
  });

  final String title;
  final String? summary;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final Widget? startAction;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return MiuixBasicComponent(
      title: title,
      summary: summary,
      startAction: startAction,
      enabled: enabled,
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onChanged(!checked);
            }
          : null,
      endActions: MiuixSwitch(
        checked: checked,
        enabled: enabled,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
}

/// MIUIX pill `Slider` (`MinHeight = 28.dp`, `thumbRadius = 0.72 * barHeight/2`, `KeyPointRadius = 3.855.dp`).
class MiuixSlider extends StatefulWidget {
  const MiuixSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.showKeyPoints = false,
    this.enabled = true,
    this.height = YoruMetrics.sliderMinHeight,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final bool showKeyPoints;
  final bool enabled;
  final double height;

  @override
  State<MiuixSlider> createState() => _MiuixSliderState();
}

class _MiuixSliderState extends State<MiuixSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _thumbScale;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _thumbScale = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.9,
      upperBound: 1.25,
    );
  }

  void _animateScale(bool active) {
    final bool animations = YoruTheme.of(context).animationsEnabled;
    final double target = (widget.enabled && active)
        ? YoruMetrics.sliderThumbPressScale
        : 1.0;
    if (!animations) {
      _thumbScale.value = target;
      return;
    }
    final SpringDescription spring = miuixSpring(
      dampingRatio: 0.6,
      stiffness: 987,
    );
    _thumbScale.animateWith(
      SpringSimulation(spring, _thumbScale.value, target, 0),
    );
  }

  double _resolveFromDx(double dx, double width) {
    final double thumbRadius = widget.height / 2.0;
    final double available = math.max(1.0, width - 2.0 * thumbRadius);
    double fraction = ((dx - thumbRadius) / available).clamp(0.0, 1.0);
    if (widget.divisions != null && widget.divisions! > 0) {
      final int d = widget.divisions!;
      fraction = (fraction * d).round() / d;
    }
    return widget.min + (widget.max - widget.min) * fraction;
  }

  @override
  void dispose() {
    _thumbScale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final double clamped = widget.value.clamp(widget.min, widget.max);
    final double fraction = widget.max > widget.min
        ? (clamped - widget.min) / (widget.max - widget.min)
        : 0.0;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: widget.enabled
              ? (DragStartDetails details) {
                  setState(() => _dragging = true);
                  _animateScale(true);
                  widget.onChanged(
                    _resolveFromDx(details.localPosition.dx, width),
                  );
                }
              : null,
          onHorizontalDragUpdate: widget.enabled
              ? (DragUpdateDetails details) {
                  widget.onChanged(
                    _resolveFromDx(details.localPosition.dx, width),
                  );
                }
              : null,
          onHorizontalDragEnd: widget.enabled
              ? (_) {
                  setState(() => _dragging = false);
                  _animateScale(false);
                  widget.onChangeEnd?.call(clamped);
                }
              : null,
          onTapDown: widget.enabled
              ? (TapDownDetails details) {
                  _animateScale(true);
                  final double v = _resolveFromDx(
                    details.localPosition.dx,
                    width,
                  );
                  widget.onChanged(v);
                }
              : null,
          onTapUp: widget.enabled
              ? (TapUpDetails details) {
                  _animateScale(false);
                  widget.onChangeEnd?.call(
                    _resolveFromDx(details.localPosition.dx, width),
                  );
                }
              : null,
          onTapCancel: () => _animateScale(false),
          child: SizedBox(
            width: width,
            height: widget.height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.height / 2.0),
              child: AnimatedBuilder(
                animation: _thumbScale,
                builder: (BuildContext context, _) {
                  return CustomPaint(
                    painter: _MiuixSliderPainter(
                      fraction: fraction,
                      thumbScale: _thumbScale.value,
                      dragging: _dragging,
                      backgroundColor: widget.enabled
                          ? colors.sliderBackground
                          : colors.disabledSecondary,
                      foregroundColor: widget.enabled
                          ? colors.primary
                          : colors.disabledPrimarySlider,
                      thumbColor: widget.enabled
                          ? colors.onPrimary
                          : colors.disabledOnPrimary,
                      keyPointColor: colors.sliderKeyPoint,
                      keyPointForegroundColor: colors.sliderKeyPointForeground,
                      showKeyPoints: widget.showKeyPoints,
                      divisions: widget.divisions,
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiuixSliderPainter extends CustomPainter {
  const _MiuixSliderPainter({
    required this.fraction,
    required this.thumbScale,
    required this.dragging,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.thumbColor,
    required this.keyPointColor,
    required this.keyPointForegroundColor,
    required this.showKeyPoints,
    required this.divisions,
  });

  final double fraction;
  final double thumbScale;
  final bool dragging;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color thumbColor;
  final Color keyPointColor;
  final Color keyPointForegroundColor;
  final bool showKeyPoints;
  final int? divisions;

  @override
  void paint(Canvas canvas, Size size) {
    final double barHeight = size.height;
    final double barWidth = size.width;

    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    if (dragging) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: 0.044),
      );
    }

    final double thumbRadius = barHeight / 2.0;
    final double availableWidth = math.max(0.0, barWidth - 2.0 * thumbRadius);
    final double centerX = thumbRadius + fraction * availableWidth;

    final Paint fgPaint = Paint()
      ..color = foregroundColor
      ..strokeWidth = barHeight
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, barHeight / 2.0),
      Offset(centerX, barHeight / 2.0),
      fgPaint,
    );

    if (showKeyPoints &&
        divisions != null &&
        divisions! > 1 &&
        divisions! <= 20) {
      final double kpRadius = barHeight / 7.5;
      for (int i = 0; i <= divisions!; i++) {
        final double stepFrac = i / divisions!;
        final double x = thumbRadius + stepFrac * availableWidth;
        final bool isSelected = x <= centerX;
        canvas.drawCircle(
          Offset(x, barHeight / 2.0),
          kpRadius,
          Paint()..color = isSelected ? keyPointForegroundColor : keyPointColor,
        );
      }
    }

    canvas.drawCircle(
      Offset(centerX, barHeight / 2.0),
      thumbRadius * YoruMetrics.sliderThumbRadiusRatio * thumbScale,
      Paint()..color = thumbColor,
    );
  }

  @override
  bool shouldRepaint(_MiuixSliderPainter old) =>
      old.fraction != fraction ||
      old.thumbScale != thumbScale ||
      old.dragging != dragging ||
      old.foregroundColor != foregroundColor;
}

/// MIUIX `SliderPreference`.
class MiuixSliderPreference extends StatelessWidget {
  const MiuixSliderPreference({
    super.key,
    required this.title,
    this.summary,
    this.valueText,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.showKeyPoints = false,
    this.enabled = true,
  });

  final String title;
  final String? summary;
  final String? valueText;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final bool showKeyPoints;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    return MiuixBasicComponent(
      title: title,
      summary: summary,
      enabled: enabled,
      endActions: valueText != null
          ? Text(
              valueText!,
              style: textStyles.body2.copyWith(
                color: enabled
                    ? colors.onSurfaceVariantActions
                    : colors.disabledOnSecondaryVariant,
              ),
            )
          : null,
      bottomAction: MiuixSlider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        showKeyPoints: showKeyPoints,
        enabled: enabled,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}

/// MIUIX `OverlayDropdownPreference` + `ListPopup` (`200..288.dp`, `16.dp` radius, scale 0.15->1.0 + clip-reveal).
class MiuixDropdownPreference extends StatefulWidget {
  const MiuixDropdownPreference({
    super.key,
    required this.title,
    this.summary,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.enabled = true,
  });

  final String title;
  final String? summary;
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool enabled;

  @override
  State<MiuixDropdownPreference> createState() =>
      _MiuixDropdownPreferenceState();
}

class _MiuixDropdownPreferenceState extends State<MiuixDropdownPreference> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _holdDown = false;

  Future<void> _openMenu() async {
    if (!widget.enabled || widget.items.isEmpty) return;
    final RenderBox? box =
        _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    HapticFeedback.selectionClick();
    setState(() => _holdDown = true);
    final Offset topLeft = box.localToGlobal(Offset.zero);
    final Rect anchorRect = topLeft & box.size;

    final int? picked = await showMiuixPopupMenu(
      context: context,
      anchorRect: anchorRect,
      items: widget.items,
      selectedIndex: widget.selectedIndex,
      alignEnd: true,
    );

    if (mounted) {
      setState(() => _holdDown = false);
      if (picked != null && picked >= 0 && picked < widget.items.length) {
        widget.onSelected(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    final int safeIndex = widget.items.isEmpty
        ? 0
        : widget.selectedIndex.clamp(0, widget.items.length - 1);
    final String selectedText = widget.items.isEmpty
        ? ''
        : widget.items[safeIndex];

    if (!widget.enabled) {
      return MiuixBasicComponent(
        title: widget.title,
        summary: widget.summary ?? selectedText,
        enabled: false,
      );
    }

    return KeyedSubtree(
      key: _anchorKey,
      child: MiuixBasicComponent(
        title: widget.title,
        summary: widget.summary,
        holdDown: _holdDown,
        onTap: _openMenu,
        endActions: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  selectedText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: textStyles.body2.copyWith(
                    color: colors.onSurfaceVariantActions,
                  ),
                ),
              ),
            ),
            YoruIcon(
              YoruIconKind.arrowUpDown,
              color: colors.onSurfaceVariantActions,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a MIUIX anchored popup menu reproducing `ListPopupLayout` & `ListPopupContent`.
Future<int?> showMiuixPopupMenu({
  required BuildContext context,
  required Rect anchorRect,
  required List<String> items,
  required int selectedIndex,
  bool alignEnd = true,
}) {
  final YoruTheme yoru = YoruTheme.of(context);
  return Navigator.of(context, rootNavigator: true).push<int>(
    PageRouteBuilder<int>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: yoru.animationsEnabled
          ? const Duration(milliseconds: 220)
          : Duration.zero,
      reverseTransitionDuration: yoru.animationsEnabled
          ? YoruMetrics.popupAlphaExitDuration
          : Duration.zero,
      pageBuilder: (BuildContext routeCtx, Animation<double> anim, _) {
        return _MiuixPopupOverlay(
          anchorRect: anchorRect,
          items: items,
          selectedIndex: selectedIndex,
          alignEnd: alignEnd,
          animation: anim,
          colors: yoru.colors,
          textStyles: yoru.textStyles,
        );
      },
    ),
  );
}

class _MiuixPopupOverlay extends StatelessWidget {
  const _MiuixPopupOverlay({
    required this.anchorRect,
    required this.items,
    required this.selectedIndex,
    required this.alignEnd,
    required this.animation,
    required this.colors,
    required this.textStyles,
  });

  final Rect anchorRect;
  final List<String> items;
  final int selectedIndex;
  final bool alignEnd;
  final Animation<double> animation;
  final YoruColors colors;
  final YoruTextStyles textStyles;

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final EdgeInsets padding = MediaQuery.paddingOf(context);
    const double margin = 12;
    final double estimatedHeight = math.min(
      screen.height * 0.65,
      items.length * 48.0 + 16.0,
    );
    final bool showBelow =
        (screen.height - padding.bottom - anchorRect.bottom) >=
            estimatedHeight ||
        (screen.height - anchorRect.bottom) >= anchorRect.top;
    final double top = showBelow
        ? (anchorRect.bottom + 8).clamp(
            padding.top + margin,
            math.max(
              padding.top + margin,
              screen.height - padding.bottom - estimatedHeight - margin,
            ),
          )
        : (anchorRect.top - estimatedHeight - 8).clamp(
            padding.top + margin,
            math.max(
              padding.top + margin,
              screen.height - padding.bottom - estimatedHeight - margin,
            ),
          );

    const double popupWidth = 236;
    final double left = alignEnd
        ? (anchorRect.right - popupWidth - 12).clamp(
            margin,
            screen.width - popupWidth - margin,
          )
        : anchorRect.left.clamp(margin, screen.width - popupWidth - margin);

    final Animation<double> scaleCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );
    final Animation<double> dimCurve = CurvedAnimation(
      parent: animation,
      curve: const SinOutCurve(),
      reverseCurve: const SinOutCurve(),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: AnimatedBuilder(
                animation: dimCurve,
                builder: (BuildContext context, _) {
                  return ColoredBox(
                    color: colors.windowDimming.withValues(
                      alpha: colors.windowDimming.a * dimCurve.value,
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            top: top,
            left: left,
            child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[animation, scaleCurve]),
              builder: (BuildContext context, Widget? child) {
                final double f = animation.value.clamp(0.0, 1.0);
                final double scale =
                    0.15 + 0.85 * scaleCurve.value.clamp(0.0, 1.05);
                return Transform.scale(
                  alignment: Alignment(
                    alignEnd ? 1.0 : -1.0,
                    showBelow ? -1.0 : 1.0,
                  ),
                  scale: scale,
                  child: Opacity(opacity: f, child: child),
                );
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: YoruMetrics.popupMinWidth,
                  maxWidth: YoruMetrics.popupMaxWidth,
                  maxHeight: screen.height * 0.65,
                ),
                child: Container(
                  width: popupWidth,
                  decoration: ShapeDecoration(
                    color: colors.surfaceContainer,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        YoruMetrics.popupCornerRadius * 1.45,
                      ),
                    ),
                    shadows: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: List<Widget>.generate(items.length, (int i) {
                        final bool selected = i == selectedIndex;
                        final double topPad = i == 0
                            ? YoruMetrics.popupFirstLastVerticalPadding
                            : YoruMetrics.popupMiddleVerticalPadding;
                        final double bottomPad = i == items.length - 1
                            ? YoruMetrics.popupFirstLastVerticalPadding
                            : YoruMetrics.popupMiddleVerticalPadding;

                        return MiuixPressable(
                          onTap: () => Navigator.of(context).pop(i),
                          child: Container(
                            width: double.infinity,
                            color: colors.surfaceContainer,
                            padding: EdgeInsets.only(
                              left: YoruMetrics.popupHorizontalPadding,
                              right: YoruMetrics.popupHorizontalPadding,
                              top: topPad,
                              bottom: bottomPad,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    items[i],
                                    style: textStyles.body1.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: selected
                                          ? colors.primary
                                          : colors.onSurfaceContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: selected
                                      ? YoruIcon(
                                          YoruIconKind.miuixCheck,
                                          width: 20,
                                          height: 20,
                                          color: colors.primary,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// MIUIX `IconButton` (`40x40.dp` min size, `40.dp` circle).
class MiuixIconButton extends StatelessWidget {
  const MiuixIconButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.enabled = true,
    this.holdDown = false,
    this.backgroundColor,
    this.tooltip,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool enabled;
  final bool holdDown;
  final Color? backgroundColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    Widget button = MiuixPressable(
      enabled: enabled && onPressed != null,
      holdDown: holdDown,
      onTap: onPressed,
      borderRadius: BorderRadius.circular(YoruMetrics.iconButtonMinSize),
      child: Container(
        constraints: const BoxConstraints(
          minWidth: YoruMetrics.iconButtonMinSize,
          minHeight: YoruMetrics.iconButtonMinSize,
        ),
        decoration: BoxDecoration(
          color: backgroundColor ?? Colors.transparent,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// MIUIX `Button` / `TextButton` (`CornerRadius = 16.dp`, `MinWidth = 58`, `MinHeight = 40`).
class MiuixButton extends StatelessWidget {
  const MiuixButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.primary = false,
    this.backgroundColor,
    this.textColor,
    this.minHeight = YoruMetrics.buttonMinHeight,
    this.insideMargin = YoruMetrics.buttonInsideMargin,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool primary;
  final Color? backgroundColor;
  final Color? textColor;
  final double minHeight;
  final EdgeInsetsGeometry insideMargin;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    final double radius = YoruTheme.of(context).cornerRadius;

    final Color bg =
        backgroundColor ??
        (primary
            ? (enabled ? colors.primary : colors.disabledPrimaryButton)
            : (enabled
                  ? colors.secondaryVariant
                  : colors.disabledSecondaryVariant));
    final Color fg =
        textColor ??
        (primary
            ? (enabled ? colors.onPrimary : colors.disabledOnPrimaryButton)
            : (enabled
                  ? colors.onSecondaryVariant
                  : colors.disabledOnSecondaryVariant));

    return MiuixPressable(
      enabled: enabled && onPressed != null,
      onTap: onPressed,
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        constraints: BoxConstraints(
          minWidth: YoruMetrics.buttonMinWidth,
          minHeight: minHeight,
        ),
        decoration: ShapeDecoration(
          color: bg,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(radius * 1.45),
          ),
        ),
        padding: insideMargin,
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyles.button.copyWith(
            color: fg,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// MIUIX `SearchBar` / `InputField` (`CircleShape`, `45.dp` height, `surfaceContainerHigh`).
class MiuixSearchBar extends StatelessWidget {
  const MiuixSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.onTap,
    this.showClose = false,
    this.onClose,
    this.margin = const EdgeInsets.symmetric(horizontal: 12),
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final bool showClose;
  final VoidCallback? onClose;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);

    return Padding(
      padding: margin,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: YoruMetrics.searchInputMinHeight,
        ),
        decoration: ShapeDecoration(
          color: colors.surfaceContainerHigh,
          shape: const StadiumBorder(),
        ),
        child: Row(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(
                left: YoruMetrics.searchLeadingStartPadding,
                right: YoruMetrics.searchLeadingEndPadding,
              ),
              child: YoruIcon(
                YoruIconKind.search,
                color: colors.onSurfaceContainerHigh,
              ),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onTap: onTap,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                cursorColor: colors.primary,
                style: textStyles.main.copyWith(
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: textStyles.main.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceContainerHigh,
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (BuildContext context, TextEditingValue value, _) {
                if (value.text.isEmpty) {
                  return const SizedBox(
                    width: YoruMetrics.searchTrailingEndPadding,
                  );
                }
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: YoruMetrics.searchTrailingStartPadding,
                      right: YoruMetrics.searchTrailingEndPadding,
                    ),
                    child: YoruIcon(
                      YoruIconKind.searchCleanup,
                      color: colors.onSurfaceContainerHighest,
                    ),
                  ),
                );
              },
            ),
            if (showClose)
              IconButton(
                tooltip: 'Close search',
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }
}

/// MIUIX `InfiniteProgressIndicator` (circular ring with 800ms orbiting dot).
class MiuixInfiniteProgressIndicator extends StatefulWidget {
  const MiuixInfiniteProgressIndicator({
    super.key,
    this.color,
    this.size = YoruMetrics.infiniteProgressSize,
    this.strokeWidth = YoruMetrics.infiniteProgressStrokeWidth,
    this.orbitingDotSize = YoruMetrics.infiniteProgressDotSize,
  });

  final Color? color;
  final double size;
  final double strokeWidth;
  final double orbitingDotSize;

  @override
  State<MiuixInfiniteProgressIndicator> createState() =>
      _MiuixInfiniteProgressIndicatorState();
}

class _MiuixInfiniteProgressIndicatorState
    extends State<MiuixInfiniteProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: YoruMetrics.infiniteProgressRotationDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color =
        widget.color ?? YoruTheme.colorsOf(context).onSurfaceVariantSummary;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) {
          return CustomPaint(
            painter: _InfiniteProgressPainter(
              progress: _controller.value,
              color: color,
              strokeWidth: widget.strokeWidth,
              dotRadius: widget.orbitingDotSize,
            ),
          );
        },
      ),
    );
  }
}

class _InfiniteProgressPainter extends CustomPainter {
  const _InfiniteProgressPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
    required this.dotRadius,
  });

  final double progress;
  final Color color;
  final double strokeWidth;
  final double dotRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    final double orbitRadius = radius - 2 * dotRadius;
    final double angle = progress * 2.0 * math.pi;
    final Offset dotCenter =
        center +
        Offset(orbitRadius * math.cos(angle), orbitRadius * math.sin(angle));
    canvas.drawCircle(dotCenter, dotRadius, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_InfiniteProgressPainter old) =>
      old.progress != progress || old.color != color;
}

/// MIUIX `LinearProgressIndicator` (`6.dp` height, rounded ends).
class MiuixLinearProgressIndicator extends StatelessWidget {
  const MiuixLinearProgressIndicator({
    super.key,
    required this.progress,
    this.height = YoruMetrics.linearProgressHeight,
  });

  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final double clamped = progress.clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double minW = height;
        final double fillW = minW + (constraints.maxWidth - minW) * clamped;
        return Container(
          height: height,
          width: double.infinity,
          decoration: ShapeDecoration(
            color: colors.secondaryContainer,
            shape: const StadiumBorder(),
          ),
          alignment: Alignment.centerLeft,
          child: Container(
            width: fillW.clamp(0.0, constraints.maxWidth),
            height: height,
            decoration: ShapeDecoration(
              color: colors.primary,
              shape: const StadiumBorder(),
            ),
          ),
        );
      },
    );
  }
}

/// Shows a MIUIX dialog reproducing `DialogContentLayout` (`MaxWidth = 420`, bottom-aligned on phones).
Future<T?> showMiuixDialog<T>({
  required BuildContext context,
  String? title,
  String? summary,
  required Widget Function(BuildContext dialogContext) contentBuilder,
}) {
  final YoruTheme yoru = YoruTheme.of(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: yoru.colors.windowDimming,
    transitionDuration: yoru.animationsEnabled
        ? const Duration(milliseconds: 280)
        : Duration.zero,
    pageBuilder: (BuildContext dialogContext, Animation<double> anim, _) {
      final Size size = MediaQuery.sizeOf(dialogContext);
      final bool isLarge = size.height >= 480 && size.width >= 840;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(YoruMetrics.dialogOutsideMargin),
          child: Align(
            alignment: isLarge ? Alignment.center : Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: YoruMetrics.dialogMaxWidth,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  width: double.infinity,
                  decoration: ShapeDecoration(
                    color: yoru.colors.background,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        YoruMetrics.dialogMinCornerRadius * 1.35,
                      ),
                    ),
                  ),
                  padding: const EdgeInsets.all(YoruMetrics.dialogInsideMargin),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (title != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: yoru.textStyles.title4.copyWith(
                              fontWeight: FontWeight.w500,
                              color: yoru.colors.onBackground,
                            ),
                          ),
                        ),
                      if (summary != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            summary,
                            textAlign: TextAlign.center,
                            style: yoru.textStyles.body1.copyWith(
                              color: yoru.colors.onSurfaceSecondary,
                            ),
                          ),
                        ),
                      contentBuilder(dialogContext),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder:
        (BuildContext context, Animation<double> anim, _, Widget child) {
          final Size size = MediaQuery.sizeOf(context);
          final bool isLarge = size.height >= 480 && size.width >= 840;
          final Animation<double> curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
            reverseCurve: const DecelerateCurve(1.5),
          );
          if (isLarge) {
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved),
                child: child,
              ),
            );
          }
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
  );
}

/// Shows a MIUIX bottom sheet (`28.dp` top corners, `24.dp` horizontal padding, drag handle).
Future<T?> showMiuixBottomSheet<T>({
  required BuildContext context,
  String? title,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  final YoruTheme yoru = YoruTheme.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: yoru.colors.windowDimming,
    builder: (BuildContext sheetContext) {
      return Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: YoruMetrics.bottomSheetMaxWidth,
          ),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: yoru.colors.background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(YoruMetrics.bottomSheetCornerRadius),
              ),
            ),
            padding: EdgeInsets.only(
              left: YoruMetrics.bottomSheetInsideHorizontalMargin,
              right: YoruMetrics.bottomSheetInsideHorizontalMargin,
              top: 12,
              bottom: 24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: yoru.colors.onSurfaceVariantSummary.withValues(
                      alpha: 0.2,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      title,
                      style: yoru.textStyles.title4.copyWith(
                        fontWeight: FontWeight.w500,
                        color: yoru.colors.onBackground,
                      ),
                    ),
                  ),
                builder(sheetContext),
              ],
            ),
          ),
        ),
      );
    },
  );
}
