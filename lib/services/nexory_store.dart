import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track.dart';

class DotifyThemeDef {
  final String id;
  final String name;
  final Color bgDark;
  final Color cardDark;
  final Color accent;
  final Color bgLight;
  final Color cardLight;
  final Color swatchTop;
  final Color swatchMid;

  const DotifyThemeDef({
    required this.id,
    required this.name,
    required this.bgDark,
    required this.cardDark,
    required this.accent,
    required this.bgLight,
    required this.cardLight,
    required this.swatchTop,
    required this.swatchMid,
  });
}

const List<DotifyThemeDef> kDotifyThemes = [
  DotifyThemeDef(
    id: 'track',
    name: 'Трек',
    bgDark: Color(0xFF0A0A0C),
    cardDark: Color(0xFF151519),
    accent: Color(0xFFFFFFFF),
    bgLight: Color(0xFFF3F4F7),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF2B2832),
    swatchMid: Color(0xFF1D1B22),
  ),
  DotifyThemeDef(
    id: 'neutral',
    name: 'Нейтральная',
    bgDark: Color(0xFF0E0E10),
    cardDark: Color(0xFF1A1A1E),
    accent: Color(0xFFFFFFFF),
    bgLight: Color(0xFFF4F4F6),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF333338),
    swatchMid: Color(0xFF222226),
  ),
  DotifyThemeDef(
    id: 'amoled',
    name: 'AMOLED',
    bgDark: Color(0xFF000000),
    cardDark: Color(0xFF121214),
    accent: Color(0xFFFFFFFF),
    bgLight: Color(0xFFF5F5F7),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF1A1A1D),
    swatchMid: Color(0xFF0B0B0D),
  ),
  DotifyThemeDef(
    id: 'sky',
    name: 'Небо',
    bgDark: Color(0xFF080D16),
    cardDark: Color(0xFF111927),
    accent: Color(0xFF60A5FA),
    bgLight: Color(0xFFEEF4FC),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF233857),
    swatchMid: Color(0xFF142136),
  ),
  DotifyThemeDef(
    id: 'mint',
    name: 'Мята',
    bgDark: Color(0xFF06110D),
    cardDark: Color(0xFF0E1F18),
    accent: Color(0xFF34D399),
    bgLight: Color(0xFFEDF8F3),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF1B4535),
    swatchMid: Color(0xFF102A20),
  ),
  DotifyThemeDef(
    id: 'purple',
    name: 'Фиолетовая',
    bgDark: Color(0xFF0E0916),
    cardDark: Color(0xFF1A1228),
    accent: Color(0xFFA78BFA),
    bgLight: Color(0xFFF3EFFC),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF3C2560),
    swatchMid: Color(0xFF24163A),
  ),
  DotifyThemeDef(
    id: 'floral',
    name: 'Цветочная',
    bgDark: Color(0xFF150911),
    cardDark: Color(0xFF23111D),
    accent: Color(0xFFF472B6),
    bgLight: Color(0xFFFDF0F6),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF562344),
    swatchMid: Color(0xFF341429),
  ),
  DotifyThemeDef(
    id: 'sand',
    name: 'Песочная',
    bgDark: Color(0xFF120F0A),
    cardDark: Color(0xFF201B12),
    accent: Color(0xFFEAB308),
    bgLight: Color(0xFFFBF7EE),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF4D3F22),
    swatchMid: Color(0xFF2E2614),
  ),
  DotifyThemeDef(
    id: 'aqua',
    name: 'Аква',
    bgDark: Color(0xFF061114),
    cardDark: Color(0xFF0E2025),
    accent: Color(0xFF22D3EE),
    bgLight: Color(0xFFECFAFC),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF184652),
    swatchMid: Color(0xFF0F2B33),
  ),
  DotifyThemeDef(
    id: 'sunset',
    name: 'Закат',
    bgDark: Color(0xFF160B09),
    cardDark: Color(0xFF251410),
    accent: Color(0xFFFB923C),
    bgLight: Color(0xFFFEF3EE),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF5A2A1E),
    swatchMid: Color(0xFF371A12),
  ),
  DotifyThemeDef(
    id: 'graphite',
    name: 'Графит',
    bgDark: Color(0xFF111215),
    cardDark: Color(0xFF1C1E23),
    accent: Color(0xFF9CA3AF),
    bgLight: Color(0xFFF0F1F4),
    cardLight: Color(0xFFFFFFFF),
    swatchTop: Color(0xFF353942),
    swatchMid: Color(0xFF21242B),
  ),
];

