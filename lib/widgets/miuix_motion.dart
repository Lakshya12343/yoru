// SPDX-License-Identifier: GPL-3.0-only
// Motion curves, Folme springs, press feedback, and subpage transitions
// reproduced from OpenRecorder (SettingsScreen.kt) and compose-miuix-ui 0.9.3.

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import '../models/yoru_theme_tokens.dart';

/// Creates a [SpringDescription] matching MIUIX `folmeSpring(damping, response)`.
/// Converts damping ratio ζ and natural period (response seconds) to stiffness:
/// stiffness = (2π / response)^2.
SpringDescription folmeSpring({
  required double damping,
  required double response,
  double mass = 1.0,
}) {
  final double omega = (2.0 * math.pi) / response;
  final double stiffness = omega * omega * mass;
  return SpringDescription.withDampingRatio(
    mass: mass,
    stiffness: stiffness,
    ratio: damping,
  );
}

/// Converts Compose `spring(dampingRatio, stiffness)` directly into [SpringDescription].
SpringDescription miuixSpring({
  required double dampingRatio,
  required double stiffness,
  double mass = 1.0,
}) {
  return SpringDescription.withDampingRatio(
    mass: mass,
    stiffness: stiffness,
    ratio: dampingRatio,
  );
}

/// MIUIX `SinOutEasing`: `sin(t * π / 2)`.
class SinOutCurve extends Curve {
  const SinOutCurve();

  @override
  double transformInternal(double t) => math.sin(t * math.pi / 2.0);
}

/// MIUIX `DecelerateEasing(factor)`: `1 - (1 - t)^(2 * factor)`.
class DecelerateCurve extends Curve {
  const DecelerateCurve([this.factor = 1.0]);
  final double factor;

  @override
  double transformInternal(double t) {
    if (factor == 1.0) {
      final double inv = 1.0 - t;
      return 1.0 - inv * inv;
    }
    return 1.0 - math.pow(1.0 - t, 2.0 * factor).toDouble();
  }
}

/// Visual press feedback modes matching MIUIX [PressFeedbackType] and [MiuixIndication].
enum MiuixPressFeedbackMode { none, indicationOnly, sink }

/// Wraps a child with MIUIX's `MiuixIndication` (10% press overlay via folmeSpring)
/// and optional `SinkFeedback` (0.94 scale via spring(0.8, 600)).
class MiuixPressable extends StatefulWidget {
  const MiuixPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.holdDown = false,
    this.mode = MiuixPressFeedbackMode.indicationOnly,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool holdDown;
  final MiuixPressFeedbackMode mode;
  final BorderRadius? borderRadius;

  @override
  State<MiuixPressable> createState() => _MiuixPressableState();
}

class _MiuixPressableState extends State<MiuixPressable>
    with TickerProviderStateMixin {
  late final AnimationController _overlayController;
  late final AnimationController _scaleController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _overlayController = AnimationController(
      vsync: this,
      value: widget.holdDown ? 0.10 : 0.0,
      lowerBound: 0.0,
      upperBound: 0.16,
    );
    _scaleController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.85,
      upperBound: 1.05,
    );
  }

  @override
  void didUpdateWidget(MiuixPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.holdDown != widget.holdDown) {
      _animateOverlay(_pressed || widget.holdDown);
    }
  }

  void _animateOverlay(bool active) {
    if (widget.mode == MiuixPressFeedbackMode.none) return;
    final bool animations = YoruTheme.of(context).animationsEnabled;
    final double target = active ? 0.10 : 0.0;
    if (!animations) {
      _overlayController.value = target;
      return;
    }
    final SpringDescription spring = active
        ? folmeSpring(damping: 1.0, response: 0.2)
        : folmeSpring(damping: 0.95, response: 0.35);
    _overlayController.animateWith(
      SpringSimulation(spring, _overlayController.value, target, 0),
    );
  }

  void _animateScale(bool active) {
    if (widget.mode != MiuixPressFeedbackMode.sink) return;
    final bool animations = YoruTheme.of(context).animationsEnabled;
    final double target = active ? YoruMetrics.floatingBarPressScale : 1.0;
    if (!animations) {
      _scaleController.value = target;
      return;
    }
    final SpringDescription spring = miuixSpring(
      dampingRatio: 0.8,
      stiffness: 600,
    );
    _scaleController.animateWith(
      SpringSimulation(spring, _scaleController.value, target, 0),
    );
  }

  void _setPressed(bool value) {
    if (!widget.enabled ||
        (widget.onTap == null && widget.onLongPress == null)) {
      return;
    }
    if (_pressed == value) return;
    _pressed = value;
    _animateOverlay(_pressed || widget.holdDown);
    _animateScale(_pressed);
  }

  @override
  void dispose() {
    _overlayController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool interactive =
        widget.enabled && (widget.onTap != null || widget.onLongPress != null);
    final Color overlayColor =
        YoruTheme.colorsOf(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;

    Widget content = Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _overlayController,
              builder: (BuildContext context, _) {
                final double alpha = _overlayController.value;
                if (alpha <= 0) return const SizedBox.shrink();
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: overlayColor.withValues(alpha: alpha),
                    borderRadius: widget.borderRadius,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );

    if (widget.mode == MiuixPressFeedbackMode.sink) {
      content = AnimatedBuilder(
        animation: _scaleController,
        builder: (BuildContext context, Widget? child) {
          return Transform.scale(scale: _scaleController.value, child: child);
        },
        child: content,
      );
    }

    if (!interactive) return content;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: content,
    );
  }
}

