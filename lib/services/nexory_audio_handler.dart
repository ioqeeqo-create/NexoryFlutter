import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';

/// Bridges NexoryPlayer to iOS MPNowPlayingInfoCenter (Dynamic Island, Lock Screen, Control Center)
/// and MPRemoteCommandCenter (Next, Previous, Play, Pause, Scrubbing, AirPods controls).
class NexoryAudioHandler extends BaseAudioHandler with SeekHandler {
  Future<void> Function()? onPlay;
  Future<void> Function()? onPause;
  Future<void> Function()? onNext;
  Future<void> Function()? onPrev;
  Future<void> Function(Duration)? onSeek;
  Future<void> Function()? onStop;

  void updateNowPlaying(Track track, {Duration? duration}) {
    final dur = (duration != null && duration.inMilliseconds > 0)
        ? duration
        : (track.durationMs != null && track.durationMs! > 0
            ? Duration(milliseconds: track.durationMs!)
            : null);
    final cover = (track.cover ?? '').trim();
    mediaItem.add(
      MediaItem(
        id: track.key,
        title: track.title,
        artist: track.artist,
        album: (track.album ?? '').isNotEmpty ? track.album : 'Nexory',
        duration: dur,
        artUri: cover.startsWith('http') ? Uri.tryParse(cover) : null,
      ),
    );
  }

  void updatePlayback({
    required bool playing,
    required ProcessingState processingState,
    required Duration position,
    required Duration bufferedPosition,
    required double speed,
    required int queueIndex,
  }) {
    final AudioProcessingState mapped;
    switch (processingState) {
      case ProcessingState.idle:
        mapped = AudioProcessingState.idle;
        break;
      case ProcessingState.loading:
        mapped = AudioProcessingState.loading;
        break;
      case ProcessingState.buffering:
        mapped = AudioProcessingState.buffering;
        break;
      case ProcessingState.ready:
        mapped = AudioProcessingState.ready;
        break;
      case ProcessingState.completed:
        mapped = AudioProcessingState.completed;
        break;
    }

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: mapped,
        playing: playing,
        updatePosition: position,
        bufferedPosition: bufferedPosition,
        speed: speed,
        queueIndex: queueIndex < 0 ? 0 : queueIndex,
      ),
    );
  }

  @override
  Future<void> play() async => await onPlay?.call();

  @override
  Future<void> pause() async => await onPause?.call();

  @override
  Future<void> skipToNext() async => await onNext?.call();

  @override
  Future<void> skipToPrevious() async => await onPrev?.call();

  @override
  Future<void> seek(Duration position) async => await onSeek?.call(position);

  @override
  Future<void> stop() async {
    await onStop?.call();
    await super.stop();
  }
}
