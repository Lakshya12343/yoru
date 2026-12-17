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
import 'package:volume_controller/volume_controller.dart';

import '../data/recent_videos_store.dart';
import '../data/episode_label.dart';
import '../data/playback_continuity.dart';
import '../data/local_library.dart';
import '../data/local_library_scanner.dart';
import '../data/subtitle_renderer_config.dart';
import '../data/settings_controller.dart';
import '../data/yoru_audio_handler.dart';
import '../data/anilist_client.dart';
import 'anilist_screens.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_components.dart';
import '../widgets/miuix_motion.dart' show MiuixPressable;
import '../widgets/miuix_top_app_bar.dart';

class InAppMiniPlayerController extends ChangeNotifier {
  InAppMiniPlayerController._();
  static final InAppMiniPlayerController instance =
      InAppMiniPlayerController._();
  String? path;
  SettingsController? settings;
  YoruAudioHandler? audioHandler;
  List<LocalEpisode> localSeriesEpisodes = const <LocalEpisode>[];
  String? localSourceUri;
  List<String> subtitlePaths = const <String>[];
  bool get isVisible =>
      path != null && settings != null && audioHandler != null;
  bool owns(String value) => isVisible && path == value;

  /// True while a pushed page draws the mini player instead of the app shell.
  bool get hostedOnSubpage => _hostedOnSubpage;
  bool _hostedOnSubpage = false;
  set hostedOnSubpage(bool value) {
    if (_hostedOnSubpage == value) return;
    _hostedOnSubpage = value;
    notifyListeners();
  }

  void show(
    String value,
    SettingsController appSettings,
    YoruAudioHandler audio, {
    List<LocalEpisode> episodes = const <LocalEpisode>[],
    String? sourceUri,
    List<String> subtitles = const <String>[],
  }) {
    path = value;
    settings = appSettings;
    audioHandler = audio;
    localSeriesEpisodes = episodes;
    localSourceUri = sourceUri;
    subtitlePaths = subtitles;
    notifyListeners();
  }

  void clear() {
    path = null;
    settings = null;
    audioHandler = null;
    localSeriesEpisodes = const <LocalEpisode>[];
    localSourceUri = null;
    subtitlePaths = const <String>[];
    notifyListeners();
  }
}

class InAppMiniPlayerCard extends StatefulWidget {
  const InAppMiniPlayerCard({super.key, required this.controller});
  final InAppMiniPlayerController controller;

  @override
  State<InAppMiniPlayerCard> createState() => _InAppMiniPlayerCardState();
}