/// Reproduces OpenRecorder's Settings subpage route transition:
/// - 300ms EaseInOut
/// - Incoming page slides from right (`translationX = width * (1 - t)`) with 28dp rounded clip while transitioning
/// - Outgoing page shifts left by `0.2 * width * t` (parallax)
/// - Dim scrim `0.5 * t` black behind incoming subpage
class MiuixSubpageRoute<T> extends PageRouteBuilder<T> {
  MiuixSubpageRoute({
    required WidgetBuilder builder,
    bool animationsEnabled = true,
  }) : super(
         transitionDuration: animationsEnabled
             ? YoruMetrics.subpageTransitionDuration
             : Duration.zero,
         reverseTransitionDuration: animationsEnabled
             ? YoruMetrics.subpageTransitionDuration
             : Duration.zero,
         opaque: false,
         pageBuilder: (BuildContext context, _, _) => builder(context),
         transitionsBuilder:
             (
               BuildContext context,
               Animation<double> animation,
               Animation<double> secondaryAnimation,
               Widget child,
             ) {
               final Animation<double> eased = CurvedAnimation(
                 parent: animation,
                 curve: Curves.easeInOut,
                 reverseCurve: Curves.easeInOut,
               );

               return LayoutBuilder(
                 builder: (BuildContext context, BoxConstraints constraints) {
                   final double width = constraints.maxWidth;
                   return AnimatedBuilder(
                     animation: eased,
                     builder: (BuildContext context, Widget? subChild) {
                       final double t = eased.value;
                       final bool clipping = t < 1.0 && t > 0.0;
                       return Stack(
                         children: <Widget>[
                           if (t > 0)
                             IgnorePointer(
                               child: Container(
                                 color: Colors.black.withValues(
                                   alpha: YoruMetrics.subpageDimAmount * t,
                                 ),
                               ),
                             ),
                           Transform.translate(
                             offset: Offset(width * (1.0 - t), 0),
                             child: clipping
                                 ? ClipRRect(
                                     borderRadius: BorderRadius.circular(
                                       YoruMetrics.subpageCornerRadius,
                                     ),
                                     child: subChild,
                                   )
                                 : subChild,
                           ),
                         ],
                       );
                     },
                     child: child,
                   );
                 },
               );
             },
       );
}

/// A card that grows into a full page, and shrinks back into it on return.
/// [origin] is the card's rect in the navigator's coordinates.
class MiuixCardExpandRoute<T> extends PageRouteBuilder<T> {
  MiuixCardExpandRoute({
    required Rect origin,
    required double radius,
    required WidgetBuilder builder,
    bool animationsEnabled = true,
  }) : super(
         transitionDuration: animationsEnabled
             ? const Duration(milliseconds: 300)
             : Duration.zero,
         reverseTransitionDuration: animationsEnabled
             ? const Duration(milliseconds: 300)
             : Duration.zero,
         opaque: false,
         pageBuilder: (BuildContext context, _, _) => builder(context),
         transitionsBuilder:
             (
               BuildContext context,
               Animation<double> animation,
               Animation<double> secondaryAnimation,
               Widget child,
             ) => AnimatedBuilder(
               animation: animation,
               child: child,
               builder: (BuildContext context, Widget? page) {
                 final double t = Curves.easeInOut.transform(animation.value);
                 return ClipRRect(
                   clipper: _ExpandClipper(origin, radius, t),
                   child: Opacity(
                     opacity: (t * 3).clamp(0.0, 1.0),
                     child: page,
                   ),
                 );
               },
             ),
       );
}

class _ExpandClipper extends CustomClipper<RRect> {
  const _ExpandClipper(this.origin, this.radius, this.t);
  final Rect origin;
  final double radius;
  final double t;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(
    Rect.lerp(origin, Offset.zero & size, t)!,
    Radius.circular(radius * (1 - t)),
  );

  @override
  bool shouldReclip(_ExpandClipper old) => old.t != t || old.origin != origin;
}
