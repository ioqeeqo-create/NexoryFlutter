import 'package:flutter/material.dart';

class Track {
  final String id;
  final String source; // 'yandex' | 'spotify' | 'deezer' | 'soundcloud' | 'vk'
  final String title;
  final String artist;
  final String? artistId;
  final String? album;
  final String? albumId;
  final String? cover;
  final String? url;
  final String? previewUrl;
  final int? durationMs;
  final String? batchId;
  final String? radioSessionId;
  final List<dynamic>? scTranscoding;
  final bool explicit;
  final bool censored;
  final bool unavailable;
  final String? lyricSnippet;
  final int? chartRank;
  final String? uncensoredSource;

  const Track({
    required this.id,
    required this.source,
    required this.title,
    required this.artist,
    this.artistId,
    this.album,
    this.albumId,
    this.cover,
    this.url,
    this.previewUrl,
    this.durationMs,
    this.batchId,
    this.radioSessionId,
    this.scTranscoding,
    this.explicit = false,
    this.censored = false,
    this.unavailable = false,
    this.lyricSnippet,
    this.chartRank,
    this.uncensoredSource,
  });

  String get key => '${normalizeSource(source)}:$id';

  String get sourceBadge {
    switch (normalizeSource(source)) {
      case 'spotify':
        return 'SP';
      case 'deezer':
        return 'DZ';
      case 'soundcloud':
        return 'SC';
      case 'vk':
        return 'VK';
      default:
        return 'YM';
    }
  }

  Color get sourceColor {
    switch (normalizeSource(source)) {
      case 'spotify':
        return const Color(0xFF1ED760);
      case 'deezer':
        return const Color(0xFF8B5CF6);
      case 'soundcloud':
        return const Color(0xFFFF6A00);
      case 'vk':
        return const Color(0xFF0077FF);
      default:
        return const Color(0xFFFACC15);
    }
  }

  static String normalizeSource(String raw) {
    final s = raw.trim().toLowerCase();
    if (s == 'ya' || s == 'ym' || s == 'yandex_music') return 'yandex';
    if (s == 'vk' || s == 'vkontakte') return 'vk';
    if (s == 'sc' || s == 'soundcloud') return 'soundcloud';
    if (s == 'dz' || s == 'deezer') return 'deezer';
    if (s == 'sp' || s == 'spotify') return 'spotify';
    return s.isEmpty ? 'yandex' : s;
  }

