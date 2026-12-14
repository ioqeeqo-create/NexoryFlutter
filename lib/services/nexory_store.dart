import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track.dart';

class NexoryStore extends ChangeNotifier {
  static const _storageKey = 'nexory_flutter_v1';

  SharedPreferences? _prefs;

  static const defaultGatewayUrl = 'http://85.239.34.229';
  static const defaultGatewaySecret =
      'd7e68022ac41dd20db61c45f6ed54222c0bd56e5313f15b50263ef3358c70dca';

  // API & Tokens
  String apiMode = 'auto'; // 'direct' | 'gateway' | 'auto'
  String gatewayUrl = defaultGatewayUrl;
  String gatewaySecret = defaultGatewaySecret;
  String yandexToken = '';
  String vkToken = '';
  String scClientId = '';
  String scAccessToken = '';

  // Wave
  String waveMood = 'default';
  String waveDiversity = 'default';
  String? radioSessionId;
  String? batchAnchorId;

  // Library
  List<Track> likes = [];
  List<Track> recent = [];
  List<PlaylistModel> playlists = [];
  int listenSeconds = 0;
  int listenTrackCount = 0;

  // Theme & UI customization
  String themePreset = 'amoled'; // 'amoled' | 'dark' | 'light' | 'rose'
  String fontFamily = 'MedeoSans'; // 'MedeoSans' | 'MedeoMono' | 'MedeoPixel'
  double fontScale = 1.0;
  double glassBlur = 24.0;
  double glassOpacity = 0.72;
  bool accentFromCover = false;

  // Player & Mini-player styles
  String fpDisplayMode = 'large'; // 'large' | 'standard' | 'vinyl'
  String fpBgMode = 'blur'; // 'blur' | 'blob' | 'dim' | 'animated'
  String seekbarStyle = 'wave'; // 'classic' | 'thin' | 'smooth' | 'wavy' | 'shimmer' | 'wave' | 'live'
  String miniPlayerStyle = 'capsule'; // 'capsule' | 'standard' | 'minimal'

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        apiMode = (map['apiMode'] ?? 'auto').toString();
        final gwU = (map['gatewayUrl'] ?? '').toString().trim();
        final gwS = (map['gatewaySecret'] ?? '').toString().trim();
        gatewayUrl = gwU.isNotEmpty ? gwU : defaultGatewayUrl;
        gatewaySecret = gwS.isNotEmpty ? gwS : defaultGatewaySecret;
        yandexToken = (map['yandexToken'] ?? '').toString();
        vkToken = (map['vkToken'] ?? '').toString();
        scClientId = (map['scClientId'] ?? '').toString();
        scAccessToken = (map['scAccessToken'] ?? '').toString();
        waveMood = (map['waveMood'] ?? 'default').toString();
        waveDiversity = (map['waveDiversity'] ?? 'default').toString();
        radioSessionId = map['radioSessionId']?.toString();
        batchAnchorId = map['batchAnchorId']?.toString();
        listenSeconds = (map['listenSeconds'] as num?)?.toInt() ?? 0;
        listenTrackCount = (map['listenTrackCount'] as num?)?.toInt() ?? 0;

        themePreset = (map['themePreset'] ?? 'amoled').toString();
        fontFamily = (map['fontFamily'] ?? 'MedeoSans').toString();
        fontScale = (map['fontScale'] as num?)?.toDouble() ?? 1.0;
        glassBlur = (map['glassBlur'] as num?)?.toDouble() ?? 24.0;
        glassOpacity = (map['glassOpacity'] as num?)?.toDouble() ?? 0.72;
        accentFromCover = map['accentFromCover'] == true;

        fpDisplayMode = (map['fpDisplayMode'] ?? 'large').toString();
        fpBgMode = (map['fpBgMode'] ?? 'blur').toString();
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
      'vkToken': vkToken,
      'scClientId': scClientId,
      'scAccessToken': scAccessToken,
      'waveMood': waveMood,
      'waveDiversity': waveDiversity,
      'radioSessionId': radioSessionId,
      'batchAnchorId': batchAnchorId,
      'listenSeconds': listenSeconds,
      'listenTrackCount': listenTrackCount,
      'themePreset': themePreset,
      'fontFamily': fontFamily,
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
    };
    await _prefs?.setString(_storageKey, jsonEncode(map));
  }

  void update(VoidCallback fn) {
    fn();
    _save();
    notifyListeners();
  }

  bool get hasDirectTokens =>
      yandexToken.trim().isNotEmpty ||
      vkToken.trim().isNotEmpty ||
      scClientId.trim().isNotEmpty ||
      scAccessToken.trim().isNotEmpty;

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

  void pushRecent(Track t) {
    update(() {
      final k = t.key;
      recent = [t, ...recent.where((x) => x.key != k)].take(40).toList();
      listenTrackCount++;
    });
  }

  void addListenSeconds(int sec) {
    if (sec <= 0) return;
    listenSeconds += sec;
    _save();
    notifyListeners();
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
        return p.copyWith(tracks: [...p.tracks, t]);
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
        return const Color(0xFFF5F5F7);
      case 'dark':
        return const Color(0xFF0E1117);
      case 'rose':
        return const Color(0xFF1A0710);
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
        return const Color(0xFF171C26);
      case 'rose':
        return const Color(0xFF280D1B);
      case 'amoled':
      default:
        return const Color(0xFF111114);
    }
  }

  Color get textColor => isLight ? const Color(0xFF111111) : const Color(0xFFFFFFFF);
  Color get subTextColor => isLight ? const Color(0xFF55555E) : const Color(0x99FFFFFF);
}
