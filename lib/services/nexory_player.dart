import 'dart:async';
import 'dart:math';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import 'nexory_api.dart';
import 'nexory_audio_handler.dart';
import 'nexory_store.dart';

class NexoryPlayer extends ChangeNotifier {
  final NexoryStore store;
  final NexoryApi api;
  final NexoryAudioHandler? audioHandler;
  final AudioPlayer _audio = AudioPlayer();

  /// Native AVQueuePlayer-backed playlist so iOS transitions gaplessly to the next track
  /// while screen-locked / in background without iOS suspending the Dart isolate!
  ConcatenatingAudioSource _playlist = ConcatenatingAudioSource(children: []);
  final List<Track> _playlistTracks = [];
  final List<String?> _playlistSwitchedBadges = [];
  int _playGen = 0;
  bool _preloadingNext = false;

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
  bool _handlingCompletion = false;
  AudioSession? _session;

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

  NexoryPlayer({required this.store, required this.api, this.audioHandler}) {
    _bindRemoteHandler();
    _initAudio();
  }

  void _bindRemoteHandler() {
    final h = audioHandler;
    if (h == null) return;
    h.onPlay = () async {
      if (currentTrack == null) {
        await startMyWave(resetSession: false);
      } else {
        await _session?.setActive(true);
        await _audio.play();
      }
    };
    h.onPause = () async => await _audio.pause();
    h.onNext = () async => await next();
    h.onPrev = () async => await prev();
    h.onSeek = (pos) async => await seek(pos);
    h.onStop = () async => await _audio.pause();
  }

  void _syncSystemMediaState() {
    final h = audioHandler;
    if (h == null) return;
    h.updatePlayback(
      playing: _audio.playing,
      processingState: _audio.processingState,
      position: position,
      bufferedPosition: _audio.bufferedPosition,
      speed: store.playbackSpeed,
      queueIndex: currentIndex,
    );
  }

  Track? get currentTrack => (currentIndex >= 0 && currentIndex < queue.length) ? queue[currentIndex] : null;

  int? _peekNextQueueIndex() {
    if (queue.isEmpty) return null;
    if (loopMode == LoopMode.one) return currentIndex >= 0 ? currentIndex : 0;
    if (shuffle && queue.length > 1) {
      final rng = Random();
      int nextIdx = currentIndex;
      for (int tries = 0; tries < 6 && nextIdx == currentIndex; tries++) {
        nextIdx = rng.nextInt(queue.length);
      }
      return nextIdx;
    }
    if (currentIndex + 1 < queue.length) return currentIndex + 1;
    if (loopMode == LoopMode.all) return 0;
    return null;
  }

  Track? get nextTrack {
    if (queue.isEmpty) return null;
    if (currentIndex + 1 < queue.length) return queue[currentIndex + 1];
    return loopMode == LoopMode.all ? queue.first : null;
  }

