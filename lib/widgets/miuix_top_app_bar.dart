// SPDX-License-Identifier: GPL-3.0-only
// TopAppBar and Scaffold layout reproduced from compose-miuix-ui 0.9.3 (TopAppBar.kt, Scaffold.kt).

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import '../models/yoru_theme_tokens.dart';
import 'miuix_motion.dart';

/// Shared MIUIX scaffold with collapsible [MiuixTopAppBar] or pinned [MiuixSmallTopAppBar],
/// optional docked/floating bottom bar, and `0.2` parallax support for pushed subpages.
class MiuixScaffold extends StatefulWidget {
  const MiuixScaffold({
    super.key,
    required this.title,
    required this.bodyBuilder,
    this.subtitle = '',
    this.navigationIcon,
    this.actions = const <Widget>[],
    this.bottomContent,
    this.bottomBar,
    this.floatingBottomBar,
    this.pinned = false,
    this.backgroundColor,
    this.scrollController,
  });

  final String title;
  final String subtitle;
  final Widget? navigationIcon;
  final List<Widget> actions;
  final Widget? bottomContent;
  final Widget? bottomBar;
  final Widget? floatingBottomBar;
  final bool pinned;
  final Color? backgroundColor;
  final ScrollController? scrollController;
  final Widget Function(
    BuildContext context,
    ScrollController controller,
    double topInset,
  )
  bodyBuilder;

  @override
  State<MiuixScaffold> createState() => _MiuixScaffoldState();
}

