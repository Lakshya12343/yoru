// SPDX-License-Identifier: GPL-3.0-only
// NavigationBar & RecorderFloatingNavigationBar reproduced from OpenRecorder (RecorderApp.kt)
// and compose-miuix-ui 0.9.3 (NavigationBar.kt).

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import '../models/yoru_theme_tokens.dart';
import 'miuix_motion.dart';
import 'yoru_icons.dart';

class MiuixNavDestination {
  const MiuixNavDestination({required this.label, required this.icon});

  final String label;
  final YoruIconKind icon;
}

/// Exact reproduction of MIUIX docked [NavigationBar] (`64.dp` items, `0.75.dp` top divider).
class MiuixDockedNavigationBar extends StatelessWidget {
  const MiuixDockedNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<MiuixNavDestination> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: colors.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            height: YoruMetrics.dividerThickness,
            width: double.infinity,
            color: colors.dividerLine,
          ),
          SizedBox(
            height: YoruMetrics.navBarItemHeight,
            child: Row(
              children: List<Widget>.generate(items.length, (int index) {
                return Expanded(
                  child: _DockedNavigationItem(
                    item: items[index],
                    selected: index == selectedIndex,
                    onTap: () => onSelected(index),
                  ),
                );
              }),
            ),
          ),
          if (bottomInset > 0) SizedBox(height: bottomInset),
        ],
      ),
    );
  }
}

class _DockedNavigationItem extends StatefulWidget {
  const _DockedNavigationItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final MiuixNavDestination item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_DockedNavigationItem> createState() => _DockedNavigationItemState();
}

class _DockedNavigationItemState extends State<_DockedNavigationItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    final Color base = colors.onSurfaceContainer;
    final Color tint = _pressed
        ? base.withValues(
            alpha: widget.selected
                ? YoruMetrics.navBarSelectedPressedAlpha
                : YoruMetrics.navBarUnselectedPressedAlpha,
          )
        : widget.selected
        ? base
        : base.withValues(alpha: YoruMetrics.navBarUnselectedAlpha);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(
              top: YoruMetrics.navBarIconTopPadding,
            ),
            child: YoruIcon(
              widget.item.icon,
              size: YoruMetrics.navBarIconSize,
              color: tint,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              bottom: YoruMetrics.navBarBottomPadding,
            ),
            child: Text(
              widget.item.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: textStyles.body2.fontFamily,
                fontSize: YoruMetrics.navBarLabelFontSize,
                fontWeight: widget.selected
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: tint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Exact reproduction of OpenRecorder's `RecorderFloatingNavigationBar` (`RecorderApp.kt`).
class MiuixFloatingNavigationBar extends StatefulWidget {
  const MiuixFloatingNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<MiuixNavDestination> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<MiuixFloatingNavigationBar> createState() =>
      _MiuixFloatingNavigationBarState();
}

class _MiuixFloatingNavigationBarState extends State<MiuixFloatingNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _indicatorController;
  double _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.selectedIndex.toDouble();
    _indicatorController = AnimationController.unbounded(
      vsync: this,
      value: _currentIndex,
    );
  }

  @override
  void didUpdateWidget(MiuixFloatingNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final double target = widget.selectedIndex.toDouble();
      final bool animations = YoruTheme.of(context).animationsEnabled;
      if (!animations) {
        _indicatorController.value = target;
      } else {
        final SpringDescription spring = miuixSpring(
          dampingRatio: 0.85,
          stiffness: 500,
        );
        _indicatorController.animateWith(
          SpringSimulation(spring, _indicatorController.value, target, 0),
        );
      }
      _currentIndex = target;
    }
  }

  @override
  void dispose() {
    _indicatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return SizedBox(
      height:
          YoruMetrics.floatingBarHeight +
          (YoruMetrics.floatingBarBottomSpacing * 2) +
          bottomInset,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          YoruMetrics.floatingBarHorizontalPadding,
          YoruMetrics.floatingBarBottomSpacing,
          YoruMetrics.floatingBarHorizontalPadding,
          YoruMetrics.floatingBarBottomSpacing + bottomInset,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: YoruMetrics.floatingBarMaxWidth,
            ),
            child: Material(
              elevation: YoruMetrics.floatingBarElevation,
              shadowColor: Colors.black.withValues(alpha: 0.25),
              color: colors.surfaceContainer,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: YoruMetrics.floatingBarHeight,
                child: Padding(
                  padding: const EdgeInsets.all(
                    YoruMetrics.floatingBarInnerPadding,
                  ),
                  child: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                          final int count = widget.items.isEmpty
                              ? 1
                              : widget.items.length;
                          final double itemWidth = constraints.maxWidth / count;
                          return Stack(
                            children: <Widget>[
                              AnimatedBuilder(
                                animation: _indicatorController,
                                builder: (BuildContext context, Widget? child) {
                                  final double clamped = _indicatorController
                                      .value
                                      .clamp(0.0, (count - 1).toDouble());
                                  return Transform.translate(
                                    offset: Offset(itemWidth * clamped, 0),
                                    child: child,
                                  );
                                },
                                child: Container(
                                  width: itemWidth,
                                  height: double.infinity,
                                  decoration: ShapeDecoration(
                                    color: colors.primary.withValues(
                                      alpha:
                                          YoruMetrics.floatingBarIndicatorAlpha,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                ),
                              ),
                              Row(
                                children: List<Widget>.generate(
                                  widget.items.length,
                                  (int index) {
                                    return Expanded(
                                      child: _FloatingNavTab(
                                        item: widget.items[index],
                                        selected: index == widget.selectedIndex,
                                        onTap: () => widget.onSelected(index),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavTab extends StatefulWidget {
  const _FloatingNavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final MiuixNavDestination item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_FloatingNavTab> createState() => _FloatingNavTabState();
}

class _FloatingNavTabState extends State<_FloatingNavTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.85,
      upperBound: 1.05,
    );
  }

  void _setPressed(bool pressed) {
    final bool animations = YoruTheme.of(context).animationsEnabled;
    final double target = pressed ? YoruMetrics.floatingBarPressScale : 1.0;
    if (!animations) {
      _pressController.value = target;
      return;
    }
    final SpringDescription spring = miuixSpring(
      dampingRatio: 0.8,
      stiffness: 600,
    );
    _pressController.animateWith(
      SpringSimulation(spring, _pressController.value, target, 0),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final YoruColors colors = YoruTheme.colorsOf(context);
    final YoruTextStyles textStyles = YoruTheme.textStylesOf(context);
    final Color contentColor = widget.selected
        ? Color.lerp(colors.onSurfaceContainer, colors.primary, 0.18)!
        : colors.onSurfaceContainer;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (BuildContext context, Widget? child) {
          return Transform.scale(scale: _pressController.value, child: child);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            YoruIcon(
              widget.item.icon,
              size: YoruMetrics.floatingBarIconSize,
              color: contentColor,
            ),
            const SizedBox(height: YoruMetrics.floatingBarIconLabelGap),
            Text(
              widget.item.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: textStyles.body2.fontFamily,
                fontSize: YoruMetrics.navBarLabelFontSize,
                height: 14 / 12,
                fontWeight: FontWeight.normal,
                color: contentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
