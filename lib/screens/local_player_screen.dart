// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volume_controller/volume_controller.dart';

import '../data/settings_controller.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_top_app_bar.dart';

class LocalPlayerHome extends StatelessWidget {
  const LocalPlayerHome({super.key, required this.settings});
  final SettingsController settings;

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: 'Yoru',
    subtitle: 'Your local anime library',
    pinned: false,
    bodyBuilder:
        (BuildContext context, ScrollController controller, double topInset) =>
            ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(20, topInset + 24, 20, 32),
              children: <Widget>[
                const SizedBox(height: 100),
                Icon(
                  Icons.play_circle_outline,
                  size: 54,
                  color: YoruTheme.colorsOf(context).primary,
                ),
                const SizedBox(height: 18),
                Text(
                  'Your anime, ready when you are.',
                  textAlign: TextAlign.center,
                  style: YoruTheme.textStylesOf(context).body1,
                ),
                const SizedBox(height: 24),
                Center(
                  child: FilledButton.icon(
                    onPressed: () async {
                      final List<PlatformFile> result =
                          await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: const <String>['mp4', 'mkv'],
                          );
                      final String? path = result.isEmpty
                          ? null
                          : result.single.path;
                      if (path == null || !context.mounted) return;
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              LocalPlayerScreen(path: path, settings: settings),
                          fullscreenDialog: true,
                        ),
                      );
                    },
                    icon: const Icon(Icons.video_file_outlined),
                    label: const Text('Choose a video'),
                  ),
                ),
              ],
            ),
  );
}

class LocalPlayerScreen extends StatefulWidget {
  const LocalPlayerScreen({
    super.key,
    required this.path,
    required this.settings,
  });
  final String path;
  final SettingsController settings;

  @override
  State<LocalPlayerScreen> createState() => _LocalPlayerScreenState();
}

class _LocalPlayerScreenState extends State<LocalPlayerScreen> {
  late final Player _player;
  late final VideoController _video;
  StreamSubscription<Duration>? _positionSubscription;
  bool _controlsVisible = true;
  bool _locked = false;
  bool _fast = false;
  bool _scrubbing = false;
  double _zoom = 1;
  double _scaleStart = 1;
  double _dragStartX = 0;
  Duration _scrubStart = Duration.zero;
  Duration _previewPosition = Duration.zero;
  double _brightness = .5;
  double _volume = .5;
  int _lastSavedSecond = -1;
  Timer? _hideTimer;
  final Map<String, StreamSubscription<dynamic>> _subscriptions = {};

  PlayerSettings get _settings => widget.settings.player;

  @override
  void initState() {
    super.initState();
    _player = Player(configuration: const PlayerConfiguration(title: 'Yoru'));
    _video = VideoController(_player);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    ScreenBrightness.instance.application
        .then((v) => _brightness = v)
        .catchError((_) => _brightness = .5);
    VolumeController.instance.showSystemUI = false;
    VolumeController.instance
        .getVolume()
        .then((v) => _volume = v)
        .catchError((_) => _volume = .5);
    _initializePlayback();
    _resetHideTimer();
  }

