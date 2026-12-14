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
  bool isLoading = false;
  bool isPlaying = false;
  bool shuffle = false;
  LoopMode loopMode = LoopMode.off;
  String? errorMessage;

  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  LyricsResult lyrics = const LyricsResult();

  Timer? _statTimer;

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
      if (isPlaying) {
        store.addListenSeconds(5);
      }
    });
  }

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0, bool wave = false}) async {
    if (tracks.isEmpty) return;
    queue = List<Track>.from(tracks);
    currentIndex = startIndex.clamp(0, queue.length - 1);
    isWaveMode = wave;
    await _playCurrent();
  }

  Future<void> startMyWave({bool resetSession = true}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final tracks = await api.waveFetch(resetSession: resetSession);
      if (tracks.isEmpty) throw Exception('Волна не вернула треки');
      await playQueue(tracks, startIndex: 0, wave: true);
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _playCurrent() async {
    final track = currentTrack;
    if (track == null) return;
    isLoading = true;
    errorMessage = null;
    lyrics = const LyricsResult();
    notifyListeners();

    try {
      final url = await api.resolveTrackUrl(track);
      await _audio.setUrl(url);
      store.pushRecent(track);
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

  Future<void> next() async {
    if (queue.isEmpty) return;
    if (shuffle && queue.length > 1) {
      currentIndex = Random().nextInt(queue.length);
      await _playCurrent();
      return;
    }
    if (currentIndex + 1 < queue.length) {
      currentIndex++;
      await _playCurrent();
      // Prefetch more wave tracks when near end
      if (isWaveMode && queue.length - currentIndex <= 2) {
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
    try {
      final more = await api.waveFetch(resetSession: false);
      if (more.isNotEmpty) {
        final keys = queue.map((t) => t.key).toSet();
        final fresh = more.where((t) => !keys.contains(t.key)).toList();
        if (fresh.isNotEmpty) {
          queue.addAll(fresh);
          notifyListeners();
        }
      }
    } catch (_) {}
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
    if (loopMode == LoopMode.one) {
      seek(Duration.zero);
      _audio.play();
    } else {
      next();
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
    _audio.dispose();
    super.dispose();
  }
}
