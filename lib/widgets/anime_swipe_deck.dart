// SPDX-License-Identifier: GPL-3.0-only

import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../data/anilist_client.dart';
import '../data/anime_library_store.dart';
import '../models/yoru_theme_tokens.dart';

/// A stack of cover cards. Swipe left to skip, right to complete, tap to open.
class AnimeSwipeDeck extends StatefulWidget {
  const AnimeSwipeDeck({
    super.key,
    required this.entries,
    required this.client,
    required this.onTap,
    required this.onSkip,
    required this.onComplete,
    required this.onUndo,
  });

  final List<AnimeLibraryRecord> entries;
  final AniListClient client;
  final ValueChanged<AnimeLibraryRecord> onTap;
  final ValueChanged<AnimeLibraryRecord> onSkip;
  final ValueChanged<AnimeLibraryRecord> onComplete;

  /// Receives the entry as it was before the swipe.
  final void Function(AnimeLibraryRecord entry, bool completed) onUndo;

  @override
  State<AnimeSwipeDeck> createState() => _AnimeSwipeDeckState();
}

class _AnimeSwipeDeckState extends State<AnimeSwipeDeck>
    with SingleTickerProviderStateMixin {
  // Unbounded so the spring can overshoot.
  late final AnimationController _motion = AnimationController.unbounded(
    vsync: this,
  );
  final Map<int, Future<AniListAnime>> _anime = <int, Future<AniListAnime>>{};
  final List<bool> _history = <bool>[];
  Offset _drag = Offset.zero;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  bool _busy = false;

  int get _index => _history.length;

  @override
  void initState() {
    super.initState();
    _motion.addListener(() {
      setState(() => _drag = Offset.lerp(_from, _to, _motion.value)!);
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Future<void> _move(Offset target, {bool spring = false}) async {
    if (!YoruTheme.of(context).animationsEnabled) {
      setState(() => _drag = target);
      return;
    }
    _from = _drag;
    _to = target;
    _motion.value = 0;
    if (spring) {
      await _motion.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 420, damping: 24),
          0,
          1,
          0,
          snapToEnd: true,
        ),
      );
    } else {
      await _motion.animateTo(
        1,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _release(double width, double velocity) async {
    if (_busy) return;
    _busy = true;
    final bool fling = velocity.abs() > 800;
    final double direction = fling ? velocity.sign : _drag.dx.sign;
    if (!fling && _drag.dx.abs() < width * .35) {
      await _move(Offset.zero, spring: true);
    } else {
      await _move(Offset(direction * width * 1.8, _drag.dy + 40));
      if (!mounted) return;
      final AnimeLibraryRecord entry = widget.entries[_index];
      final bool completed = direction > 0;
      (completed ? widget.onComplete : widget.onSkip)(entry);
      setState(() {
        _history.add(completed);
        _drag = Offset.zero;
      });
    }
    _busy = false;
  }

  Future<void> _undo(double width) async {
    if (_busy || _history.isEmpty) return;
    _busy = true;
    final bool completed = _history.removeLast();
    setState(() {
      _drag = Offset((completed ? 1 : -1) * width * 1.8, 40);
    });
    widget.onUndo(widget.entries[_index], completed);
    await _move(Offset.zero, spring: true);
    _busy = false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final double screen = constraints.maxWidth;
      // 75% of the width, narrower only if a short screen cannot fit a 2:3 card.
      final double width = math.min(
        screen * .75,
        math.max(0, constraints.maxHeight - 120) / 1.5,
      );
      final double height = width * 1.5;
      final int remaining = widget.entries.length - _index;
      final double progress = (_drag.dx.abs() / (screen * .35)).clamp(0.0, 1.0);
      return Column(
        children: <Widget>[
          Expanded(
            child: Center(
              child: remaining == 0
                  ? Text(
                      widget.entries.isEmpty
                          ? 'Nothing in this album yet.\n'
                                'Add anime from their detail page.'
                          : 'No more cards in this album.',
                      textAlign: TextAlign.center,
                    )
                  : SizedBox(
                      width: width,
                      height: height + 32,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          for (
                            int depth = math.min(remaining, 3) - 1;
                            depth >= 0;
                            depth--
                          )
                            _buildCard(
                              depth,
                              Size(width, height),
                              screen,
                              progress,
                            ),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(
            height: 72,
            child: _history.isEmpty
                ? null
                : Center(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => _undo(screen),
                      icon: const Icon(Icons.undo),
                      label: const Text('Undo'),
                    ),
                  ),
          ),
        ],
      );
    },
  );

  Widget _buildCard(int depth, Size size, double screen, double progress) {
    final AnimeLibraryRecord entry = widget.entries[_index + depth];
    final bool top = depth == 0;
    // Cards behind move up a step as the top card is dragged away.
    final double level = top ? 0 : depth - progress;
    final double angle = top
        ? (_drag.dx / screen * .3).clamp(-.26, .26)
        : (depth.isOdd ? .035 : -.035) * level;
    final Widget card = SizedBox.fromSize(
      size: size,
      child: _DeckCard(
        entry: entry,
        anime: _anime.putIfAbsent(
          entry.animeId,
          () => widget.client.anime(entry.animeId),
        ),
        stamp: !top || _drag.dx == 0
            ? null
            : (_drag.dx > 0 ? 'Completed' : 'Skip'),
        stampOpacity: progress,
      ),
    );
    return Positioned(
      key: ValueKey<int>(entry.animeId),
      left: 0,
      top: 0,
      child: Transform.translate(
        offset: top ? _drag : Offset(0, level * 16),
        child: Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: 1 - level * .05,
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              // _busy is read when the gesture fires, not when this was built.
              onTap: top
                  ? () {
                      if (!_busy) widget.onTap(entry);
                    }
                  : null,
              onPanUpdate: top
                  ? (DragUpdateDetails details) {
                      if (!_busy) setState(() => _drag += details.delta);
                    }
                  : null,
              onPanEnd: top
                  ? (DragEndDetails details) => _release(
                      screen,
                      details.velocity.pixelsPerSecond.dx,
                    )
                  : null,
              child: card,
            ),
          ),
        ),
      ),
    );
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({
    required this.entry,
    required this.anime,
    required this.stamp,
    required this.stampOpacity,
  });
  final AnimeLibraryRecord entry;
  final Future<AniListAnime> anime;
  final String? stamp;
  final double stampOpacity;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: const <BoxShadow>[
        BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 8)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: FutureBuilder<AniListAnime>(
        future: anime,
        builder: (BuildContext context, AsyncSnapshot<AniListAnime> snapshot) {
          final AniListAnime? data = snapshot.data == null
              ? null
              : entry.apply(snapshot.data!);
          final String line = <String>[
            ...?data?.genres.take(2),
            if (data?.seasonYear != null) '${data!.seasonYear}',
            if (data?.episodes != null) '${data!.episodes} eps',
          ].join(' · ');
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              DeckCover(url: data?.coverImage ?? ''),
              const DeckScrim(),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      data?.title ?? entry.title ?? 'Anime #${entry.animeId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      line.isEmpty ? entry.category : line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              if (stamp != null)
                Positioned(
                  top: 20,
                  left: stamp == 'Completed' ? 18 : null,
                  right: stamp == 'Skip' ? 18 : null,
                  child: Opacity(
                    opacity: stampOpacity,
                    child: Chip(label: Text(stamp!)),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class DeckCover extends StatelessWidget {
  const DeckCover({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    final Widget blank = ColoredBox(
      color: YoruTheme.colorsOf(context).surfaceContainerHigh,
      child: const Center(child: Icon(Icons.movie_outlined)),
    );
    if (url.isEmpty) return blank;
    return Image.network(
      url,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => blank,
    );
  }
}

/// Darkens the bottom of a cover so white text stays readable.
class DeckScrim extends StatelessWidget {
  const DeckScrim({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.center,
        end: Alignment.bottomCenter,
        colors: <Color>[Colors.transparent, Colors.black87],
      ),
    ),
  );
}
