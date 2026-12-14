class Track {
  final String id;
  final String source; // 'yandex' | 'vk' | 'soundcloud'
  final String title;
  final String artist;
  final String? cover;
  final String? url;
  final int? durationMs;
  final String? batchId;
  final String? radioSessionId;
  final List<dynamic>? scTranscoding;

  const Track({
    required this.id,
    required this.source,
    required this.title,
    required this.artist,
    this.cover,
    this.url,
    this.durationMs,
    this.batchId,
    this.radioSessionId,
    this.scTranscoding,
  });

  String get key => '${normalizeSource(source)}:$id';

  static String normalizeSource(String raw) {
    final s = raw.trim().toLowerCase();
    if (s == 'ya' || s == 'ym' || s == 'yandex_music') return 'yandex';
    if (s == 'vk' || s == 'vkontakte') return 'vk';
    if (s == 'sc' || s == 'soundcloud') return 'soundcloud';
    return s;
  }

  Track copyWith({
    String? id,
    String? source,
    String? title,
    String? artist,
    String? cover,
    String? url,
    int? durationMs,
    String? batchId,
    String? radioSessionId,
    List<dynamic>? scTranscoding,
  }) {
    return Track(
      id: id ?? this.id,
      source: source ?? this.source,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      cover: cover ?? this.cover,
      url: url ?? this.url,
      durationMs: durationMs ?? this.durationMs,
      batchId: batchId ?? this.batchId,
      radioSessionId: radioSessionId ?? this.radioSessionId,
      scTranscoding: scTranscoding ?? this.scTranscoding,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'title': title,
        'artist': artist,
        if (cover != null) 'cover': cover,
        if (url != null) 'url': url,
        if (durationMs != null) 'durationMs': durationMs,
        if (batchId != null) 'batchId': batchId,
        if (radioSessionId != null) 'radioSessionId': radioSessionId,
        if (scTranscoding != null) 'scTranscoding': scTranscoding,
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
      cover: (json['cover'] ?? json['coverUrl'] ?? json['cover_uri'] ?? json['thumbnail'])?.toString(),
      url: json['url']?.toString(),
      durationMs: ms,
      batchId: json['batchId']?.toString(),
      radioSessionId: json['radioSessionId']?.toString(),
      scTranscoding: json['scTranscoding'] is List ? List<dynamic>.from(json['scTranscoding']) : null,
    );
  }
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
  const WaveMoodOption(this.id, this.label);
}

const kWaveMoods = [
  WaveMoodOption('default', 'Обычная'),
  WaveMoodOption('calm', 'Спокойная'),
  WaveMoodOption('happy', 'Радостная'),
  WaveMoodOption('energetic', 'Хайп'),
  WaveMoodOption('sad', 'Грустная'),
  WaveMoodOption('romantic', 'Сон / Романтика'),
];

const kWaveDiversities = [
  WaveMoodOption('discover', 'Новое'),
  WaveMoodOption('default', 'Вперемешку'),
  WaveMoodOption('favorite', 'Знакомое'),
];
