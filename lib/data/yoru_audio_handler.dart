// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'episode_label.dart';

class YoruAudioHandler extends BaseAudioHandler {
  YoruAudioHandler({this.hardwareDecoding = true}) {
    player = Player(configuration: const PlayerConfiguration(title: 'Yoru'));
    videoController = VideoController(player);
    _subscriptions.add(player.stream.playing.listen((_) => _publishState()));
    _subscriptions.add(player.stream.position.listen((_) => _publishState()));
    _subscriptions.add(player.stream.duration.listen((_) => _publishState()));
    _subscriptions.add(
      player.stream.completed.listen((bool completed) {
        if (completed) {
          playbackState.add(
            playbackState.value.copyWith(
              playing: false,
              processingState: AudioProcessingState.completed,
            ),
          );
        }
      }),
    );
  }

  late final Player player;
  late final VideoController videoController;
  final bool hardwareDecoding;
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  Future<void> openFile(
    String path, {
    Duration startAt = Duration.zero,
    bool? useHardwareDecoding,
    String? title,
  }) async {
    mediaItem.add(
      MediaItem(
        id: path,
        title: title ?? episodeLabel(path).title,
        album: 'Yoru',
      ),
    );
    final PlatformPlayer? platform = player.platform;
    if (platform is NativePlayer) {
      await platform.setProperty(
        'hwdec',
        (useHardwareDecoding ?? hardwareDecoding) ? 'auto-safe' : 'no',
      );
    }
    await player.open(Media(path));
    if (startAt > Duration.zero) await player.seek(startAt);
    _publishState();
  }

  void _publishState() {
    final bool playing = player.state.playing;
    playbackState.add(
      PlaybackState(
        controls: <MediaControl>[
          MediaControl.rewind,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.fastForward,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const <int>[0, 1, 2],
        systemActions: const <MediaAction>{MediaAction.seek},
        processingState: AudioProcessingState.ready,
        playing: playing,
        updatePosition: player.state.position,
        bufferedPosition: player.state.buffer,
        speed: player.state.rate,
      ),
    );
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> fastForward() =>
      seek(player.state.position + const Duration(seconds: 10));

  @override
  Future<void> rewind() =>
      seek(player.state.position - const Duration(seconds: 10));

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  Future<void> dispose() async {
    for (final StreamSubscription<dynamic> subscription in _subscriptions) {
      await subscription.cancel();
    }
    await player.dispose();
  }
}