class _InAppMiniPlayerCardState extends State<InAppMiniPlayerCard>
    with WidgetsBindingObserver {
  static const MethodChannel _pipChannel = MethodChannel('com.yoru.app/pip');
  final PlaybackContinuityStore _continuity = const PlaybackContinuityStore();
  StreamSubscription<Duration>? _positionSubscription;
  int _lastSavedSecond = -1;
  bool _pausedForBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final YoruAudioHandler? audio = widget.controller.audioHandler;
    final SettingsController? settings = widget.controller.settings;
    if (audio != null) {
      _positionSubscription = audio.player.stream.position.listen(
        _savePosition,
      );
    }
    if (settings != null) {
      _pipChannel.invokeMethod<void>('setEnabled', <String, Object>{
        'enabled': settings.player.systemPipEnabled,
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final YoruAudioHandler? audio = widget.controller.audioHandler;
    final SettingsController? settings = widget.controller.settings;
    if (audio == null || settings == null) return;
    if (state == AppLifecycleState.paused &&
        !settings.player.systemPipEnabled) {
      _pausedForBackground = audio.player.state.playing;
      if (_pausedForBackground) audio.pause();
      _savePosition(audio.player.state.position);
    } else if (state == AppLifecycleState.resumed && _pausedForBackground) {
      _pausedForBackground = false;
      audio.play();
    }
  }

  Future<void> _savePosition(Duration position) async {
    final String? path = widget.controller.path;
    if (path == null || _lastSavedSecond == position.inSeconds) return;
    _lastSavedSecond = position.inSeconds;
    final YoruAudioHandler? audio = widget.controller.audioHandler;
    final SettingsController? settings = widget.controller.settings;
    if (audio == null || settings == null) return;
    final Duration duration = audio.player.state.duration;
    final String? sourceUri = widget.controller.localSourceUri;
    if (reachedWatchedThreshold(
      position: position,
      duration: duration,
      thresholdPercent: settings.player.watchedThresholdPercent,
    )) {
      await _continuity.setEpisodeWatched(path, true);
      await _continuity.clearPosition(path);
      if (sourceUri != null) {
        await _continuity.setEpisodeWatched(sourceUri, true);
        await _continuity.clearPosition(sourceUri);
      }
      return;
    }
    await _continuity.savePosition(path, position);
    if (sourceUri != null) await _continuity.savePosition(sourceUri, position);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? path = widget.controller.path;
    final SettingsController? settings = widget.controller.settings;
    final YoruAudioHandler? audio = widget.controller.audioHandler;
    if (path == null || settings == null || audio == null) {
      return const SizedBox.shrink();
    }
    return MiuixCard(
      margin: EdgeInsets.zero,
      insideMargin: const EdgeInsets.all(8),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 112,
            height: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Video(
                controller: audio.videoController,
                controls: (_) => const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MiuixPressable(
              onTap: () {
                final List<LocalEpisode> episodes =
                    widget.controller.localSeriesEpisodes;
                final String? sourceUri = widget.controller.localSourceUri;
                final List<String> subtitles = widget.controller.subtitlePaths;
                widget.controller.clear();
                Navigator.of(context).push<void>(
                  MiuixSubpageRoute<void>(
                    builder: (_) => LocalPlayerScreen(
                      path: path,
                      settings: settings,
                      audioHandler: audio,
                      externalSubtitlePaths: subtitles,
                      localSeriesEpisodes: episodes,
                      localSourceUri: sourceUri,
                    ),
                  ),
                );
              },
              child: Text(
                episodeLabel(
                  path,
                  episode: widget.controller.localSeriesEpisodes
                      .where(
                        (LocalEpisode e) =>
                            e.sourceUri == widget.controller.localSourceUri,
                      )
                      .firstOrNull,
                ).title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Close mini player',
            onPressed: () async {
              await _savePosition(audio.player.state.position);
              await audio.pause();
              await _pipChannel.invokeMethod<void>(
                'setEnabled',
                <String, Object>{'enabled': false},
              );
              widget.controller.clear();
            },
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class LocalPlayerHome extends StatefulWidget {
  const LocalPlayerHome({
    super.key,
    required this.settings,
    this.audioHandler,
    this.aniListClient,
  });
  final SettingsController settings;
  final YoruAudioHandler? audioHandler;
  final AniListClient? aniListClient;

  @override
  State<LocalPlayerHome> createState() => _LocalPlayerHomeState();
}

class _LocalPlayerHomeState extends State<LocalPlayerHome> {
  final RecentVideosStore _recentStore = RecentVideosStore();
  final PlaybackContinuityStore _continuity = const PlaybackContinuityStore();
  List<String> _recent = <String>[];

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final List<String> paths = await _recentStore.load();
    if (mounted) setState(() => _recent = paths);
  }

  Future<void> _chooseVideo() async {
    if (widget.audioHandler == null) return;
    final List<PlatformFile> result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['mp4', 'mkv'],
    );
    final String? path = result.isEmpty ? null : result.single.path;
    if (path != null) await _openVideo(path);
  }

  Future<void> _openVideo(String path) async {
    await _recentStore.add(path);
    if (!mounted) return;
    setState(() {
      _recent.remove(path);
      _recent.insert(0, path);
    });
    await Navigator.of(context).push<void>(
      MiuixSubpageRoute<void>(
        builder: (_) => LocalPlayerScreen(
          path: path,
          settings: widget.settings,
          audioHandler: widget.audioHandler!,
        ),
      ),
    );
    await _loadRecent();
  }

  String _displayName(String path) => path.split(Platform.pathSeparator).last;

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: 'Yoru',
    subtitle: 'Your local anime library',
    pinned: false,
    bodyBuilder:
        (BuildContext context, ScrollController controller, double topInset) {
          final TextStyle sectionStyle = YoruTheme.textStylesOf(
            context,
          ).headline1;
          return ListView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(20, topInset + 24, 20, 32),
            children: <Widget>[
              AniListHomeFeed(
                settings: widget.settings,
                client: widget.aniListClient,
              ),
              const SizedBox(height: 16),
              const SizedBox(height: 48),
              Icon(
                Icons.play_circle_outline,
                size: 54,
                color: YoruTheme.colorsOf(context).primary,
              ),
              const SizedBox(height: 18),
              Text(
                _recent.isEmpty
                    ? 'Your anime, ready when you are.'
                    : 'Pick up where you left off.',
                textAlign: TextAlign.center,
                style: YoruTheme.textStylesOf(context).body1,
              ),
              const SizedBox(height: 24),
              Center(
                child: FilledButton.icon(
                  onPressed: widget.audioHandler == null ? null : _chooseVideo,
                  icon: const Icon(Icons.video_file_outlined),
                  label: const Text('Choose a video'),
                ),
              ),
              if (_recent.isNotEmpty) ...<Widget>[
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('Recent videos', style: sectionStyle),
                ),
                const SizedBox(height: 8),
                for (final String path in _recent)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MiuixCard(
                      margin: EdgeInsets.zero,
                      insideMargin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: ListTile(
                              leading: const Icon(Icons.play_circle_outline),
                              title: Text(
                                _displayName(path),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: FutureBuilder<bool>(
                                future: _continuity.isWatched(path),
                                builder: (context, snapshot) => Text(
                                  !File(path).existsSync()
                                      ? 'File unavailable — choose it again'
                                      : snapshot.data == true
                                      ? 'Watched · tap to replay'
                                      : 'Tap to continue',
                                ),
                              ),
                              onTap: File(path).existsSync()
                                  ? () => _openVideo(path)
                                  : null,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove from recent videos',
                            onPressed: () async {
                              await _recentStore.remove(path);
                              if (mounted) {
                                setState(() => _recent.remove(path));
                              }
                            },
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
  );
}

class LocalPlayerScreen extends StatefulWidget {
  const LocalPlayerScreen({
    super.key,
    required this.path,
    required this.settings,
    required this.audioHandler,
    this.externalSubtitlePaths = const <String>[],
    this.localSeriesEpisodes = const <LocalEpisode>[],
    this.localSourceUri,
  });
  final String path;
  final SettingsController settings;
  final YoruAudioHandler audioHandler;
  final List<String> externalSubtitlePaths;
  final List<LocalEpisode> localSeriesEpisodes;
  final String? localSourceUri;

  @override
  State<LocalPlayerScreen> createState() => _LocalPlayerScreenState();
}

class _LocalPlayerScreenState extends State<LocalPlayerScreen>
    with WidgetsBindingObserver {
  static const MethodChannel _pipChannel = MethodChannel('com.yoru.app/pip');
  static const MethodChannel _orientationChannel = MethodChannel(
    'com.yoru.app/orientation',
  );
  final GlobalKey _stageKey = GlobalKey();
  bool _fullRequested = false;
  bool _exitRequested = false;
  bool? _systemFull;
  SystemUiOverlayStyle _appOverlay = SystemUiOverlayStyle.dark;
  Player get _player => widget.audioHandler.player;
  VideoController get _video => widget.audioHandler.videoController;
  StreamSubscription<Duration>? _positionSubscription;
  bool _controlsVisible = true;
  bool _locked = false;
  bool _fast = false;
  bool _scrubbing = false;
  double _zoom = 1;
  double _scaleStart = 1;
  double _dragStartX = 0;
  Duration _previewPosition = Duration.zero;
  double _brightness = .5;
  double _volume = .5;
  int _lastSavedSecond = -1;
  String _currentPath = '';
  List<String> _episodes = <String>[];
  EpisodeMarkers _markers = const EpisodeMarkers();
  bool _showSkipIntro = false;
  bool _showSkipOutro = false;
  bool _watched = false;
  bool _inPip = false;
  bool _allowRoutePop = false;
  bool _minimizeOnPop = false;
  bool _pausedForAppBackground = false;
  int? _autoplayRemaining;
  Timer? _hideTimer;
  Timer? _autoplayTimer;
  final PlaybackContinuityStore _continuity = const PlaybackContinuityStore();
  final LocalLibraryScanner _libraryScanner = LocalLibraryScanner();
  final Map<String, StreamSubscription<dynamic>> _subscriptions = {};
  List<SubtitleTrack> _externalSubtitleTracks = <SubtitleTrack>[];
  String? _currentLibrarySourceUri;

  PlayerSettings get _settings => widget.settings.player;

  @override
  void initState() {
    super.initState();
    _currentPath = widget.path;
    _currentLibrarySourceUri = widget.localSourceUri;
    WidgetsBinding.instance.addObserver(this);
    _pipChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'pipChanged' && mounted) {
        setState(() => _inPip = call.arguments == true);
        if (_inPip) _controlsVisible = false;
      }
    });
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _appOverlay = Theme.of(context).brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    // Once rotated, the orientation itself decides full screen, so that
    // turning the device back leaves it.
    final Size size = MediaQuery.sizeOf(context);
    if (size.width > size.height) {
      _fullRequested = false;
    } else {
      _exitRequested = false;
    }
  }

  bool get _isFullScreen {
    final Size size = MediaQuery.sizeOf(context);
    return _fullRequested || size.width > size.height;
  }

  Future<void> _setSystemUi(bool full) async {
    _systemFull = full;
    await SystemChrome.setEnabledSystemUIMode(
      full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    final Brightness icons = full ? Brightness.light : Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        systemNavigationBarColor: full ? Colors.black : Colors.white,
        systemNavigationBarIconBrightness: icons,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }

  void _lockOrientation(String target) {
    _orientationChannel.invokeMethod<void>('lock', target);
  }

  void _enterFullScreen() {
    _lockOrientation('landscape');
    setState(() {
      _fullRequested = true;
      _exitRequested = false;
    });
    _resetHideTimer();
  }

  void _exitFullScreen() {
    _lockOrientation('portrait');
    setState(() {
      _fullRequested = false;
      _exitRequested = true;
    });
  }

  void _handleBack() {
    // A second Back still leaves if the system refused to rotate.
    if (_isFullScreen && !_exitRequested) {
      _exitFullScreen();
    } else {
      _minimizeAndPop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_systemFull != null) _setSystemUi(_systemFull!);
      if (_pausedForAppBackground) {
        _pausedForAppBackground = false;
        widget.audioHandler.play();
      }
    }
    if (state == AppLifecycleState.paused &&
        !_settings.systemPipEnabled &&
        !_inPip) {
      _pausedForAppBackground = _player.state.playing;
      if (_pausedForAppBackground) widget.audioHandler.pause();
      _savePosition(_player.state.position);
    }
  }

  Future<void> _initializePlayback() async {
    _episodes = widget.localSeriesEpisodes.isEmpty
        ? await findSiblingEpisodes(_currentPath)
        : <String>[_currentPath];
    _markers = await _continuity.loadMarkers(_currentPath);
    _watched = await _continuity.isWatched(_currentPath);
    final Duration resumeAt = await _continuity.loadPosition(_currentPath);
    await widget.audioHandler.openFile(
      _currentPath,
      startAt: resumeAt,
      useHardwareDecoding: _settings.hardwareDecoding,
      title: _labelFor(_currentPath, _currentLibrarySourceUri).title,
    );
    _externalSubtitleTracks = _externalTracks(widget.externalSubtitlePaths);
    if (_externalSubtitleTracks.isNotEmpty) {
      await _player.setSubtitleTrack(_externalSubtitleTracks.first);
    }
    await _applySubtitleSettings();
    await _pipChannel.invokeMethod<bool>('setEnabled', <String, Object>{
      'enabled': _settings.systemPipEnabled,
    });
    _positionSubscription = _player.stream.position.listen(_handlePosition);
    _subscriptions['playing'] = _player.stream.completed.listen((bool done) {
      if (done) {
        _markWatched();
        if (_settings.autoplayNext) _startNextEpisode();
      }
    });
  }

  Future<void> _handlePosition(Duration position) async {
    await _savePosition(position);
    final Duration duration = _player.state.duration;
    final bool watched = reachedWatchedThreshold(
      position: position,
      duration: duration,
      thresholdPercent: _settings.watchedThresholdPercent,
    );
    if (watched && !_watched) _markWatched();
    final bool showIntro = inKnownIntro(position: position, markers: _markers);
    final bool showOutro =
        outroSkipTarget(
          position: position,
          duration: duration,
          markers: _markers,
        ) !=
        null;
    if (mounted &&
        (showIntro != _showSkipIntro || showOutro != _showSkipOutro)) {
      setState(() {
        _showSkipIntro = showIntro;
        _showSkipOutro = showOutro;
      });
    }
    if (!_settings.autoplayNext) {
      _cancelAutoplayCountdown();
    } else if (_nextEpisodePath != null && duration > Duration.zero) {
      final int remaining = (duration - position).inSeconds;
      if (remaining <= _settings.autoplayCountdownSeconds && remaining >= 0) {
        _beginAutoplayCountdown(remaining);
      } else if (remaining > _settings.autoplayCountdownSeconds) {
        _cancelAutoplayCountdown();
      }
    }
  }

  Future<void> _savePosition(Duration position) async {
    final int second = position.inSeconds;
    if (second == _lastSavedSecond) return;
    _lastSavedSecond = second;
    final int duration = _player.state.duration.inMilliseconds;
    if (duration > 0 &&
        reachedWatchedThreshold(
          position: position,
          duration: Duration(milliseconds: duration),
          thresholdPercent: _settings.watchedThresholdPercent,
        )) {
      await _continuity.clearPosition(_currentPath);
      if (_currentLibrarySourceUri != null) {
        await _continuity.clearPosition(_currentLibrarySourceUri!);
      }
      return;
    }
    await _continuity.savePosition(_currentPath, position);
    if (_currentLibrarySourceUri != null) {
      await _continuity.savePosition(_currentLibrarySourceUri!, position);
    }
  }

  Future<void> _markWatched() async {
    if (_watched) return;
    _watched = true;
    await _continuity.setEpisodeWatched(
      _currentPath,
      true,
      sourceUri: _currentLibrarySourceUri,
    );
    await _continuity.clearPosition(_currentPath);
    if (_currentLibrarySourceUri != null) {
      await _continuity.clearPosition(_currentLibrarySourceUri!);
    }
    if (mounted) setState(() {});
  }

  List<SubtitleTrack> _externalTracks(List<String> paths) => <SubtitleTrack>[
    for (int i = 0; i < paths.length; i++)
      SubtitleTrack.uri(
        Uri.file(paths[i]).toString(),
        title: 'External subtitle ${i + 1}',
      ),
  ];

  EpisodeLabel _labelFor(String path, String? sourceUri) => episodeLabel(
    path,
    episode: sourceUri == null
        ? null
        : widget.localSeriesEpisodes
              .where((LocalEpisode e) => e.sourceUri == sourceUri)
              .firstOrNull,
  );

  String? get _nextEpisodePath {
    final String? sourceUri = _currentLibrarySourceUri;
    if (sourceUri != null) {
      return nextEpisodeInSeries(
        widget.localSeriesEpisodes,
        sourceUri,
      )?.sourceUri;
    }
    final int current = _episodes.indexOf(_currentPath);
    return current >= 0 && current + 1 < _episodes.length
        ? _episodes[current + 1]
        : null;
  }

  void _beginAutoplayCountdown(int seconds) {
    if (_autoplayTimer != null) return;
    _autoplayRemaining = seconds;
    if (mounted) setState(() {});
    _autoplayTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!_player.state.playing) return;
      final int remaining = (_autoplayRemaining ?? 0) - 1;
      if (remaining <= 0) {
        timer.cancel();
        _autoplayTimer = null;
        _autoplayRemaining = null;
        _startNextEpisode();
      } else {
        _autoplayRemaining = remaining;
        if (mounted) setState(() {});
      }
    });
  }

  void _cancelAutoplayCountdown() {
    _autoplayTimer?.cancel();
    _autoplayTimer = null;
    if (_autoplayRemaining != null && mounted) {
      setState(() => _autoplayRemaining = null);
    } else {
      _autoplayRemaining = null;
    }
  }

  Future<void> _startNextEpisode() async {
    final String? nextUri = _nextEpisodePath;
    if (nextUri == null) return;
    final LocalEpisode? localNext = _currentLibrarySourceUri == null
        ? null
        : widget.localSeriesEpisodes
              .where((LocalEpisode episode) => episode.sourceUri == nextUri)
              .firstOrNull;
    String next = nextUri;
    if (localNext != null) {
      next = await _libraryScanner.materialize(
        localNext.sourceUri,
        localNext.name,
      );
    }
    _cancelAutoplayCountdown();
    await _savePosition(_player.state.position);
    _currentPath = next;
    if (localNext != null) _currentLibrarySourceUri = localNext.sourceUri;
    _lastSavedSecond = -1;
    _markers = await _continuity.loadMarkers(next);
    _watched = await _continuity.isWatched(next);
    final Duration resumeAt = await _continuity.loadPosition(next);
    await widget.audioHandler.openFile(
      next,
      startAt: resumeAt,
      title: _labelFor(next, _currentLibrarySourceUri).title,
    );
    if (localNext != null) {
      final List<String> subtitlePaths = <String>[];
      for (final String uri in localNext.subtitleUris) {
        subtitlePaths.add(
          await _libraryScanner.materialize(
            uri,
            Uri.parse(uri).pathSegments.last,
          ),
        );
      }
      _externalSubtitleTracks = _externalTracks(subtitlePaths);
      if (_externalSubtitleTracks.isNotEmpty) {
        await _player.setSubtitleTrack(_externalSubtitleTracks.first);
      }
    }
    await _applySubtitleSettings();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _autoplayTimer?.cancel();
    _positionSubscription?.cancel();
    for (final StreamSubscription<dynamic> sub in _subscriptions.values) {
      sub.cancel();
    }
    if (!InAppMiniPlayerController.instance.owns(_currentPath)) {
      widget.audioHandler.pause();
    }
    _pipChannel.setMethodCallHandler(null);
    if (!InAppMiniPlayerController.instance.owns(_currentPath)) {
      _pipChannel.invokeMethod<void>('setEnabled', <String, Object>{
        'enabled': false,
      });
    }
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(_appOverlay);
    _orientationChannel.invokeMethod<void>('release');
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

  Future<void> _applySubtitleSettings() async {
    final PlatformPlayer? platform = _player.platform;
    if (platform is! NativePlayer) return;
    for (final MapEntry<String, String> property
        in SubtitleRendererConfig.mpvProperties(_settings).entries) {
      await platform.setProperty(property.key, property.value);
    }
  }

  String _trackLabel(dynamic track) {
    if (track.id == 'auto') return 'Automatic';
    if (track.id == 'no') return 'Off';
    final String title = track.title?.toString().trim() ?? '';
    final String language = track.language?.toString().trim() ?? '';
    final String codec = track.codec?.toString().trim() ?? '';
    final List<String> details = <String>[
      if (title.isNotEmpty) title,
      if (language.isNotEmpty && language != title) language,
      if (codec.isNotEmpty) codec,
    ];
    return details.isEmpty ? 'Track ${track.id}' : details.join(' · ');
  }

  Future<void> _showAudioTracks() async {
    final List<AudioTrack> tracks = _player.state.tracks.audio;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            const ListTile(title: Text('Audio track')),
            for (final AudioTrack track in tracks)
              ListTile(
                title: Text(_trackLabel(track)),
                trailing: track == _player.state.track.audio
                    ? const Icon(Icons.check)
                    : null,
                onTap: () async {
                  await _player.setAudioTrack(track);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSubtitleTracks() async {
    final List<SubtitleTrack> tracks = _player.state.tracks.subtitle;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            ListTile(
              title: const Text('Subtitle track'),
              trailing: IconButton(
                tooltip: 'Subtitle appearance and delay',
                icon: const Icon(Icons.tune),
                onPressed: () {
                  Navigator.pop(context);
                  _showSubtitleStyle();
                },
              ),
            ),
            for (final SubtitleTrack track in tracks)
              ListTile(
                title: Text(track.id == 'no' ? 'Off' : _trackLabel(track)),
                trailing: track == _player.state.track.subtitle
                    ? const Icon(Icons.check)
                    : null,
                onTap: () async {
                  await _player.setSubtitleTrack(track);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            for (final SubtitleTrack track in _externalSubtitleTracks)
              ListTile(
                leading: const Icon(Icons.subtitles_outlined),
                title: Text(_trackLabel(track)),
                trailing: track == _player.state.track.subtitle
                    ? const Icon(Icons.check)
                    : null,
                onTap: () async {
                  await _player.setSubtitleTrack(track);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ListTile(
              leading: const Icon(Icons.subtitles_outlined),
              title: const Text('Load SRT or ASS file'),
              onTap: () async {
                Navigator.pop(context);
                final List<PlatformFile> result = await FilePicker.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: const <String>['srt', 'ass'],
                );
                final String? path = result.isEmpty ? null : result.single.path;
                if (path != null) {
                  try {
                    await _player.setSubtitleTrack(
                      SubtitleTrack.uri(Uri.file(path).toString()),
                    );
                    await _applySubtitleSettings();
                  } catch (error) {
                    _showError('Could not load subtitle: $error');
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSubtitleStyle() async {
    final List<int> colors = <int>[
      0xFFFFFFFF,
      0xFFFFE082,
      0xFF80D8FF,
      0xFFFF8A80,
      0xFFB9F6CA,
    ];
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter updateDialog) =>
            AlertDialog(
              title: const Text('Subtitle appearance'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    DropdownButtonFormField<String>(
                      initialValue:
                          <String>[
                            'sans-serif',
                            'serif',
                            'monospace',
                          ].contains(_settings.subtitleFont)
                          ? _settings.subtitleFont
                          : 'sans-serif',
                      decoration: const InputDecoration(labelText: 'Font'),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(
                          value: 'sans-serif',
                          child: Text('Sans serif'),
                        ),
                        DropdownMenuItem(value: 'serif', child: Text('Serif')),
                        DropdownMenuItem(
                          value: 'monospace',
                          child: Text('Monospace'),
                        ),
                      ],
                      onChanged: (String? value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) => p.copyWith(subtitleFont: value),
                      ),
                    ),
                    _subtitleSlider(
                      context,
                      'Size',
                      _settings.subtitleSize,
                      18,
                      80,
                      (double value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) => p.copyWith(subtitleSize: value),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        children: colors
                            .map(
                              (int color) => InkWell(
                                onTap: () => _changeSubtitleSettings(
                                  updateDialog,
                                  (PlayerSettings p) =>
                                      p.copyWith(subtitleColorArgb: color),
                                ),
                                child: CircleAvatar(
                                  radius: 14,
                                  backgroundColor: Color(color),
                                  child: _settings.subtitleColorArgb == color
                                      ? const Icon(
                                          Icons.check,
                                          size: 16,
                                          color: Colors.black,
                                        )
                                      : null,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    _subtitleSlider(
                      context,
                      'Outline',
                      _settings.subtitleOutlineSize,
                      0,
                      6,
                      (double value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) =>
                            p.copyWith(subtitleOutlineSize: value),
                      ),
                    ),
                    _subtitleSlider(
                      context,
                      'Background opacity',
                      _settings.subtitleBackgroundOpacity,
                      0,
                      1,
                      (double value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) =>
                            p.copyWith(subtitleBackgroundOpacity: value),
                      ),
                    ),
                    _subtitleSlider(
                      context,
                      'Vertical position',
                      _settings.subtitlePosition.toDouble(),
                      50,
                      100,
                      (double value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) =>
                            p.copyWith(subtitlePosition: value.round()),
                      ),
                    ),
                    _subtitleSlider(
                      context,
                      'Delay (seconds)',
                      _settings.subtitleDelaySeconds,
                      -10,
                      10,
                      (double value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) =>
                            p.copyWith(subtitleDelaySeconds: value),
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Override ASS styling'),
                      value: _settings.overrideAssStyles,
                      onChanged: (bool value) => _changeSubtitleSettings(
                        updateDialog,
                        (PlayerSettings p) =>
                            p.copyWith(overrideAssStyles: value),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ],
            ),
      ),
    );
  }

  Widget _subtitleSlider(
    BuildContext context,
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text('$label: ${value.toStringAsFixed(1)}'),
      Slider(
        min: min,
        max: max,
        value: value.clamp(min, max).toDouble(),
        onChanged: onChanged,
      ),
    ],
  );

  Future<void> _changeSubtitleSettings(
    StateSetter updateDialog,
    PlayerSettings Function(PlayerSettings) change,
  ) async {
    await widget.settings.updatePlayer(change);
    await _applySubtitleSettings();
    if (mounted) {
      setState(() {});
      updateDialog(() {});
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _skipIntro() async {
    final Duration? target = introSkipTarget(
      position: _player.state.position,
      markers: _markers,
      defaultSkipSeconds: _settings.skipIntroSeconds,
    );
    if (target != null) await _player.seek(target);
  }

  Future<void> _skipOutro() async {
    final Duration? target = outroSkipTarget(
      position: _player.state.position,
      duration: _player.state.duration,
      markers: _markers,
    );
    if (target != null) await _player.seek(target);
  }

  Future<void> _editMarkers() async {
    Duration introStart = _markers.introStart;
    Duration introEnd = _markers.introEnd;
    Duration outroStart = _markers.outroStart;
    Duration outroEnd = _markers.outroEnd;
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter update) => AlertDialog(
          title: Text(
            'Skip markers · ${_labelFor(_currentPath, _currentLibrarySourceUri).title}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _markerRow(
                'Intro start',
                introStart,
                () => update(() => introStart = _player.state.position),
              ),
              _markerRow(
                'Intro end',
                introEnd,
                () => update(() => introEnd = _player.state.position),
              ),
              _markerRow(
                'Outro start',
                outroStart,
                () => update(() => outroStart = _player.state.position),
              ),
              _markerRow(
                'Outro end',
                outroEnd,
                () => update(() => outroEnd = _player.state.position),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final EpisodeMarkers markers = EpisodeMarkers(
                  introStart: introStart,
                  introEnd: introEnd,
                  outroStart: outroStart,
                  outroEnd: outroEnd,
                );
                await _continuity.saveMarkers(_currentPath, markers);
                if (mounted) {
                  setState(() {
                    _markers = markers;
                    _showSkipIntro = inKnownIntro(
                      position: _player.state.position,
                      markers: markers,
                    );
                  });
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _markerRow(String title, Duration value, VoidCallback set) => Row(
    children: <Widget>[
      Expanded(child: Text('$title · ${_time(value)}')),
      IconButton(
        tooltip: 'Set $title to current time',
        onPressed: set,
        icon: const Icon(Icons.flag_outlined),
      ),
    ],
  );

  Future<void> _enterPip() async {
    if (!_settings.systemPipEnabled) return;
    try {
      final bool entered =
          await _pipChannel.invokeMethod<bool>('enter') ?? false;
      if (!entered) {
        _showError('Picture-in-picture requires Android 8.0 or later.');
      }
    } on PlatformException catch (error) {
      _showError(error.message ?? 'Picture-in-picture is unavailable.');
    }
  }

  void _minimizeAndPop() {
    if (_minimizeOnPop) return;
    _minimizeOnPop = true;
    InAppMiniPlayerController.instance.show(
      _currentPath,
      widget.settings,
      widget.audioHandler,
      episodes: widget.localSeriesEpisodes,
      sourceUri: _currentLibrarySourceUri,
      subtitles: widget.externalSubtitlePaths,
    );
    setState(() => _allowRoutePop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _capture() async {
    final Uint8List? bytes = await _player.screenshot(format: 'image/png');
    if (bytes == null) return;
    final Directory dir = await getApplicationDocumentsDirectory();
    final String name = 'yoru_${DateTime.now().millisecondsSinceEpoch}.png';
    await File('${dir.path}/$name').writeAsBytes(bytes);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Screenshot saved')),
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
    _previewPosition = _player.state.position;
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
    final bool full = _isFullScreen;
    if (_systemFull != full) {
      _systemFull = full;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _setSystemUi(full);
      });
    }
    final Widget stage = KeyedSubtree(key: _stageKey, child: _stage(full));
    return PopScope(
      canPop: _allowRoutePop,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: full ? Colors.black : Colors.white,
        body: full
            ? SizedBox.expand(child: stage)
            : SafeArea(
                bottom: false,
                child: Column(
                  children: <Widget>[
                    MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      removeBottom: true,
                      child: AspectRatio(aspectRatio: 16 / 9, child: stage),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: _seekBar(onVideo: false),
                    ),
                    Expanded(child: _details()),
                  ],
                ),
              ),
      ),
    );
  }

  /// The video and everything drawn over it.
  Widget _stage(bool full) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) {
      // Swipe sensitivity stays relative to the screen, not the video box.
      final Size size = MediaQuery.sizeOf(context);
      final bool controls = _controlsVisible && !_locked && !_inPip;
      return ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ClipRect(
              child: Center(
                child: Transform.scale(
                  scale: _zoom,
                  child: Video(
                    controller: _video,
                    fit: _fit,
                    subtitleViewConfiguration:
                        SubtitleRendererConfig.flutterView(
                          _settings,
                          viewportHeight: box.maxHeight,
                        ),
                    controls: (_) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleControls,
                      onDoubleTapDown: (d) => _dragStartX = d.localPosition.dx,
                      onDoubleTap: () {
                        if (_locked || !_settings.doubleTapSeekEnabled) return;
                        _seekBy(
                          _dragStartX < size.width / 2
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
                      child: const SizedBox.expand(),
                    ),
                  ),
                  StreamBuilder<String>(
                    stream: _player.stream.error,
                    builder:
                        (BuildContext context, AsyncSnapshot<String> snapshot) {
                          if (!snapshot.hasData || snapshot.data!.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Unable to play this episode.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          );
                        },
                  ),
                  if (controls) ...<Widget>[
                    _gradient(Alignment.topCenter, Alignment.bottomCenter),
                    _gradient(Alignment.bottomCenter, Alignment.topCenter),
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Row(
                          children: <Widget>[
                            IconButton(
                              tooltip: 'Back',
                              onPressed: _handleBack,
                              icon: const Icon(
                                Icons.arrow_back,
                                color: Colors.white,
                              ),
                            ),
                            Expanded(
                              child: full
                                  ? Text(
                                      _labelFor(
                                        _currentPath,
                                        _currentLibrarySourceUri,
                                      ).title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            IconButton(
                              tooltip: 'Screenshot',
                              onPressed: _capture,
                              icon: const Icon(
                                Icons.photo_camera_outlined,
                                color: Colors.white,
                              ),
                            ),
                            PopupMenuButton<double>(
                              tooltip: 'Playback speed',
                              icon: const Icon(
                                Icons.speed,
                                color: Colors.white,
                              ),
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
                            PopupMenuButton<String>(
                              tooltip: 'Player options',
                              icon: const Icon(
                                Icons.more_vert,
                                color: Colors.white,
                              ),
                              onSelected: (String value) {
                                switch (value) {
                                  case 'audio':
                                    _showAudioTracks();
                                  case 'subtitles':
                                    _showSubtitleTracks();
                                  case 'pip':
                                    _enterPip();
                                  case 'markers':
                                    _editMarkers();
                                  case 'next':
                                    _startNextEpisode();
                                }
                              },
                              itemBuilder: (_) => <PopupMenuEntry<String>>[
                                const PopupMenuItem(
                                  value: 'audio',
                                  child: Text('Audio tracks'),
                                ),
                                const PopupMenuItem(
                                  value: 'subtitles',
                                  child: Text('Subtitles'),
                                ),
                                if (_settings.systemPipEnabled)
                                  const PopupMenuItem(
                                    value: 'pip',
                                    child: Text('Picture in picture'),
                                  ),
                                const PopupMenuItem(
                                  value: 'markers',
                                  child: Text('Edit series skip markers'),
                                ),
                                if (_nextEpisodePath != null)
                                  const PopupMenuItem(
                                    value: 'next',
                                    child: Text('Play next episode'),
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
                            onPressed: () =>
                                _seekBy(-_settings.seekLengthSeconds),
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
                            onPressed: () =>
                                _seekBy(_settings.seekLengthSeconds),
                            icon: const Icon(Icons.forward_10),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            full ? 20 : 0,
                            0,
                            4,
                            full ? 8 : 0,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Expanded(
                                child: full
                                    ? _seekBar(onVideo: true)
                                    : const SizedBox.shrink(),
                              ),
                              IconButton(
                                tooltip: full
                                    ? 'Exit full screen'
                                    : 'Full screen',
                                onPressed: full
                                    ? _exitFullScreen
                                    : _enterFullScreen,
                                icon: Icon(
                                  full
                                      ? Icons.fullscreen_exit
                                      : Icons.fullscreen,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (!_inPip)
                    Positioned(
                      right: full ? 24 : (controls ? 56 : 8),
                      bottom: full ? 80 : 8,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            if (_autoplayRemaining != null &&
                                _nextEpisodePath != null)
                              _autoplayCard(),
                            if (!_locked && _showSkipIntro)
                              FilledButton.icon(
                                onPressed: _skipIntro,
                                icon: const Icon(Icons.fast_forward),
                                label: const Text('Skip intro'),
                              ),
                            if (!_locked && _showSkipOutro)
                              FilledButton.icon(
                                onPressed: _skipOutro,
                                icon: const Icon(Icons.fast_forward),
                                label: const Text('Skip outro'),
                              ),
                          ],
                        ),
                      ),
                    ),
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
      );
    },
  );

  Widget _autoplayCard() => Card(
    color: Colors.black87,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Next episode in $_autoplayRemaining',
            style: const TextStyle(color: Colors.white),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextButton(
                onPressed: _startNextEpisode,
                child: const Text('Play now'),
              ),
              TextButton(
                onPressed: _cancelAutoplayCountdown,
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  /// Under the video in portrait; over it in full screen.
  Widget _seekBar({required bool onVideo}) => StreamBuilder<Duration>(
    stream: _player.stream.position,
    initialData: _player.state.position,
    builder: (_, ps) => StreamBuilder<Duration>(
      stream: _player.stream.duration,
      initialData: _player.state.duration,
      builder: (BuildContext context, AsyncSnapshot<Duration> ds) {
        final Duration position = _scrubbing
            ? _previewPosition
            : ps.data ?? Duration.zero;
        final Duration duration = ds.data ?? Duration.zero;
        Duration at(double v) =>
            Duration(milliseconds: (duration.inMilliseconds * v).round());
        final TextStyle time = TextStyle(
          color: onVideo ? Colors.white : _ink,
          fontFamily: 'monospace',
          fontWeight: FontWeight.w600,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                activeTrackColor: onVideo ? Colors.white : _ink,
                inactiveTrackColor: onVideo ? Colors.white38 : _line,
                disabledActiveTrackColor: _ink,
                disabledInactiveTrackColor: _line,
                thumbColor: _accent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                padding: const EdgeInsets.symmetric(vertical: 10),
                value: duration.inMilliseconds == 0
                    ? 0
                    : (position.inMilliseconds / duration.inMilliseconds).clamp(
                        0,
                        1,
                      ),
                onChanged: _locked
                    ? null
                    : (double v) => setState(() {
                        _scrubbing = true;
                        _previewPosition = at(v);
                      }),
                onChangeEnd: (double v) {
                  _player.seek(at(v));
                  setState(() => _scrubbing = false);
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(_time(position), style: time),
                Text(
                  _time(duration),
                  style: onVideo ? time : time.copyWith(color: _muted),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );

  static const Color _ink = Color(0xFF0B0B0C);
  static const Color _muted = Color(0xFF6B6B70);
  static const Color _line = Color(0xFFE2E2E4);
  static const Color _accent = Color(0xFF2F54EB);

  /// Title and Up Next, shown below the seek bar in portrait.
  Widget _details() {
    final EpisodeLabel label = _labelFor(
      _currentPath,
      _currentLibrarySourceUri,
    );
    final String? nextPath = _nextEpisodePath;
    // For library files the next "path" is its source URI.
    final EpisodeLabel? next = nextPath == null
        ? null
        : _labelFor(
            nextPath,
            _currentLibrarySourceUri == null ? null : nextPath,
          );
    const TextStyle muted = TextStyle(color: _muted, fontSize: 14);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      children: <Widget>[
        Text(
          label.title,
          style: const TextStyle(
            color: _ink,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        StreamBuilder<Duration>(
          stream: _player.stream.duration,
          initialData: _player.state.duration,
          builder: (_, AsyncSnapshot<Duration> snapshot) {
            final int seconds = snapshot.data?.inSeconds ?? 0;
            final String details = <String>[
              if (label.season != null) 'Season ${label.season}',
              if (seconds > 0) '${(seconds / 60).ceil()} min',
            ].join(' · ');
            return details.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(details, style: muted),
                  );
          },
        ),
        if (next != null) ...<Widget>[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: ColoredBox(color: _line, child: SizedBox(height: 1)),
          ),
          Text(
            'UP NEXT',
            style: muted.copyWith(
              fontFamily: 'monospace',
              fontSize: 12,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          MiuixPressable(
            onTap: _startNextEpisode,
            child: Row(
              children: <Widget>[
                Container(
                  width: 136,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1D22),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.play_arrow, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        next.title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (next.season != null)
                        Text('Season ${next.season}', style: muted),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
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