  Track copyWith({
    String? id,
    String? source,
    String? title,
    String? artist,
    String? artistId,
    String? album,
    String? albumId,
    String? cover,
    String? url,
    String? previewUrl,
    int? durationMs,
    String? batchId,
    String? radioSessionId,
    List<dynamic>? scTranscoding,
    bool? explicit,
    bool? censored,
    bool? unavailable,
    String? lyricSnippet,
    int? chartRank,
    String? uncensoredSource,
  }) {
    return Track(
      id: id ?? this.id,
      source: source ?? this.source,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artistId: artistId ?? this.artistId,
      album: album ?? this.album,
      albumId: albumId ?? this.albumId,
      cover: cover ?? this.cover,
      url: url ?? this.url,
      previewUrl: previewUrl ?? this.previewUrl,
      durationMs: durationMs ?? this.durationMs,
      batchId: batchId ?? this.batchId,
      radioSessionId: radioSessionId ?? this.radioSessionId,
      scTranscoding: scTranscoding ?? this.scTranscoding,
      explicit: explicit ?? this.explicit,
      censored: censored ?? this.censored,
      unavailable: unavailable ?? this.unavailable,
      lyricSnippet: lyricSnippet ?? this.lyricSnippet,
      chartRank: chartRank ?? this.chartRank,
      uncensoredSource: uncensoredSource ?? this.uncensoredSource,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'title': title,
        'artist': artist,
        if (artistId != null && artistId!.isNotEmpty) 'artistId': artistId,
        if (album != null && album!.isNotEmpty) 'album': album,
        if (albumId != null && albumId!.isNotEmpty) 'albumId': albumId,
        if (cover != null) 'cover': cover,
        if (url != null) 'url': url,
        if (previewUrl != null && previewUrl!.isNotEmpty) 'previewUrl': previewUrl,
        if (durationMs != null) 'durationMs': durationMs,
        if (batchId != null) 'batchId': batchId,
        if (radioSessionId != null) 'radioSessionId': radioSessionId,
        if (scTranscoding != null) 'scTranscoding': scTranscoding,
        if (explicit) 'explicit': true,
        if (censored) 'censored': true,
        if (unavailable) 'unavailable': true,
        if (lyricSnippet != null && lyricSnippet!.isNotEmpty) 'lyricSnippet': lyricSnippet,
      };

  factory Track.fromJson(Map<String, dynamic> json) {
    final rawSrc = (json['source'] ?? '').toString();
    final src = normalizeSource(rawSrc.isEmpty ? 'yandex' : rawSrc);
    final rawId = (json['id'] ?? json['trackId'] ?? json['track_id'] ?? '').toString().trim();
    String artist = '—';
    final rawArtist = json['artist'] ?? json['artists'] ?? json['author'];
    if (rawArtist is List) {
      artist = rawArtist
          .map((a) => a is String ? a : (a is Map ? (a['name'] ?? '').toString() : ''))
          .where((s) => s.isNotEmpty)
          .join(', ');
    } else if (rawArtist != null) {
      artist = rawArtist.toString();
    }
    if (artist.trim().isEmpty) artist = '—';

    int? ms;
    final rawMs = json['durationMs'] ?? json['duration_ms'];
    if (rawMs is num && rawMs > 0) {
      ms = rawMs.round();
    } else if (json['duration'] is num && (json['duration'] as num) > 0) {
      final d = (json['duration'] as num).toDouble();
      ms = (d > 36000 ? d : d * 1000).round();
    }

    return Track(
      id: rawId,
      source: src,
      title: (json['title'] ?? json['name'] ?? 'Без названия').toString().trim(),
      artist: artist.trim(),
      artistId: json['artistId']?.toString(),
      album: json['album']?.toString(),
      albumId: json['albumId']?.toString(),
      cover: (json['cover'] ?? json['coverUrl'] ?? json['cover_uri'] ?? json['thumbnail'])?.toString(),
      url: json['url']?.toString(),
      previewUrl: json['previewUrl']?.toString(),
      durationMs: ms,
      batchId: json['batchId']?.toString(),
      radioSessionId: json['radioSessionId']?.toString(),
      scTranscoding: json['scTranscoding'] is List ? List<dynamic>.from(json['scTranscoding']) : null,
      explicit: json['explicit'] == true,
      censored: json['censored'] == true,
      unavailable: json['unavailable'] == true,
      lyricSnippet: json['lyricSnippet']?.toString(),
    );
  }
}

class ArtistSummary {
  final String id;
  final String source;
  final String name;
  final String? avatar;
  final int followers;
  final bool verified;

  const ArtistSummary({
    required this.id,
    required this.source,
    required this.name,
    this.avatar,
    this.followers = 0,
    this.verified = false,
  });

  String get key => '${Track.normalizeSource(source)}:${id.isNotEmpty ? id : name.toLowerCase()}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'name': name,
        if (avatar != null) 'avatar': avatar,
        'followers': followers,
        'verified': verified,
      };

  factory ArtistSummary.fromJson(Map<String, dynamic> j) => ArtistSummary(
        id: (j['id'] ?? '').toString(),
        source: Track.normalizeSource((j['source'] ?? 'yandex').toString()),
        name: (j['name'] ?? 'Исполнитель').toString(),
        avatar: (j['avatar'] ?? j['cover'])?.toString(),
        followers: (j['followers'] as num?)?.toInt() ?? 0,
        verified: j['verified'] == true,
      );
}

class AlbumSummary {
  final String id;
  final String source;
  final String title;
  final String artist;
  final String? artistId;
  final String year;
  final String? cover;
  final int trackCount;

  const AlbumSummary({
    required this.id,
    required this.source,
    required this.title,
    required this.artist,
    this.artistId,
    this.year = '',
    this.cover,
    this.trackCount = 0,
  });
}

