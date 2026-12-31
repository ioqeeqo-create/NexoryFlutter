import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track.dart';

class NexoryStore extends ChangeNotifier {
  static const _storageKey = 'nexory_flutter_v2';
  static const _legacyStorageKey = 'nexory_flutter_v1';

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

  // Wave
  String waveMood = 'default';
  String waveDiversity = 'default';
  String waveLanguage = 'any'; // 'any' | 'russian' | 'not-russian'
  String? radioSessionId;
  String? batchAnchorId;

  // Audio & Uncensored Mode
  bool uncensoredFallback = false;
  bool uncensoredReplaceExplicit = true;
  Map<String, Track> uncensoredOverrides = {};
  double playbackSpeed = 1.0;

  // Library & History
  List<Track> likes = [];
  List<Track> recent = [];
  List<PlaylistModel> playlists = [];
  List<ArtistSummary> subscribedArtists = [];
  List<String> searchHistory = [];
  int listenSeconds = 0;
  int listenTrackCount = 0;

  // Theme & UI customization (Desktop v1.9 DNA)
  String themePreset = 'amoled'; // 'amoled' | 'dark' | 'light' | 'rose' | 'forest'
  String fontFamily = 'Inter'; // 'Inter' | 'MedeoSans' | 'RobotoFlex' | 'MinecraftRus'
  String headingFontFamily = 'Unbounded';
  double fontScale = 1.0;
  double glassBlur = 22.0;
  double glassOpacity = 0.76;
  bool accentFromCover = true;

  // Player & Mini-player styles
  String fpDisplayMode = 'large'; // 'large' | 'standard' | 'vinyl'
  String fpBgMode = 'animated'; // 'animated' | 'blur' | 'blob' | 'dim'
  String seekbarStyle = 'wave'; // 'wave' | 'live' | 'classic' | 'thin' | 'smooth' | 'wavy' | 'shimmer'
  String miniPlayerStyle = 'capsule'; // 'capsule' | 'standard' | 'minimal'

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey) ?? _prefs?.getString(_legacyStorageKey);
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

        waveMood = (map['waveMood'] ?? 'default').toString();
        waveDiversity = (map['waveDiversity'] ?? 'default').toString();
        waveLanguage = (map['waveLanguage'] ?? 'any').toString();
        radioSessionId = map['radioSessionId']?.toString();
        batchAnchorId = map['batchAnchorId']?.toString();

        uncensoredFallback = map['uncensoredFallback'] == true;
        uncensoredReplaceExplicit = map['uncensoredReplaceExplicit'] != false;
        playbackSpeed = ((map['playbackSpeed'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 2.0);
        if (map['uncensoredOverrides'] is Map) {
          final rawOv = Map<String, dynamic>.from(map['uncensoredOverrides'] as Map);
          uncensoredOverrides = {
            for (final e in rawOv.entries)
              if (e.value is Map) e.key: Track.fromJson(Map<String, dynamic>.from(e.value as Map)),
          };
        }

        listenSeconds = (map['listenSeconds'] as num?)?.toInt() ?? 0;
        listenTrackCount = (map['listenTrackCount'] as num?)?.toInt() ?? 0;

        themePreset = (map['themePreset'] ?? 'amoled').toString();
        fontFamily = (map['fontFamily'] ?? 'Inter').toString();
        if (fontFamily == 'MedeoMono' || fontFamily == 'MedeoPixel') fontFamily = 'Inter';
        headingFontFamily = (map['headingFontFamily'] ?? 'Unbounded').toString();
        fontScale = ((map['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.25);
        glassBlur = ((map['glassBlur'] as num?)?.toDouble() ?? 22.0).clamp(4.0, 40.0);
        glassOpacity = ((map['glassOpacity'] as num?)?.toDouble() ?? 0.76).clamp(0.35, 0.96);
        accentFromCover = map['accentFromCover'] != false;

        fpDisplayMode = (map['fpDisplayMode'] ?? 'large').toString();
        fpBgMode = (map['fpBgMode'] ?? 'animated').toString();
        seekbarStyle = (map['seekbarStyle'] ?? 'wave').toString();
        miniPlayerStyle = (map['miniPlayerStyle'] ?? 'capsule').toString();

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
      'waveMood': waveMood,
      'waveDiversity': waveDiversity,
      'waveLanguage': waveLanguage,
      'radioSessionId': radioSessionId,
      'batchAnchorId': batchAnchorId,
      'uncensoredFallback': uncensoredFallback,
      'uncensoredReplaceExplicit': uncensoredReplaceExplicit,
      'uncensoredOverrides': uncensoredOverrides.map((k, v) => MapEntry(k, v.toJson())),
      'playbackSpeed': playbackSpeed,
      'listenSeconds': listenSeconds,
      'listenTrackCount': listenTrackCount,
      'themePreset': themePreset,
      'fontFamily': fontFamily,
      'headingFontFamily': headingFontFamily,
      'fontScale': fontScale,
      'glassBlur': glassBlur,
      'glassOpacity': glassOpacity,
      'accentFromCover': accentFromCover,
      'fpDisplayMode': fpDisplayMode,
      'fpBgMode': fpBgMode,
      'seekbarStyle': seekbarStyle,
      'miniPlayerStyle': miniPlayerStyle,
      'likes': likes.map((t) => t.toJson()).toList(),
      'recent': recent.map((t) => t.toJson()).toList(),
      'playlists': playlists.map((p) => p.toJson()).toList(),
      'subscribedArtists': subscribedArtists.map((a) => a.toJson()).toList(),
      'searchHistory': searchHistory,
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
        likes = [t, ...likes];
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
        return p.copyWith(tracks: [t, ...p.tracks]);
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

  bool get isLight => themePreset == 'light';

  Color get bgColor {
    switch (themePreset) {
      case 'light':
        return const Color(0xFFF4F5F8);
      case 'dark':
        return const Color(0xFF0B0D12);
      case 'rose':
        return const Color(0xFF16070F);
      case 'forest':
        return const Color(0xFF06110C);
      case 'amoled':
      default:
        return const Color(0xFF000000);
    }
  }

  Color get cardColor {
    switch (themePreset) {
      case 'light':
        return const Color(0xFFFFFFFF);
      case 'dark':
        return const Color(0xFF141821);
      case 'rose':
        return const Color(0xFF230C18);
      case 'forest':
        return const Color(0xFF0E1D16);
      case 'amoled':
      default:
        return const Color(0xFF111216);
    }
  }

  Color get accentColor {
    switch (themePreset) {
      case 'rose':
        return const Color(0xFFF43F5E);
      case 'forest':
        return const Color(0xFF1ED760);
      case 'light':
        return const Color(0xFF111114);
      case 'dark':
        return const Color(0xFF8B5CF6);
      case 'amoled':
      default:
        return const Color(0xFFFFFFFF);
    }
  }

  Color get textColor => isLight ? const Color(0xFF101114) : const Color(0xFFFFFFFF);
  Color get subTextColor => isLight ? const Color(0xFF5A5D69) : const Color(0x99FFFFFF);

  TextStyle headingStyle(double size, {Color? color, double? height}) => TextStyle(
        fontFamily: headingFontFamily == 'Unbounded' ? 'Unbounded' : fontFamily,
        fontSize: size,
        fontWeight: headingFontFamily == 'Unbounded' ? FontWeight.w800 : FontWeight.w700,
        letterSpacing: headingFontFamily == 'Unbounded' ? -0.4 : -0.2,
        height: height ?? 1.12,
        color: color ?? textColor,
      );
}