  Future<void> _initAudio() async {
    final session = await AudioSession.instance;
    _session = session;
    await session.configure(const AudioSessionConfiguration.music());
    await _audio.setSpeed(store.playbackSpeed);

    // Pause cleanly when AirPods/headphones are disconnected
    session.becomingNoisyEventStream.listen((_) {
      unawaited(_audio.pause());
    });

    // Handle phone calls / Siri interruptions cleanly
    bool resumeAfterInterruption = false;
    session.interruptionEventStream.listen((event) {
      if (event.begin) {
        if (event.type == AudioInterruptionType.duck) {
          unawaited(_audio.setVolume(0.35));
        } else {
          resumeAfterInterruption = _audio.playing;
          unawaited(_audio.pause());
        }
      } else {
        if (event.type == AudioInterruptionType.duck) {
          unawaited(_audio.setVolume(1.0));
        } else if (resumeAfterInterruption) {
          resumeAfterInterruption = false;
          unawaited(_audio.play());
        }
      }
    });

    // Native AVQueuePlayer track-change listener (fires even while locked / backgrounded!)
    _audio.currentIndexStream.listen((plIdx) {
      if (plIdx == null || plIdx < 0 || plIdx >= _playlistTracks.length) return;
      final switchedTrack = _playlistTracks[plIdx];
      if (currentTrack?.key == switchedTrack.key) return;

      // Sleep timer "end_of_track" check when native player auto-advanced
      if (sleepMode == 'end_of_track') {
        unawaited(_finishSleepTimer());
        return;
      }

      final prevTrack = currentTrack;
      if (isWaveMode && prevTrack != null) {
        unawaited(api.waveFeedback('trackFinished', trackId: prevTrack.id));
      }

      final qIdx = queue.indexWhere((t) => t.key == switchedTrack.key);
      if (qIdx >= 0) {
        currentIndex = qIdx;
      }
      activeUncensoredBadge =
          plIdx < _playlistSwitchedBadges.length ? _playlistSwitchedBadges[plIdx] : null;
      lyrics = const LyricsResult();
      store.pushRecent(switchedTrack);
      audioHandler?.updateNowPlaying(switchedTrack, duration: duration);
      _syncSystemMediaState();
      if (isWaveMode) {
        unawaited(api.waveFeedback('trackStarted', trackId: switchedTrack.id));
      }
      unawaited(_loadLyricsFor(switchedTrack));
      // Immediately pre-buffer the NEXT track after this one so background chain never breaks!
      unawaited(_preloadNextIntoPlaylist(_playGen));
      notifyListeners();
    });

    _audio.playerStateStream.listen((state) {
      isPlaying = state.playing;
      _syncSystemMediaState();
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
        final tr = currentTrack;
        if (tr != null) {
          audioHandler?.updateNowPlaying(tr, duration: dur);
          _syncSystemMediaState();
        }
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
    _syncSystemMediaState();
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
    unawaited(_refreshPreloadedTail());
    notifyListeners();
  }

  void addToQueue(List<Track> tracks) {
    if (tracks.isEmpty) return;
    if (queue.isEmpty) {
      unawaited(playQueue(tracks));
      return;
    }
    queue.addAll(tracks);
    unawaited(_preloadNextIntoPlaylist(_playGen));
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
    unawaited(_refreshPreloadedTail());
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
    unawaited(_refreshPreloadedTail());
    notifyListeners();
  }

  Future<void> _refreshPreloadedTail() async {
    final curPlIdx = _audio.currentIndex;
    if (curPlIdx == null) return;
    while (_playlist.length > curPlIdx + 1) {
      final last = _playlist.length - 1;
      await _playlist.removeAt(last);
      if (_playlistTracks.length > last) _playlistTracks.removeAt(last);
      if (_playlistSwitchedBadges.length > last) _playlistSwitchedBadges.removeAt(last);
    }
    unawaited(_preloadNextIntoPlaylist(_playGen));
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
    final gen = ++_playGen;
    isLoading = true;
    errorMessage = null;
    activeUncensoredBadge = null;
    lyrics = const LyricsResult();
    audioHandler?.updateNowPlaying(track);
    notifyListeners();

    try {
      await _session?.setActive(true);
      final res = await api.resolveTrackStream(track);
      if (gen != _playGen) return;

      activeUncensoredBadge = res.switchedFrom;
      _playlistTracks
        ..clear()
        ..add(track);
      _playlistSwitchedBadges
        ..clear()
        ..add(res.switchedFrom);

      _playlist = ConcatenatingAudioSource(
        useLazyPreparation: false,
        children: [AudioSource.uri(Uri.parse(res.url), tag: track.key)],
      );

      await _audio.setLoopMode(loopMode == LoopMode.one ? LoopMode.one : LoopMode.off);
      await _audio.setAudioSource(_playlist, initialIndex: 0);
      await _audio.setSpeed(store.playbackSpeed);
      store.pushRecent(track);
      audioHandler?.updateNowPlaying(track, duration: _audio.duration);
      _syncSystemMediaState();

      if (isWaveMode) {
        unawaited(api.waveFeedback('trackStarted', trackId: track.id));
      }
      unawaited(_loadLyricsFor(track));
      await _audio.play();

      // Immediately pre-buffer the next track into AVQueuePlayer so iOS NEVER stops in background!
      unawaited(_preloadNextIntoPlaylist(gen));
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (gen == _playGen) {
        isLoading = false;
        _syncSystemMediaState();
        notifyListeners();
      }
    }
  }

  /// Pre-resolves the upcoming track(s) and appends them to the live native ConcatenatingAudioSource
  /// so AVQueuePlayer handles background track transitions natively on iOS with zero pause!
  Future<void> _preloadNextIntoPlaylist(int gen) async {
    if (_preloadingNext || gen != _playGen) return;
    if (loopMode == LoopMode.one) return;
    _preloadingNext = true;
    try {
      // Ensure Wave has upcoming tracks ready well before the current track finishes
      if (isWaveMode && queue.length - currentIndex <= 3) {
        await _appendWaveTracks();
      }
      if (gen != _playGen) return;

      final curPlIdx = _audio.currentIndex ?? 0;
      // Keep 1 upcoming track pre-buffered in the native AVQueuePlayer
      if (_playlist.length > curPlIdx + 1) return;

      final nextIdx = _peekNextQueueIndex();
      if (nextIdx == null || nextIdx < 0 || nextIdx >= queue.length) return;
      final upcoming = queue[nextIdx];
      if (_playlistTracks.isNotEmpty && _playlistTracks.last.key == upcoming.key) return;

      // Try resolving upcoming track (or skip to the one after if unavailable)
      for (int offset = 0; offset < 3; offset++) {
        final candIdx = (nextIdx + offset);
        if (candIdx >= queue.length) break;
        final cand = queue[candIdx];
        try {
          final res = await api.resolveTrackStream(cand);
          if (gen != _playGen) return;
          _playlistTracks.add(cand);
          _playlistSwitchedBadges.add(res.switchedFrom);
          await _playlist.add(AudioSource.uri(Uri.parse(res.url), tag: cand.key));
          return;
        } catch (_) {
          // Try next candidate
        }
      }
    } finally {
      _preloadingNext = false;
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
      await _session?.setActive(true);
      await _audio.play();
    }
  }

  Future<void> seek(Duration to) async {
    await _audio.seek(to);
    _syncSystemMediaState();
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

    // Fast path: if the next track is already pre-buffered in native AVQueuePlayer, jump directly!
    if (!shuffle && _audio.hasNext) {
      await _audio.seekToNext();
      if (!_audio.playing) {
        await _audio.play();
      }
      return;
    }

    if (shuffle && queue.length > 1) {
      final rng = Random();
      int nextIdx = currentIndex;
      while (nextIdx == currentIndex) {
        nextIdx = rng.nextInt(queue.length);
      }
      currentIndex = nextIdx;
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

  Future<void> _handleTrackCompleted() async {
    if (_handlingCompletion) return;
    _handlingCompletion = true;
    try {
      if (sleepMode == 'end_of_track') {
        await _finishSleepTimer();
        return;
      }
      if (loopMode == LoopMode.one) {
        await seek(Duration.zero);
        await _audio.play();
      } else {
        await next(fromCompleted: true);
      }
    } finally {
      _handlingCompletion = false;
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
    unawaited(_audio.setLoopMode(loopMode == LoopMode.one ? LoopMode.one : LoopMode.off));
    unawaited(_refreshPreloadedTail());
    notifyListeners();
  }

  void toggleShuffle() {
    shuffle = !shuffle;
    unawaited(_refreshPreloadedTail());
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