class NexoryStore extends ChangeNotifier {
  static const _storageKey = 'nexory_flutter_v3';
  static const _legacyV2 = 'nexory_flutter_v2';
  static const _legacyV1 = 'nexory_flutter_v1';

  SharedPreferences? _prefs;

  static const defaultGatewayUrl = 'http://85.239.34.229';
  static const defaultGatewaySecret =
      'd7e68022ac41dd20db61c45f6ed54222c0bd56e5313f15b50263ef3358c70dca';

  // API & Tokens
  String apiMode = 'direct'; // 'direct' | 'gateway' | 'auto'
  String gatewayUrl = defaultGatewayUrl;
  String gatewaySecret = defaultGatewaySecret;
  String yandexToken = '';
  String yandexUser = '';
  String vkToken = '';
  String vkUser = '';
  String scClientId = '';
  String scAccessToken = '';
  String spotifyClientId = '';
  String spotifyClientSecret = '';
  String spotifyAccessToken = '';
  int spotifyTokenExpiresAt = 0;
  String spotifyUser = '';
  String deezerArl = '';
  String deezerUser = '';
  String proxyUrl = '';
  bool proxyEnabled = false;

  // General (Основные)
  String defaultPlatform = 'auto'; // 'auto' | 'yandex' | 'spotify' | 'deezer' | 'soundcloud' | 'vk'
  String addTrackPosition = 'start'; // 'start' | 'end'
  String restoreOnLaunch = 'track'; // 'none' | 'track' | 'queue' | 'track_queue'
  bool continueQueue = true;

  // Wave
  String waveMood = 'default';
  String waveDiversity = 'default';
  String waveLanguage = 'any';
  String? radioSessionId;
  String? batchAnchorId;

  // Audio & Uncensored Mode (Аудио)
  String audioQuality = 'high'; // 'medium' | 'high' | 'lossless'
  bool gaplessPlayback = true;
  bool crossfadeEnabled = false;
  bool loudnessNorm = true;
  bool playAfterClose = true;
  bool uncensoredFallback = false;
  bool uncensoredReplaceExplicit = true;
  Map<String, Track> uncensoredOverrides = {};
  double playbackSpeed = 1.0;
  String eqPreset = 'neutral'; // 'neutral' | 'bass' | 'treble' | 'vocal' | 'custom'
  List<double> eqBands = [0, 0, 0, 0, 0, 0];

  // Library & History
  List<Track> likes = [];
  List<Track> recent = [];
  List<PlaylistModel> playlists = [];
  List<ArtistSummary> subscribedArtists = [];
  List<String> searchHistory = [];
  int listenSeconds = 0;
  int listenTrackCount = 0;

  // Appearance (Вид)
  String themeMode = 'dark'; // 'system' | 'dark' | 'light'
  String themePreset = 'amoled'; // one of kDotifyThemes ids
  String tabStyle = 'standard'; // 'standard' | 'rounded' | 'floating' | 'compact'
  bool showPlatformBadges = false;
  String fontFamily = 'MedeoSans'; // 'MedeoSans' | 'RobotoFlex' | 'Inter' | 'MinecraftRus' | 'Unbounded'
  String headingFontFamily = 'RobotoFlexWave';
  double fontScale = 1.0;
  bool glassEnabled = true;
  String glassType = 'balance'; // 'balance' | 'ultra' | 'none'
  double glassOpacity = 0.20; // 0.05..0.90 (Dotify shows 20%)
  double glassBlur = 20.0; // 0..40px
  double bgBlur = 0.0;
  double bgDim = 0.0;
  bool accentFromCover = true;

  // Player (Плеер)
  String fpDisplayMode = 'large'; // 'standard' | 'vinyl' | 'large'
  String fpBgMode = 'animated'; // 'standard' | 'blob' | 'blur' | 'dim' | 'animated'
  String seekbarStyle = 'wave'; // 'wave' | 'live' | 'classic' | 'thin' | 'smooth' | 'wavy' | 'shimmer'
  String fpTitleAlign = 'center'; // 'center' | 'left'
  String fpPlayBtnShape = 'pill'; // 'pill' | 'circle' | 'minimal'

