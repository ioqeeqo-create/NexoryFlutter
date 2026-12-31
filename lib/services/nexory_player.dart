import 'dart:async';
import 'dart:math';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import 'nexory_api.dart';
import 'nexory_store.dart';

class NexoryPlayer extends ChangeNotifier {
  final NexoryStore store;
  final NexoryApi api;
  final AudioPlayer _audio = AudioPlayer();

  List<Track> queue = [];
  int currentIndex = -1;
  bool isWaveMode = false;
  String queueContext = 'Очередь';
  bool isLoading = false;
  bool isPlaying = false;
  bool shuffle = false;
  LoopMode loopMode = LoopMode.off;
  String? errorMessage;
  String? activeUncensoredBadge;

  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  LyricsResult lyrics = const LyricsResult();

  Timer? _statTimer;
  Timer? _sleepTimer;
  String sleepMode = 'off'; // 'off' | 'timer' | 'end_of_track'
  DateTime? _sleepEndAt;
  bool _waveAppending = false;

  String get sleepLabel {
    if (sleepMode == 'end_of_track') return '1 трек';
    if (sleepMode == 'timer' && _sleepEndAt != null) {
      final rem = _sleepEndAt!.difference(DateTime.now()).inSeconds;
      if (rem <= 0) return '';
      final m = rem ~/ 60;
      final s = (rem % 60).toString().padLeft(2, '0');
      return '$m:$s';
    }
    return '';
  }

  void setSleepTimerMinutes(int minutes) {
    cancelSleepTimer(notify: false);
    if (minutes <= 0) {
      notifyListeners();
      return;
    }
    sleepMode = 'timer';
    _sleepEndAt = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer.periodic(const Duration(milliseconds: 400), (_) async {
      if (_sleepEndAt == null) return;
      final remMs = _sleepEndAt!.difference(DateTime.now()).inMilliseconds;
      if (remMs <= 0) {
        await _finishSleepTimer();
        return;
      }
      if (remMs <= 10000 && _audio.playing) {
        final vol = (remMs / 10000.0).clamp(0.02, 1.0);
        unawaited(_audio.setVolume(vol));
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void setSleepEndOfTrack() {
    cancelSleepTimer(notify: false);
    sleepMode = 'end_of_track';
    notifyListeners();
  }

  void cancelSleepTimer({bool notify = true}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepMode = 'off';
    _sleepEndAt = null;
    unawaited(_audio.setVolume(1.0));
    if (notify) notifyListeners();
  }

  Future<void> _finishSleepTimer() async {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepMode = 'off';
    _sleepEndAt = null;
    await _audio.pause();
    await _audio.setVolume(1.0);
    notifyListeners();
  }

  NexoryPlayer({required this.store, required this.api}) {
    _initAudio();
  }

  Track? get currentTrack => (currentIndex >= 0 && currentIndex < queue.length) ? queue[currentIndex] : null;

  Track? get nextTrack {
    if (queue.isEmpty) return null;
    if (currentIndex + 1 < queue.length) return queue[currentIndex + 1];
    return loopMode == LoopMode.all ? queue.first : null;
  }

  Future<void> _initAudio() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    await _audio.setSpeed(store.playbackSpeed);

    _audio.playerStateStream.listen((state) {
      isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _handleTrackCompleted();
      }
      notifyListeners();
    });

    _audio.positionStream.listen((pos) {
      position = pos;
      notifyListeners();
    });

    _audio.durationStream.listen((dur) {
      if (dur != null) {
        duration = dur;
        notifyListeners();
      }
    });

    _statTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (isPlaying) store.addListenSeconds(5);
    });
  }