class PlaylistSummary {
  final String id;
  final String source;
  final String title;
  final String author;
  final String? ownerUid;
  final String? kind;
  final String? cover;
  final int trackCount;

  const PlaylistSummary({
    required this.id,
    required this.source,
    required this.title,
    required this.author,
    this.ownerUid,
    this.kind,
    this.cover,
    this.trackCount = 0,
  });
}

class SearchBundle {
  final List<Track> tracks;
  final List<ArtistSummary> artists;
  final List<AlbumSummary> albums;
  final List<PlaylistSummary> playlists;

  const SearchBundle({
    this.tracks = const [],
    this.artists = const [],
    this.albums = const [],
    this.playlists = const [],
  });

  bool get isEmpty => tracks.isEmpty && artists.isEmpty && albums.isEmpty && playlists.isEmpty;
}

class ArtistDetail {
  final String id;
  final String source;
  final String name;
  final String? avatar;
  final bool verified;
  final int followers;
  final int listeners;
  final List<String> genres;
  final String description;
  final List<Track> popular;
  final List<AlbumSummary> albums;
  final List<ArtistSummary> related;

  const ArtistDetail({
    required this.id,
    required this.source,
    required this.name,
    this.avatar,
    this.verified = false,
    this.followers = 0,
    this.listeners = 0,
    this.genres = const [],
    this.description = '',
    this.popular = const [],
    this.albums = const [],
    this.related = const [],
  });

  ArtistSummary toSummary() => ArtistSummary(
        id: id,
        source: source,
        name: name,
        avatar: avatar,
        followers: followers,
        verified: verified,
      );
}

class PlaylistModel {
  final String id;
  final String name;
  final String coverData;
  final String description;
  final List<Track> tracks;

  const PlaylistModel({
    required this.id,
    required this.name,
    this.coverData = '',
    this.description = '',
    required this.tracks,
  });

  PlaylistModel copyWith({
    String? name,
    String? coverData,
    String? description,
    List<Track>? tracks,
  }) {
    return PlaylistModel(
      id: id,
      name: name ?? this.name,
      coverData: coverData ?? this.coverData,
      description: description ?? this.description,
      tracks: tracks ?? this.tracks,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'coverData': coverData,
        'description': description,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    final list = (json['tracks'] as List? ?? [])
        .whereType<Map>()
        .map((m) => Track.fromJson(Map<String, dynamic>.from(m)))
        .where((t) => t.id.isNotEmpty)
        .toList();
    return PlaylistModel(
      id: (json['id'] ?? 'pl_${DateTime.now().millisecondsSinceEpoch}').toString(),
      name: (json['name'] ?? 'Плейлист').toString(),
      coverData: (json['coverData'] ?? json['cover'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      tracks: list,
    );
  }
}

class LyricLine {
  final double timeSec;
  final String text;
  const LyricLine({required this.timeSec, required this.text});
}

class LyricsResult {
  final bool ok;
  final List<LyricLine> synced;
  final String plain;
  const LyricsResult({this.ok = false, this.synced = const [], this.plain = ''});
}

class WaveMoodOption {
  final String id;
  final String label;
  final Color tint;
  const WaveMoodOption(this.id, this.label, [this.tint = const Color(0xFFFFFFFF)]);
}

const kWaveMoods = [
  WaveMoodOption('default', 'Мой вкус', Color(0xFF8B5CF6)),
  WaveMoodOption('calm', 'Спокойная', Color(0xFF38BDF8)),
  WaveMoodOption('happy', 'Радостная', Color(0xFFFACC15)),
  WaveMoodOption('energetic', 'Бодрая', Color(0xFFFB7185)),
  WaveMoodOption('sad', 'Грустная', Color(0xFF6366F1)),
  WaveMoodOption('romantic', 'Романтика', Color(0xFFEC4899)),
];

const kWaveDiversities = [
  WaveMoodOption('discover', 'Новое'),
  WaveMoodOption('default', 'Баланс'),
  WaveMoodOption('favorite', 'Знакомое'),
];

const kWaveLanguages = [
  WaveMoodOption('any', 'Любой язык'),
  WaveMoodOption('russian', 'Русские'),
  WaveMoodOption('not-russian', 'Зарубежные'),
];