  // Mini-player (Мини плеер)
  String miniPlayerStyle = 'standard'; // 'capsule' | 'standard' | 'minimal' | 'deck'
  String miniBgStyle = 'standard'; // 'standard' | 'cover' | 'transparent'
  String miniCoverShape = 'rounded'; // 'rounded' | 'circle' | 'square'
  String miniCornerRadius = 'rounded'; // 'rounded' | 'pill' | 'sharp'
  String miniProgressStyle = 'bottom_line'; // 'bottom_line' | 'fill' | 'none'

  // Gestures (Жесты)
  String gestureTrackLeft = 'queue'; // 'off' | 'like' | 'queue' | 'play_next'
  String gestureTrackRight = 'like';
  String gestureQueueLeft = 'remove'; // 'off' | 'remove' | 'like'
  String gestureQueueRight = 'play_next';
  String gestureMiniLeft = 'next'; // 'off' | 'next' | 'prev' | 'like'
  String gestureMiniRight = 'prev';
  String gesturePlayerLeft = 'next'; // 'off' | 'next' | 'prev' | 'like'
  String gesturePlayerRight = 'prev';
  String coverDoubleTap = 'like'; // 'off' | 'like' | 'play_pause' | 'next' | 'lyrics'
  String coverTripleTap = 'next'; // 'off' | 'next' | 'prev' | 'like' | 'lyrics'