class _MiuixScaffoldState extends State<MiuixScaffold>
    with TickerProviderStateMixin {
  late final ScrollController _internalController;
  ScrollController get _controller =>
      widget.scrollController ?? _internalController;

  double _collapseOffset = 0; // 0.._expansionHeight
  double _expansionHeight = 44; // Measured large title height
  bool _smallTitleVisible = false;

  late final AnimationController _smallTitleAlpha;
  late final AnimationController _smallTitleY;

  @override
  void initState() {
    super.initState();
    _internalController = ScrollController();
    _smallTitleAlpha = AnimationController(
      vsync: this,
      value: 0.0,
      lowerBound: 0,
      upperBound: 1,
    );
    _smallTitleY = AnimationController(
      vsync: this,
      value: 20.0,
      lowerBound: -40,
      upperBound: 40,
    );
    _controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(MiuixScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      (oldWidget.scrollController ?? _internalController).removeListener(
        _onScroll,
      );
      _controller.addListener(_onScroll);
    }
  }

  void _onScroll() {
    if (widget.pinned || !_controller.hasClients) return;
    final double offset = _controller.offset.clamp(0.0, _expansionHeight);
    if ((offset - _collapseOffset).abs() < 0.1) return;
    setState(() {
      _collapseOffset = offset;
    });
    _updateSmallTitleVisibility();
  }

  void _updateSmallTitleVisibility() {
    final double frac = _expansionHeight > 0
        ? (_collapseOffset / _expansionHeight)
        : 0.0;
    final bool nextVisible = frac * 3.0 >= 1.0;
    if (nextVisible == _smallTitleVisible) return;
    _smallTitleVisible = nextVisible;
    final bool animations = YoruTheme.of(context).animationsEnabled;
    final double targetAlpha = nextVisible ? 1.0 : 0.0;
    final double targetY = nextVisible ? 0.0 : 20.0;
    if (!animations) {
      _smallTitleAlpha.value = targetAlpha;
      _smallTitleY.value = targetY;
      return;
    }
    final SpringDescription spec = nextVisible
        ? folmeSpring(damping: 1.0, response: 0.3)
        : folmeSpring(damping: 1.0, response: 0.15);
    _smallTitleAlpha.animateWith(
      SpringSimulation(spec, _smallTitleAlpha.value, targetAlpha, 0),
    );
    _smallTitleY.animateWith(
      SpringSimulation(spec, _smallTitleY.value, targetY, 0),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _internalController.dispose();
    _smallTitleAlpha.dispose();
    _smallTitleY.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    final double statusTop = MediaQuery.paddingOf(context).top;
    final double collapsedFraction = widget.pinned || _expansionHeight <= 0
        ? 1.0
        : (_collapseOffset / _expansionHeight).clamp(0.0, 1.0);
    final double largeTitleAlpha = widget.pinned
        ? 0.0
        : (1.0 - (collapsedFraction * 3.0).clamp(0.0, 1.0));

    final double expandedBottomPad = widget.subtitle.isNotEmpty
        ? YoruMetrics.topAppBarSubtitleBottomPadding
        : YoruMetrics.topAppBarLargeTitleBottomPadding;
    final double currentBarHeight = widget.pinned
        ? YoruMetrics.topAppBarCollapsedHeight
        : YoruMetrics.topAppBarCollapsedHeight +
              (_expansionHeight * (1.0 - collapsedFraction)) +
              expandedBottomPad;

    final Widget scaffold = Scaffold(
      backgroundColor: widget.backgroundColor ?? colors.surface,
      bottomNavigationBar: widget.bottomBar,
      body: Stack(
        children: <Widget>[
          NotificationListener<ScrollEndNotification>(
            onNotification: (ScrollEndNotification notification) {
              if (!widget.pinned &&
                  _controller.hasClients &&
                  collapsedFraction > 0.01 &&
                  collapsedFraction < 0.99) {
                final double snapTarget = collapsedFraction < 0.5
                    ? 0.0
                    : _expansionHeight;
                final bool animations = YoruTheme.of(context).animationsEnabled;
                if (animations) {
                  _controller.animateTo(
                    snapTarget,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                  );
                } else {
                  _controller.jumpTo(snapTarget);
                }
              }
              return false;
            },
            child: widget.bodyBuilder(
              context,
              _controller,
              statusTop +
                  currentBarHeight +
                  (widget.bottomContent != null ? 52 : 0),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              color: widget.backgroundColor ?? colors.surface,
              padding: EdgeInsets.only(top: statusTop),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    height: currentBarHeight,
                    child: ClipRect(
                      child: Stack(
                        children: <Widget>[
                          if (!widget.pinned)
                            Positioned(
                              top:
                                  YoruMetrics.topAppBarCollapsedHeight -
                                  _collapseOffset,
                              left: YoruMetrics.topAppBarTitlePadding,
                              right: YoruMetrics.topAppBarTitlePadding,
                              child: _MeasureHeight(
                                onMeasured: (double h) {
                                  if (h > 0 &&
                                      (h - _expansionHeight).abs() > 0.5) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                          if (mounted) {
                                            setState(
                                              () => _expansionHeight = h,
                                            );
                                          }
                                        });
                                  }
                                },
                                child: Opacity(
                                  opacity: largeTitleAlpha,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        widget.title,
                                        style: textStyles.title1.copyWith(
                                          color: colors.onSurface,
                                          fontWeight: FontWeight.normal,
                                        ),
                                      ),
                                      if (widget.subtitle.isNotEmpty)
                                        Text(
                                          widget.subtitle,
                                          style: textStyles.body2.copyWith(
                                            color:
                                                colors.onSurfaceVariantSummary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          SizedBox(
                            height: widget.pinned
                                ? YoruMetrics.smallTopAppBarCenterHeight
                                : YoruMetrics.topAppBarCollapsedHeight,
                            child: Row(
                              children: <Widget>[
                                if (widget.navigationIcon != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: YoruMetrics
                                          .topAppBarNavigationIconPadding,
                                    ),
                                    child: widget.navigationIcon,
                                  )
                                else
                                  const SizedBox(
                                    width: YoruMetrics
                                        .topAppBarNavigationIconPadding,
                                  ),
                                Expanded(
                                  child: widget.pinned
                                      ? _SmallTitleHeader(
                                          title: widget.title,
                                          subtitle: widget.subtitle,
                                          colors: colors,
                                          textStyles: textStyles,
                                        )
                                      : AnimatedBuilder(
                                          animation: Listenable.merge(
                                            <Listenable>[
                                              _smallTitleAlpha,
                                              _smallTitleY,
                                            ],
                                          ),
                                          builder:
                                              (
                                                BuildContext context,
                                                Widget? child,
                                              ) {
                                                return Opacity(
                                                  opacity: _smallTitleAlpha
                                                      .value
                                                      .clamp(0.0, 1.0),
                                                  child: Transform.translate(
                                                    offset: Offset(
                                                      0,
                                                      _smallTitleY.value,
                                                    ),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                          child: _SmallTitleHeader(
                                            title: widget.title,
                                            subtitle: widget.subtitle,
                                            colors: colors,
                                            textStyles: textStyles,
                                          ),
                                        ),
                                ),
                                if (widget.actions.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: YoruMetrics
                                          .topAppBarActionIconPadding,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: widget.actions,
                                    ),
                                  )
                                else
                                  const SizedBox(
                                    width:
                                        YoruMetrics.topAppBarActionIconPadding,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.bottomContent != null) widget.bottomContent!,
                ],
              ),
            ),
          ),
          if (widget.floatingBottomBar != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: widget.floatingBottomBar!,
            ),
        ],
      ),
    );

    // Apply OpenRecorder's 0.2 width left parallax when a subpage is pushed over this route.
    final Animation<double>? secondary = ModalRoute.of(
      context,
    )?.secondaryAnimation;
    if (secondary == null) return scaffold;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        return AnimatedBuilder(
          animation: secondary,
          builder: (BuildContext context, Widget? child) {
            final double t = Curves.easeInOut.transform(secondary.value);
            return Stack(
              children: <Widget>[
                Transform.translate(
                  offset: Offset(
                    -width * YoruMetrics.subpageParallaxFraction * t,
                    0,
                  ),
                  child: child,
                ),
                if (t > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withValues(
                          alpha: YoruMetrics.subpageDimAmount * t,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
          child: scaffold,
        );
      },
    );
  }
}

/// OpenRecorder-style right-to-left settings subpage transition.
class MiuixSubpageRoute<T> extends PageRouteBuilder<T> {
  MiuixSubpageRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: YoruMetrics.subpageTransitionDuration,
        reverseTransitionDuration: YoruMetrics.subpageTransitionDuration,
        pageBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
            ) => builder(context),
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
              );
              return AnimatedBuilder(
                animation: eased,
                child: child,
                builder: (BuildContext context, Widget? child) {
                  final double t = eased.value;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(
                      YoruMetrics.subpageCornerRadius * (1 - t),
                    ),
                    child: Transform.translate(
                      offset: Offset(
                        MediaQuery.sizeOf(context).width * (1 - t),
                        0,
                      ),
                      child: child,
                    ),
                  );
                },
              );
            },
      );
}

class _SmallTitleHeader extends StatelessWidget {
  const _SmallTitleHeader({
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.textStyles,
  });

  final String title;
  final String subtitle;
  final YoruColors colors;
  final YoruTextStyles textStyles;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          title,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: textStyles.title3.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: textStyles.body2.copyWith(
              color: colors.onSurfaceVariantSummary,
            ),
          ),
      ],
    );
  }
}

class _MeasureHeight extends StatefulWidget {
  const _MeasureHeight({required this.onMeasured, required this.child});

  final ValueChanged<double> onMeasured;
  final Widget child;

  @override
  State<_MeasureHeight> createState() => _MeasureHeightState();
}

class _MeasureHeightState extends State<_MeasureHeight> {
  double _lastHeight = 0;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final RenderObject? ro = context.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        final double h = math.max(1.0, ro.size.height);
        if ((h - _lastHeight).abs() > 0.5) {
          _lastHeight = h;
          widget.onMeasured(h);
        }
      }
    });
    return widget.child;
  }
}