  Future<void> _initializePlayback() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int resumeAt = prefs.getInt(_progressKey) ?? 0;
    final PlatformPlayer? platform = _player.platform;
    if (platform is NativePlayer) {
      await platform.setProperty(
        'hwdec',
        _settings.hardwareDecoding ? 'auto-safe' : 'no',
      );
    }
    await _player.open(Media(widget.path));
    if (resumeAt > 0 && mounted) {
      await _player.seek(Duration(milliseconds: resumeAt));
    }
    _positionSubscription = _player.stream.position.listen((Duration position) {
      _savePosition(position);
    });
    _subscriptions['playing'] = _player.stream.completed.listen((bool done) {
      if (done) _savePosition(Duration.zero);
    });
  }

  String get _progressKey => 'yoru_playback_${widget.path.hashCode}';

  Future<void> _savePosition(Duration position) async {
    final int second = position.inSeconds;
    if (second == _lastSavedSecond) return;
    _lastSavedSecond = second;
    final int duration = _player.state.duration.inMilliseconds;
    if (duration > 0 && position.inMilliseconds > duration * .95) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_progressKey);
      return;
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_progressKey, position.inMilliseconds);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _positionSubscription?.cancel();
    for (final StreamSubscription<dynamic> sub in _subscriptions.values) {
      sub.cancel();
    }
    _player.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _resetHideTimer() {
    _hideTimer?.cancel();
    if (!_controlsVisible || _locked) return;
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    if (_locked) {
      setState(() => _locked = false);
      return;
    }
    setState(() => _controlsVisible = !_controlsVisible);
    _resetHideTimer();
  }

  Future<void> _seekBy(int seconds) async {
    final Duration next = _player.state.position + Duration(seconds: seconds);
    final Duration max = _player.state.duration;
    await _player.seek(
      next < Duration.zero
          ? Duration.zero
          : next > max
          ? max
          : next,
    );
  }

  Future<void> _capture() async {
    final Uint8List? bytes = await _player.screenshot(format: 'image/png');
    if (bytes == null) return;
    final Directory dir = await getApplicationDocumentsDirectory();
    final String name = 'yoru_${DateTime.now().millisecondsSinceEpoch}.png';
    await File('${dir.path}/$name').writeAsBytes(bytes);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Screenshot saved to ${dir.path}/$name')),
      );
    }
  }

  Future<void> _changeFit() async {
    const List<String> modes = <String>['contain', 'cover', 'fill'];
    final int next = (modes.indexOf(_settings.fitMode) + 1) % modes.length;
    await widget.settings.updatePlayer((p) => p.copyWith(fitMode: modes[next]));
    if (mounted) setState(() => _zoom = 1);
  }

  BoxFit get _fit => switch (_settings.fitMode) {
    'cover' => BoxFit.cover,
    'fill' => BoxFit.fill,
    _ => BoxFit.contain,
  };

  void _onGestureStart(ScaleStartDetails d) {
    if (_locked) return;
    _dragStartX = d.focalPoint.dx;
    _scrubStart = _player.state.position;
    _previewPosition = _scrubStart;
    _scrubbing = false;
    _scaleStart = _zoom;
  }

  void _onGestureUpdate(ScaleUpdateDetails d, Size size) {
    if (_locked) return;
    if (d.pointerCount > 1) {
      if (_settings.pinchZoomEnabled) {
        setState(() => _zoom = (_scaleStart * d.scale).clamp(1, 3));
      }
      return;
    }
    final double dx = d.focalPointDelta.dx;
    final double dy = d.focalPointDelta.dy;
    if (dx.abs() > dy.abs() && _settings.scrubSwipeEnabled) {
      _scrubbing = true;
      final double seconds =
          (dx / size.width) * 180 * _settings.gestureSensitivity;
      final Duration next =
          _previewPosition + Duration(milliseconds: (seconds * 1000).round());
      final Duration max = _player.state.duration;
      setState(
        () => _previewPosition = next < Duration.zero
            ? Duration.zero
            : next > max
            ? max
            : next,
      );
    } else if (dy.abs() > dx.abs()) {
      final bool left = _dragStartX < size.width / 2;
      if (left && _settings.brightnessSwipeEnabled) {
        _brightness =
            (_brightness - dy / size.height * _settings.gestureSensitivity)
                .clamp(0, 1);
        ScreenBrightness.instance
            .setApplicationScreenBrightness(_brightness)
            .catchError((_) {});
      } else if (!left && _settings.volumeSwipeEnabled) {
        _volume = (_volume - dy / size.height * _settings.gestureSensitivity)
            .clamp(0, 1);
        VolumeController.instance.setVolume(_volume).catchError((_) {});
      }
    }
  }

  Future<void> _onGestureEnd(ScaleEndDetails _) async {
    if (_scrubbing) await _player.seek(_previewPosition);
    _scrubbing = false;
    _resetHideTimer();
  }

  String _time(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final int h = d.inHours;
    return h > 0
        ? '$h:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}'
        : '${d.inMinutes}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final double w = size.width;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        onDoubleTapDown: (d) => _dragStartX = d.localPosition.dx,
        onDoubleTap: () {
          if (_locked || !_settings.doubleTapSeekEnabled) return;
          _seekBy(
            _dragStartX < w / 2
                ? -_settings.seekLengthSeconds
                : _settings.seekLengthSeconds,
          );
        },
        onLongPressStart: (_) async {
          if (_settings.holdSpeedEnabled && !_locked) {
            _fast = true;
            await _player.setRate(_settings.holdSpeed);
            if (mounted) setState(() {});
          }
        },
        onLongPressEnd: (_) async {
          if (_fast) {
            _fast = false;
            await _player.setRate(1);
            if (mounted) setState(() {});
          }
        },
        onScaleStart: _onGestureStart,
        onScaleUpdate: (d) => _onGestureUpdate(d, size),
        onScaleEnd: _onGestureEnd,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Center(
              child: Transform.scale(
                scale: _zoom,
                child: Video(controller: _video, fit: _fit),
              ),
            ),
            StreamBuilder<String>(
              stream: _player.stream.error,
              builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Unable to play this file.\n${snapshot.data}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                );
              },
            ),
            if (_controlsVisible && !_locked) ...<Widget>[
              _gradient(Alignment.topCenter, Alignment.bottomCenter),
              _gradient(Alignment.bottomCenter, Alignment.topCenter),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      Expanded(
                        child: Text(
                          widget.path.split(Platform.pathSeparator).last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      PopupMenuButton<double>(
                        tooltip: 'Playback speed',
                        icon: const Icon(Icons.speed, color: Colors.white),
                        onSelected: _player.setRate,
                        itemBuilder: (_) => <PopupMenuEntry<double>>[
                          for (final double v in <double>[
                            .5,
                            .75,
                            1,
                            1.25,
                            1.5,
                            1.75,
                            2,
                          ])
                            PopupMenuItem<double>(
                              value: v,
                              child: Text('${v}x'),
                            ),
                        ],
                      ),
                      IconButton(
                        tooltip: 'Fit mode',
                        onPressed: _changeFit,
                        icon: Icon(
                          _settings.fitMode == 'contain'
                              ? Icons.fit_screen
                              : _settings.fitMode == 'cover'
                              ? Icons.crop
                              : Icons.aspect_ratio,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Lock screen',
                        onPressed: () => setState(() => _locked = true),
                        icon: const Icon(
                          Icons.lock_outline,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    IconButton(
                      iconSize: 42,
                      color: Colors.white,
                      onPressed: () => _seekBy(-_settings.seekLengthSeconds),
                      icon: const Icon(Icons.replay_10),
                    ),
                    IconButton(
                      iconSize: 62,
                      color: Colors.white,
                      onPressed: _player.playOrPause,
                      icon: StreamBuilder<bool>(
                        stream: _player.stream.playing,
                        initialData: _player.state.playing,
                        builder: (_, s) => Icon(
                          s.data == true
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_fill,
                        ),
                      ),
                    ),
                    IconButton(
                      iconSize: 42,
                      color: Colors.white,
                      onPressed: () => _seekBy(_settings.seekLengthSeconds),
                      icon: const Icon(Icons.forward_10),
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: StreamBuilder<Duration>(
                      stream: _player.stream.position,
                      initialData: _player.state.position,
                      builder: (_, ps) => StreamBuilder<Duration>(
                        stream: _player.stream.duration,
                        initialData: _player.state.duration,
                        builder: (_, ds) {
                          final Duration position = _scrubbing
                              ? _previewPosition
                              : ps.data ?? Duration.zero;
                          final Duration duration = ds.data ?? Duration.zero;
                          return Row(
                            children: <Widget>[
                              Text(
                                _time(position),
                                style: const TextStyle(color: Colors.white),
                              ),
                              Expanded(
                                child: Slider(
                                  value: duration.inMilliseconds == 0
                                      ? 0
                                      : (position.inMilliseconds /
                                                duration.inMilliseconds)
                                            .clamp(0, 1),
                                  onChanged: (v) => setState(() {
                                    _scrubbing = true;
                                    _previewPosition = Duration(
                                      milliseconds:
                                          (duration.inMilliseconds * v).round(),
                                    );
                                  }),
                                  onChangeEnd: (v) {
                                    _player.seek(
                                      Duration(
                                        milliseconds:
                                            (duration.inMilliseconds * v)
                                                .round(),
                                      ),
                                    );
                                    setState(() => _scrubbing = false);
                                  },
                                ),
                              ),
                              Text(
                                _time(duration),
                                style: const TextStyle(color: Colors.white),
                              ),
                              IconButton(
                                tooltip: 'Screenshot',
                                onPressed: _capture,
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  color: Colors.white,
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
            ],
            if (_locked)
              Center(
                child: IconButton.filledTonal(
                  tooltip: 'Unlock screen',
                  onPressed: () => setState(() => _locked = false),
                  icon: const Icon(Icons.lock_open),
                ),
              ),
            if (_fast)
              const Align(
                alignment: Alignment.topCenter,
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '2× speed',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gradient(Alignment begin, Alignment end) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: begin,
          end: end,
          colors: const <Color>[Color(0x99000000), Colors.transparent],
        ),
      ),
    ),
  );
}