  // Customization presets
  List<Map<String, dynamic>> savedPresets = [];

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey) ??
        _prefs?.getString(_legacyV2) ??
        _prefs?.getString(_legacyV1);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        apiMode = (map['apiMode'] ?? 'direct').toString();
        final gwU = (map['gatewayUrl'] ?? '').toString().trim();
        final gwS = (map['gatewaySecret'] ?? '').toString().trim();
        gatewayUrl = gwU.isNotEmpty ? gwU : defaultGatewayUrl;
        gatewaySecret = gwS.isNotEmpty ? gwS : defaultGatewaySecret;
        yandexToken = (map['yandexToken'] ?? '').toString();
        yandexUser = (map['yandexUser'] ?? '').toString();
        vkToken = (map['vkToken'] ?? '').toString();
        vkUser = (map['vkUser'] ?? '').toString();
        scClientId = (map['scClientId'] ?? '').toString();
        scAccessToken = (map['scAccessToken'] ?? '').toString();
        spotifyClientId = (map['spotifyClientId'] ?? '').toString();
        spotifyClientSecret = (map['spotifyClientSecret'] ?? '').toString();
        spotifyAccessToken = (map['spotifyAccessToken'] ?? '').toString();
        spotifyTokenExpiresAt = (map['spotifyTokenExpiresAt'] as num?)?.toInt() ?? 0;
        spotifyUser = (map['spotifyUser'] ?? '').toString();
        deezerArl = (map['deezerArl'] ?? '').toString();
        deezerUser = (map['deezerUser'] ?? '').toString();
        proxyUrl = (map['proxyUrl'] ?? '').toString();
        proxyEnabled = map['proxyEnabled'] == true;

        defaultPlatform = (map['defaultPlatform'] ?? 'auto').toString();
        addTrackPosition = (map['addTrackPosition'] ?? 'start').toString();
        restoreOnLaunch = (map['restoreOnLaunch'] ?? 'track').toString();
        continueQueue = map['continueQueue'] != false;

        waveMood = (map['waveMood'] ?? 'default').toString();
        waveDiversity = (map['waveDiversity'] ?? 'default').toString();
        waveLanguage = (map['waveLanguage'] ?? 'any').toString();
        radioSessionId = map['radioSessionId']?.toString();
        batchAnchorId = map['batchAnchorId']?.toString();

        audioQuality = (map['audioQuality'] ?? 'high').toString();
        gaplessPlayback = map['gaplessPlayback'] != false;
        crossfadeEnabled = map['crossfadeEnabled'] == true;
        loudnessNorm = map['loudnessNorm'] != false;
        playAfterClose = map['playAfterClose'] != false;
        uncensoredFallback = map['uncensoredFallback'] == true;
        uncensoredReplaceExplicit = map['uncensoredReplaceExplicit'] != false;
        playbackSpeed = ((map['playbackSpeed'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 2.0);
        eqPreset = (map['eqPreset'] ?? 'neutral').toString();
        if (map['eqBands'] is List && (map['eqBands'] as List).length == 6) {
          eqBands = (map['eqBands'] as List).map((e) => ((e as num?)?.toDouble() ?? 0.0).clamp(-12.0, 12.0)).toList();
        }
        if (map['uncensoredOverrides'] is Map) {
          final rawOv = Map<String, dynamic>.from(map['uncensoredOverrides'] as Map);
          uncensoredOverrides = {
            for (final e in rawOv.entries)
              if (e.value is Map) e.key: Track.fromJson(Map<String, dynamic>.from(e.value as Map)),
          };
        }

        listenSeconds = (map['listenSeconds'] as num?)?.toInt() ?? 0;
        listenTrackCount = (map['listenTrackCount'] as num?)?.toInt() ?? 0;

        themeMode = (map['themeMode'] ?? (map['themePreset'] == 'light' ? 'light' : 'dark')).toString();
        var tp = (map['themePreset'] ?? 'amoled').toString();
        if (tp == 'dark') tp = 'neutral';
        if (tp == 'light') tp = 'neutral';
        if (tp == 'rose') tp = 'floral';
        if (tp == 'forest') tp = 'mint';
        if (!kDotifyThemes.any((t) => t.id == tp)) tp = 'amoled';
        themePreset = tp;

        tabStyle = (map['tabStyle'] ?? 'standard').toString();
        showPlatformBadges = map['showPlatformBadges'] == true;
        fontFamily = (map['fontFamily'] ?? 'MedeoSans').toString();
        if (fontFamily == 'MedeoMono' || fontFamily == 'MedeoPixel') fontFamily = 'MedeoSans';
        headingFontFamily = (map['headingFontFamily'] ?? 'RobotoFlexWave').toString();
        fontScale = ((map['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(0.82, 1.25);
        glassEnabled = map['glassEnabled'] != false;
        glassType = (map['glassType'] ?? 'balance').toString();
        glassOpacity = ((map['glassOpacity'] as num?)?.toDouble() ?? 0.20).clamp(0.05, 0.90);
        glassBlur = ((map['glassBlur'] as num?)?.toDouble() ?? 20.0).clamp(0.0, 40.0);
        bgBlur = ((map['bgBlur'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 40.0);
        bgDim = ((map['bgDim'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.85);
        accentFromCover = map['accentFromCover'] != false;

        fpDisplayMode = (map['fpDisplayMode'] ?? 'large').toString();
        fpBgMode = (map['fpBgMode'] ?? 'animated').toString();
        seekbarStyle = (map['seekbarStyle'] ?? 'wave').toString();
        fpTitleAlign = (map['fpTitleAlign'] ?? 'center').toString();
        fpPlayBtnShape = (map['fpPlayBtnShape'] ?? 'pill').toString();

        miniPlayerStyle = (map['miniPlayerStyle'] ?? 'standard').toString();
        miniBgStyle = (map['miniBgStyle'] ?? 'standard').toString();
        miniCoverShape = (map['miniCoverShape'] ?? 'rounded').toString();
        miniCornerRadius = (map['miniCornerRadius'] ?? 'rounded').toString();
        miniProgressStyle = (map['miniProgressStyle'] ?? 'bottom_line').toString();

        gestureTrackLeft = (map['gestureTrackLeft'] ?? 'queue').toString();
        gestureTrackRight = (map['gestureTrackRight'] ?? 'like').toString();
        gestureQueueLeft = (map['gestureQueueLeft'] ?? 'remove').toString();
        gestureQueueRight = (map['gestureQueueRight'] ?? 'play_next').toString();
        gestureMiniLeft = (map['gestureMiniLeft'] ?? 'next').toString();
        gestureMiniRight = (map['gestureMiniRight'] ?? 'prev').toString();
        gesturePlayerLeft = (map['gesturePlayerLeft'] ?? 'next').toString();
        gesturePlayerRight = (map['gesturePlayerRight'] ?? 'prev').toString();
        coverDoubleTap = (map['coverDoubleTap'] ?? 'like').toString();
        coverTripleTap = (map['coverTripleTap'] ?? 'next').toString();

        likes = (map['likes'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
            .where((t) => t.id.isNotEmpty)
            .toList();
        recent = (map['recent'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
            .where((t) => t.id.isNotEmpty)
            .toList();
        playlists = (map['playlists'] as List? ?? [])
            .whereType<Map>()
            .map((e) => PlaylistModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        subscribedArtists = (map['subscribedArtists'] as List? ?? [])
            .whereType<Map>()
            .map((e) => ArtistSummary.fromJson(Map<String, dynamic>.from(e)))
            .where((a) => a.name.isNotEmpty)
            .toList();
        searchHistory = (map['searchHistory'] as List? ?? [])
            .map((e) => e.toString())
            .where((s) => s.trim().isNotEmpty)
            .take(12)
            .toList();
        if (map['savedPresets'] is List) {
          savedPresets = (map['savedPresets'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final map = {
      'apiMode': apiMode,
      'gatewayUrl': gatewayUrl,
      'gatewaySecret': gatewaySecret,
      'yandexToken': yandexToken,
      'yandexUser': yandexUser,
      'vkToken': vkToken,
      'vkUser': vkUser,
      'scClientId': scClientId,
      'scAccessToken': scAccessToken,
      'spotifyClientId': spotifyClientId,
      'spotifyClientSecret': spotifyClientSecret,
      'spotifyAccessToken': spotifyAccessToken,
      'spotifyTokenExpiresAt': spotifyTokenExpiresAt,
      'spotifyUser': spotifyUser,
      'deezerArl': deezerArl,
      'deezerUser': deezerUser,
      'proxyUrl': proxyUrl,
      'proxyEnabled': proxyEnabled,
      'defaultPlatform': defaultPlatform,
      'addTrackPosition': addTrackPosition,
      'restoreOnLaunch': restoreOnLaunch,
      'continueQueue': continueQueue,
      'waveMood': waveMood,
      'waveDiversity': waveDiversity,
      'waveLanguage': waveLanguage,
      'radioSessionId': radioSessionId,
      'batchAnchorId': batchAnchorId,
      'audioQuality': audioQuality,
      'gaplessPlayback': gaplessPlayback,
      'crossfadeEnabled': crossfadeEnabled,
      'loudnessNorm': loudnessNorm,
      'playAfterClose': playAfterClose,
      'uncensoredFallback': uncensoredFallback,
      'uncensoredReplaceExplicit': uncensoredReplaceExplicit,
      'uncensoredOverrides': uncensoredOverrides.map((k, v) => MapEntry(k, v.toJson())),
      'playbackSpeed': playbackSpeed,
      'eqPreset': eqPreset,
      'eqBands': eqBands,
      'listenSeconds': listenSeconds,
      'listenTrackCount': listenTrackCount,
      'themeMode': themeMode,
      'themePreset': themePreset,
      'tabStyle': tabStyle,
      'showPlatformBadges': showPlatformBadges,
      'fontFamily': fontFamily,
      'headingFontFamily': headingFontFamily,
      'fontScale': fontScale,
      'glassEnabled': glassEnabled,
      'glassType': glassType,
      'glassOpacity': glassOpacity,
      'glassBlur': glassBlur,
      'bgBlur': bgBlur,
      'bgDim': bgDim,
      'accentFromCover': accentFromCover,
      'fpDisplayMode': fpDisplayMode,
      'fpBgMode': fpBgMode,
      'seekbarStyle': seekbarStyle,
      'fpTitleAlign': fpTitleAlign,
      'fpPlayBtnShape': fpPlayBtnShape,
      'miniPlayerStyle': miniPlayerStyle,
      'miniBgStyle': miniBgStyle,
      'miniCoverShape': miniCoverShape,
      'miniCornerRadius': miniCornerRadius,
      'miniProgressStyle': miniProgressStyle,
      'gestureTrackLeft': gestureTrackLeft,
      'gestureTrackRight': gestureTrackRight,
      'gestureQueueLeft': gestureQueueLeft,
      'gestureQueueRight': gestureQueueRight,
      'gestureMiniLeft': gestureMiniLeft,
      'gestureMiniRight': gestureMiniRight,
      'gesturePlayerLeft': gesturePlayerLeft,
      'gesturePlayerRight': gesturePlayerRight,
      'coverDoubleTap': coverDoubleTap,
      'coverTripleTap': coverTripleTap,
      'likes': likes.map((t) => t.toJson()).toList(),
      'recent': recent.map((t) => t.toJson()).toList(),
      'playlists': playlists.map((p) => p.toJson()).toList(),
      'subscribedArtists': subscribedArtists.map((a) => a.toJson()).toList(),
      'searchHistory': searchHistory,
      'savedPresets': savedPresets,
    };
    await _prefs?.setString(_storageKey, jsonEncode(map));
  }

  void update(VoidCallback fn) {
    fn();
    _save();
    notifyListeners();
  }

  bool get hasSpotify =>
      spotifyAccessToken.trim().isNotEmpty ||
      (spotifyClientId.trim().isNotEmpty && spotifyClientSecret.trim().isNotEmpty);

  bool get hasGateway =>
      gatewayUrl.trim().isNotEmpty && gatewaySecret.trim().isNotEmpty;

  bool isLiked(Track? t) {
    if (t == null) return false;
    final k = t.key;
    return likes.any((x) => x.key == k);
  }

  void toggleLike(Track t) {
    update(() {
      final k = t.key;
      if (likes.any((x) => x.key == k)) {
        likes = likes.where((x) => x.key != k).toList();
      } else {
        likes = addTrackPosition == 'end' ? [...likes, t] : [t, ...likes];
      }
    });
  }

  bool isSubscribedArtist(String name, {String? id, String? source}) {
    final nl = name.trim().toLowerCase();
    return subscribedArtists.any((a) =>
        (id != null && id.isNotEmpty && a.id == id && (source == null || a.source == source)) ||
        a.name.trim().toLowerCase() == nl);
  }

  bool toggleSubscribeArtist(ArtistSummary artist) {
    var subscribed = false;
    update(() {
      final nl = artist.name.trim().toLowerCase();
      final idx = subscribedArtists.indexWhere((a) =>
          (artist.id.isNotEmpty && a.id == artist.id && a.source == artist.source) ||
          a.name.trim().toLowerCase() == nl);
      if (idx >= 0) {
        subscribedArtists = [...subscribedArtists]..removeAt(idx);
        subscribed = false;
      } else {
        subscribedArtists = [artist, ...subscribedArtists];
        subscribed = true;
      }
    });
    return subscribed;
  }

  void addSearchQuery(String q) {
    final clean = q.trim();
    if (clean.isEmpty) return;
    update(() {
      searchHistory = [
        clean,
        ...searchHistory.where((x) => x.toLowerCase() != clean.toLowerCase()),
      ].take(12).toList();
    });
  }

  void removeSearchQuery(String q) {
    update(() {
      searchHistory = searchHistory.where((x) => x != q).toList();
    });
  }

  void clearSearchHistory() {
    update(() => searchHistory = []);
  }

  void saveUncensoredOverride(Track orig, Track alt) {
    update(() {
      uncensoredOverrides = {...uncensoredOverrides, orig.key: alt};
    });
  }

  void pushRecent(Track t) {
    update(() {
      final k = t.key;
      recent = [t, ...recent.where((x) => x.key != k)].take(50).toList();
      listenTrackCount++;
    });
  }

  void addListenSeconds(int sec) {
    if (sec <= 0) return;
    listenSeconds += sec;
    _save();
  }

  void addPlaylist(String name, {List<Track> tracks = const [], String coverData = ''}) {
    update(() {
      playlists = [
        PlaylistModel(
          id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
          name: name.trim().isEmpty ? 'Плейлист' : name.trim(),
          tracks: tracks,
          coverData: coverData,
        ),
        ...playlists,
      ];
    });
  }

  void renamePlaylist(String id, String nextName) {
    final clean = nextName.trim();
    if (clean.isEmpty) return;
    update(() {
      playlists = playlists.map((p) => p.id == id ? p.copyWith(name: clean) : p).toList();
    });
  }

  void deletePlaylist(String id) {
    update(() {
      playlists = playlists.where((p) => p.id != id).toList();
    });
  }

  void addTrackToPlaylist(String playlistId, Track t) {
    update(() {
      playlists = playlists.map((p) {
        if (p.id != playlistId) return p;
        if (p.tracks.any((x) => x.key == t.key)) return p;
        final next = addTrackPosition == 'end' ? [...p.tracks, t] : [t, ...p.tracks];
        return p.copyWith(tracks: next);
      }).toList();
    });
  }

  void removeTrackFromPlaylist(String playlistId, Track t) {
    update(() {
      playlists = playlists.map((p) {
        if (p.id != playlistId) return p;
        return p.copyWith(tracks: p.tracks.where((x) => x.key != t.key).toList());
      }).toList();
    });
  }

  void setRotorMeta(String? sessionId, String? batchId) {
    radioSessionId = sessionId;
    batchAnchorId = batchId;
    _save();
  }

  void saveCurrentAsPreset(String name) {
    update(() {
      savedPresets = [
        {
          'id': 'pr_${DateTime.now().millisecondsSinceEpoch}',
          'name': name.trim().isEmpty ? 'Пресет ${savedPresets.length + 1}' : name.trim(),
          'themeMode': themeMode,
          'themePreset': themePreset,
          'fontFamily': fontFamily,
          'tabStyle': tabStyle,
          'fpDisplayMode': fpDisplayMode,
          'fpBgMode': fpBgMode,
          'miniPlayerStyle': miniPlayerStyle,
          'seekbarStyle': seekbarStyle,
        },
        ...savedPresets,
      ];
    });
  }

  void applyPreset(Map<String, dynamic> p) {
    update(() {
      if (p['themeMode'] != null) themeMode = p['themeMode'].toString();
      if (p['themePreset'] != null) themePreset = p['themePreset'].toString();
      if (p['fontFamily'] != null) fontFamily = p['fontFamily'].toString();
      if (p['tabStyle'] != null) tabStyle = p['tabStyle'].toString();
      if (p['fpDisplayMode'] != null) fpDisplayMode = p['fpDisplayMode'].toString();
      if (p['fpBgMode'] != null) fpBgMode = p['fpBgMode'].toString();
      if (p['miniPlayerStyle'] != null) miniPlayerStyle = p['miniPlayerStyle'].toString();
      if (p['seekbarStyle'] != null) seekbarStyle = p['seekbarStyle'].toString();
    });
  }

  void deletePreset(String id) {
    update(() {
      savedPresets = savedPresets.where((p) => p['id'] != id).toList();
    });
  }

  DotifyThemeDef get themeDef =>
      kDotifyThemes.firstWhere((t) => t.id == themePreset, orElse: () => kDotifyThemes[2]);

  bool get isLight {
    if (themeMode == 'light') return true;
    if (themeMode == 'dark') return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.light;
  }

  Color get bgColor => isLight ? themeDef.bgLight : themeDef.bgDark;
  Color get cardColor => isLight ? themeDef.cardLight : themeDef.cardDark;
  Color get accentColor => isLight ? const Color(0xFF101114) : themeDef.accent;
  Color get textColor => isLight ? const Color(0xFF101114) : const Color(0xFFFFFFFF);
  Color get subTextColor => isLight ? const Color(0xFF6B6E7A) : const Color(0x8CFFFFFF);

  double get effectiveBlur => !glassEnabled || glassType == 'none'
      ? 0.0
      : (glassType == 'ultra' ? (glassBlur * 1.4).clamp(12.0, 42.0) : glassBlur);

  TextStyle waveTitleStyle(double size, {Color? color, double? height}) => TextStyle(
        fontFamily: fontFamily == 'MinecraftRus' ? 'MinecraftRus' : 'RobotoFlexWave',
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: fontFamily == 'MinecraftRus' ? 0.0 : -0.6,
        height: height ?? 1.06,
        color: color ?? textColor,
      );

  TextStyle headingStyle(double size, {Color? color, double? height}) => TextStyle(
        fontFamily: fontFamily == 'MinecraftRus'
            ? 'MinecraftRus'
            : (fontFamily == 'Unbounded' ? 'Unbounded' : fontFamily),
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: height ?? 1.12,
        color: color ?? textColor,
      );
}