  Future<void> setPlaybackSpeed(double speed) async {
    final s = speed.clamp(0.5, 2.0);
    store.update(() => store.playbackSpeed = s);
    await _audio.setSpeed(s);
    notifyListeners();
  }

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0, bool wave = false, String? contextLabel}) async {
    if (tracks.isEmpty) return;
    queue = List<Track>.from(tracks);
    currentIndex = startIndex.clamp(0, queue.length - 1);
    isWaveMode = wave;
    queueContext = contextLabel ?? (wave ? 'Моя волна' : 'Очередь');
    await _playCurrent();
  }

  void playNext(Track track) {
    if (queue.isEmpty) {
      unawaited(playQueue([track]));
      return;
    }
    final insertAt = (currentIndex + 1).clamp(0, queue.length);
    queue.insert(insertAt, track);
    notifyListeners();
  }

  void addToQueue(List<Track> tracks) {
    if (tracks.isEmpty) return;
    if (queue.isEmpty) {
      unawaited(playQueue(tracks));
      return;
    }
    queue.addAll(tracks);
    notifyListeners();
  }

  Future<void> jumpToQueueIndex(int idx) async {
    if (idx < 0 || idx >= queue.length) return;
    currentIndex = idx;
    await _playCurrent();
  }

  void removeFromQueueAt(int idx) {
    if (idx < 0 || idx >= queue.length) return;
    if (idx == currentIndex) return;
    queue.removeAt(idx);
    if (idx < currentIndex) currentIndex--;
    notifyListeners();
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= queue.length) return;
    if (newIndex > oldIndex) newIndex--;
    newIndex = newIndex.clamp(0, queue.length - 1);
    final curKey = currentTrack?.key;
    final moved = queue.removeAt(oldIndex);
    queue.insert(newIndex, moved);
    if (curKey != null) {
      final found = queue.indexWhere((t) => t.key == curKey);
      if (found >= 0) currentIndex = found;
    }
    notifyListeners();
  }

  Future<void> startMyWave({bool resetSession = true}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final exclude = <String>{
        ...queue.map((t) => t.id),
        ...store.recent.take(20).map((t) => t.id),
      };
      final tracks = await api.waveFetch(resetSession: resetSession, excludeIds: exclude);
      if (tracks.isEmpty) throw Exception('Волна не вернула треки');
      unawaited(api.waveFeedback('radioStarted'));
      await playQueue(tracks, startIndex: 0, wave: true, contextLabel: 'Моя волна');
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> startWaveByTrack(Track seed) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final similar = await api.fetchWaveByTrack(seed);
      await playQueue([seed, ...similar], startIndex: 0, wave: false, contextLabel: 'Волна · ${seed.title}');
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String> findAndPlayUncensored(Track track) async {
    final alt = await api.findAlternativeTrack(track, forUncensored: true, force: true);
    if (alt == null) throw Exception('Оригинал без цензуры не найден на других площадках');
    store.saveUncensoredOverride(track, alt);
    if (currentTrack?.key == track.key) {
      await _playCurrent();
    } else {
      await playQueue([track], startIndex: 0, contextLabel: 'Без цензуры · ${alt.sourceBadge}');
    }
    return alt.sourceBadge;
  }

  Future<void> _playCurrent() async {
    final track = currentTrack;
    if (track == null) return;
    isLoading = true;
    errorMessage = null;
    activeUncensoredBadge = null;
    lyrics = const LyricsResult();
    notifyListeners();

    try {
      final res = await api.resolveTrackStream(track);
      activeUncensoredBadge = res.switchedFrom;
      await _audio.setUrl(res.url);
      await _audio.setSpeed(store.playbackSpeed);
      store.pushRecent(track);
      if (isWaveMode) {
        unawaited(api.waveFeedback('trackStarted', trackId: track.id));
        if (queue.length - currentIndex <= 3) {
          unawaited(_appendWaveTracks());
        }
      }
      unawaited(_loadLyricsFor(track));
      await _audio.play();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadLyricsFor(Track track) async {
    final res = await api.fetchLyrics(track);
    if (currentTrack?.key == track.key) {
      lyrics = res;
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (currentTrack == null) {
      await startMyWave(resetSession: false);
      return;
    }
    if (_audio.playing) {
      await _audio.pause();
    } else {
      await _audio.play();
    }
  }

  Future<void> seek(Duration to) async {
    await _audio.seek(to);
  }

  Future<void> next({bool fromCompleted = false}) async {
    if (queue.isEmpty) return;
    final prev = currentTrack;
    if (isWaveMode && prev != null) {
      final playedSec = position.inMilliseconds / 1000.0;
      final durSec = duration.inMilliseconds / 1000.0;
      final ev = (fromCompleted || (durSec > 0 && playedSec >= durSec * 0.75)) ? 'trackFinished' : 'skip';
      unawaited(api.waveFeedback(ev, trackId: prev.id, totalPlayedSeconds: playedSec));
    }
    if (shuffle && queue.length > 1) {
      int pick;
      do {
        pick = Random().nextInt(queue.length);
      } while (pick == currentIndex);
      currentIndex = pick;
      await _playCurrent();
      return;
    }
    if (currentIndex + 1 < queue.length) {
      currentIndex++;
      await _playCurrent();
      if (isWaveMode && queue.length - currentIndex <= 3) {
        unawaited(_appendWaveTracks());
      }
    } else if (isWaveMode) {
      await _appendWaveTracks();
      if (currentIndex + 1 < queue.length) {
        currentIndex++;
        await _playCurrent();
      }
    } else if (loopMode == LoopMode.all) {
      currentIndex = 0;
      await _playCurrent();
    }
  }

  Future<void> _appendWaveTracks() async {
    if (_waveAppending) return;
    _waveAppending = true;
    try {
      final exclude = <String>{
        ...queue.map((t) => t.id),
        ...store.recent.take(25).map((t) => t.id),
      };
      final more = await api.waveFetch(resetSession: false, excludeIds: exclude);
      if (more.isNotEmpty) {
        final keys = queue.map((t) => t.key).toSet();
        final fresh = more.where((t) => !keys.contains(t.key)).toList();
        if (fresh.isNotEmpty) {
          queue.addAll(fresh);
          notifyListeners();
        }
      }
    } catch (_) {
    } finally {
      _waveAppending = false;
    }
  }

  Future<void> prev() async {
    if (position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (currentIndex > 0) {
      currentIndex--;
      await _playCurrent();
    } else {
      await seek(Duration.zero);
    }
  }

  void _handleTrackCompleted() {
    if (sleepMode == 'end_of_track') {
      unawaited(_finishSleepTimer());
      return;
    }
    if (loopMode == LoopMode.one) {
      seek(Duration.zero);
      _audio.play();
    } else {
      next(fromCompleted: true);
    }
  }

  void toggleRepeat() {
    if (loopMode == LoopMode.off) {
      loopMode = LoopMode.all;
    } else if (loopMode == LoopMode.all) {
      loopMode = LoopMode.one;
    } else {
      loopMode = LoopMode.off;
    }
    notifyListeners();
  }

  void toggleShuffle() {
    shuffle = !shuffle;
    notifyListeners();
  }

  int currentLyricIndex() {
    if (lyrics.synced.isEmpty) return -1;
    final sec = position.inMilliseconds / 1000.0;
    int idx = -1;
    for (int i = 0; i < lyrics.synced.length; i++) {
      if (lyrics.synced[i].timeSec <= sec) {
        idx = i;
      } else {
        break;
      }
    }
    return idx;
  }

  @override
  void dispose() {
    _statTimer?.cancel();
    _sleepTimer?.cancel();
    _audio.dispose();
    super.dispose();
  }
}
