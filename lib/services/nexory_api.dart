import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../models/track.dart';
import 'nexory_store.dart';

class NexoryApi {
  static const _ymBase = 'https://api.music.yandex.net';
  static const _ymWaveStation = 'user:onyourwave';
  static const _vkUa = 'KateMobileAndroid/56 lite-460 (Android 9; 9; SDK 28; HIGH)';
  static const _webUa =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';
  static const _scApiV2 = 'https://api-v2.soundcloud.com';
  static const _dzApi = 'https://api.deezer.com';
  static const _dzWeb = 'https://www.deezer.com';
  static const _spApi = 'https://api.spotify.com/v1';
  static const _spAccounts = 'https://accounts.spotify.com/api/token';
  static const _fallbackScCid = 'KKzJxmw11tYpCs6T24P4uUYhqmjalG6M';

  final NexoryStore store;
  NexoryApi(this.store);

  String _cachedScCid = '';
  final List<String> _waveQueueIds = [];
  final List<String> _waveSeenIds = [];
  String _waveSettingsSig = '';
  final Map<String, Track> _uncensoredCache = {};
  final Map<String, Track> _spotifyBridgeCache = {};

  // --- HELPERS ---

  String? _ymCover(Map t, {int size = 400}) {
    var raw = t['coverUri']?.toString();
    if (raw == null || raw.isEmpty) {
      final albums = t['albums'];
      if (albums is List && albums.isNotEmpty && albums.first is Map) {
        raw = (albums.first as Map)['coverUri']?.toString();
      }
    }
    if (raw == null || raw.isEmpty) {
      final cov = t['cover'];
      if (cov is Map) {
        raw = cov['uri']?.toString() ??
            ((cov['itemsUri'] is List && (cov['itemsUri'] as List).isNotEmpty)
                ? (cov['itemsUri'] as List).first?.toString()
                : null);
      }
    }
    raw ??= t['ogImage']?.toString();
    if (raw == null || raw.trim().isEmpty) return null;
    raw = raw.trim().replaceAll('%%', '${size}x$size');
    if (raw.startsWith('//')) return 'https:$raw';
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) return 'https://$raw';
    return raw.replaceFirst('http://', 'https://');
  }

  String? _scArt(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return null;
    final hi = s.replaceAll('-large.', '-t500x500.');
    if (hi.contains('sndcdn.com/')) {
      // Proxy sndcdn.com via wsrv.nl so SoundCloud covers load reliably on RU mobile networks
      return 'https://wsrv.nl/?url=${Uri.encodeComponent(hi)}&w=400&h=400&fit=cover&output=webp&q=78';
    }
    return hi;
  }

  String _cleanYmToken(String raw) {
    var t = raw.trim();
    t = t.replaceFirst(RegExp(r'^OAuth\s+', caseSensitive: false), '');
    return t.trim();
  }

  Map<String, String> _ymHeaders(String oauth) => {
        if (oauth.isNotEmpty) 'Authorization': 'OAuth $oauth',
        'X-Yandex-Music-Client': 'YandexMusicAndroid/24023621',
        'Accept': 'application/json',
      };

  Map<String, String> _ymRotorHeaders(String oauth) => {
        ..._ymHeaders(oauth),
        'Content-Type': 'application/json',
      };

  ({bool explicit, bool censored, bool unavailable}) _ymFlags(Map t) {
    final disc = (t['disclaimers'] is List) ? (t['disclaimers'] as List).map((e) => e.toString()).toList() : const <String>[];
    final explicit = t['contentWarning']?.toString() == 'explicit' ||
        disc.any((d) => d.toLowerCase() == 'explicit');
    final version = (t['version'] ?? '').toString();
    final censored = disc.any((d) => RegExp(r'^exclamationIcon:|^descriptionText:|censor|clean|modal|excl', caseSensitive: false).hasMatch(d)) ||
        RegExp(r'\b(clean|censored|edited|radio\s*edit)\b', caseSensitive: false).hasMatch(version);
    final unavailable = t['available'] == false;
    return (explicit: explicit, censored: censored, unavailable: unavailable);
  }

  Track _mapYmTrack(Map t, {String? batchId, String? radioSessionId, int? chartRank}) {
    final artistsList = (t['artists'] as List? ?? []).whereType<Map>().toList();
    final artist = artistsList.map((a) => (a['name'] ?? '').toString()).where((s) => s.isNotEmpty).join(', ');
    final firstArtId = artistsList.isNotEmpty ? (artistsList.first['id']?.toString()) : null;
    final albumsList = (t['albums'] as List? ?? []).whereType<Map>().toList();
    final album = albumsList.isNotEmpty ? albumsList.first['title']?.toString() : null;
    final albumId = albumsList.isNotEmpty ? albumsList.first['id']?.toString() : null;
    final fl = _ymFlags(t);
    return Track(
      id: (t['id'] ?? '').toString().split(':').first,
      source: 'yandex',
      title: (t['title'] ?? 'Без названия').toString(),
      artist: artist.isEmpty ? '—' : artist,
      artistId: firstArtId,
      album: album,
      albumId: albumId,
      cover: _ymCover(t, size: 400),
      durationMs: (t['durationMs'] as num?)?.toInt(),
      batchId: batchId,
      radioSessionId: radioSessionId,
      explicit: fl.explicit,
      censored: fl.censored,
      unavailable: fl.unavailable,
      chartRank: chartRank,
    );
  }

  Track _mapScTrack(Map t) {
    final user = t['user'] is Map ? t['user'] as Map : const {};
    final art = _scArt(t['artwork_url']?.toString() ?? user['avatar_url']?.toString());
    return Track(
      id: (t['id'] ?? '').toString(),
      source: 'soundcloud',
      title: (t['title'] ?? 'Без названия').toString(),
      artist: (user['username'] ?? t['publisher_metadata']?['artist'] ?? '—').toString(),
      artistId: user['id']?.toString(),
      album: t['genre']?.toString(),
      cover: art,
      durationMs: (t['duration'] as num?)?.toInt() ?? (t['full_duration'] as num?)?.toInt(),
      scTranscoding: t['media']?['transcodings'] is List ? List<dynamic>.from(t['media']['transcodings']) : null,
    );
  }

  Track _mapDzTrack(Map t, {String? fallbackAlbum, String? fallbackCover}) {
    final al = t['album'] is Map ? t['album'] as Map : const {};
    final ar = t['artist'] is Map ? t['artist'] as Map : const {};
    final cover = (al['cover_big'] ?? al['cover_medium'] ?? al['cover_xl'] ?? fallbackCover)?.toString();
    return Track(
      id: (t['id'] ?? '').toString(),
      source: 'deezer',
      title: (t['title'] ?? t['title_short'] ?? 'Без названия').toString(),
      artist: (ar['name'] ?? '—').toString(),
      artistId: ar['id']?.toString(),
      album: (al['title'] ?? fallbackAlbum)?.toString(),
      albumId: al['id']?.toString(),
      cover: cover,
      durationMs: ((t['duration'] as num?)?.toInt() ?? 0) * 1000,
      previewUrl: t['preview']?.toString(),
      explicit: t['explicit_lyrics'] == true,
    );
  }

  String? _pickSpImage(dynamic images) {
    if (images is! List || images.isEmpty) return null;
    final list = images.whereType<Map>().where((x) => (x['url'] ?? '').toString().isNotEmpty).toList();
    if (list.isEmpty) return null;
    list.sort((a, b) => ((b['width'] as num?) ?? 0).compareTo((a['width'] as num?) ?? 0));
    return list.first['url']?.toString();
  }

  Track? _mapSpTrack(Map? t, {String? fallbackAlbum, String? fallbackCover}) {
    if (t == null || (t['id'] ?? '').toString().isEmpty) return null;
    final al = t['album'] is Map ? t['album'] as Map : const {};
    final arts = (t['artists'] as List? ?? []).whereType<Map>().toList();
    final artist = arts.map((a) => (a['name'] ?? '').toString()).where((s) => s.isNotEmpty).join(', ');
    return Track(
      id: t['id'].toString(),
      source: 'spotify',
      title: (t['name'] ?? 'Без названия').toString(),
      artist: artist.isEmpty ? '—' : artist,
      artistId: arts.isNotEmpty ? arts.first['id']?.toString() : null,
      album: (al['name'] ?? fallbackAlbum)?.toString(),
      albumId: al['id']?.toString(),
      cover: _pickSpImage(al['images']) ?? fallbackCover,
      durationMs: (t['duration_ms'] as num?)?.toInt(),
      previewUrl: t['preview_url']?.toString(),
      explicit: t['explicit'] == true,
    );
  }

  // --- GATEWAY (OPTIONAL FALLBACK) ---

  List<String> _gatewayBases() {
    final raw = store.gatewayUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (raw.isEmpty) return [];
    final out = <String>[raw];
    if (!RegExp(r':\d+$').hasMatch(raw)) {
      out.add('$raw:3950');
    } else if (raw.endsWith(':3950')) {
      out.add(raw.substring(0, raw.length - 5));
    }
    return out;
  }

  Future<Map<String, dynamic>> _postGateway(String path, Map<String, dynamic> body,
      {Duration timeout = const Duration(seconds: 18)}) async {
    final bases = _gatewayBases();
    final secret = store.gatewaySecret.trim();
    if (bases.isEmpty || secret.isEmpty) {
      throw Exception('Укажите URL и Secret Gateway в настройках');
    }
    Object? lastErr;
    for (final base in bases) {
      try {
        final res = await http
            .post(
              Uri.parse('$base/mobile/v1$path'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $secret',
              },
              body: jsonEncode(body),
            )
            .timeout(timeout);
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        if (res.statusCode >= 400 || data['ok'] == false) {
          throw Exception(data['error'] ?? 'HTTP ${res.statusCode}');
        }
        return data;
      } catch (e) {
        lastErr = e;
      }
    }
    throw Exception(lastErr?.toString().replaceFirst('Exception: ', '') ?? 'Gateway не отвечает');
  }

  Map<String, String> _gatewayTokens() => {
        'yandexToken': store.yandexToken,
        'vkToken': store.vkToken,
        'soundcloudClientId': store.scClientId,
        'soundcloudAccessToken': store.scAccessToken,
      };

  // --- VALIDATION ---

  Future<String> validateYandex(String raw) async {
    final oauth = _cleanYmToken(raw);
    if (oauth.isEmpty) throw Exception('Пустой токен Яндекса');
    final res = await http
        .get(Uri.parse('$_ymBase/account/status'), headers: _ymHeaders(oauth))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw Exception('Токен Яндекса недействителен');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final acc = data['result']?['account'];
    return (acc?['displayName'] ?? acc?['login'] ?? 'Подключено').toString();
  }

  Future<String> validateVk(String raw) async {
    final token = raw.trim();
    if (token.isEmpty) throw Exception('Пустой токен VK');
    final res = await http
        .post(
          Uri.parse('https://api.vk.com/method/users.get'),
          headers: {'User-Agent': _vkUa},
          body: {'access_token': token, 'fields': 'photo_100', 'v': '5.131'},
        )
        .timeout(const Duration(seconds: 12));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (data['error'] != null) {
      throw Exception(data['error']['error_msg'] ?? 'Ошибка VK API');
    }
    final list = data['response'] as List? ?? [];
    if (list.isEmpty) throw Exception('Пустой ответ VK');
    final u = list.first as Map;
    return '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
  }

  Future<String> validateDeezer(String raw) async {
    final arl = raw.trim();
    if (arl.isEmpty) throw Exception('Вставь ARL-токен Deezer');
    final res = await http.get(
      Uri.parse('$_dzWeb/ajax/gw-light.php?method=deezer.getUserData&input=3&api_version=1.0&api_token=null'),
      headers: {'Cookie': 'arl=$arl', 'User-Agent': _webUa, 'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 12));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final u = data['results']?['USER'] as Map?;
    final uid = (u?['USER_ID'] as num?)?.toInt() ?? 0;
    if (uid == 0) throw Exception('ARL-токен Deezer недействителен');
    return (u?['BLOG_NAME'] ?? u?['FIRSTNAME'] ?? 'Deezer #$uid').toString();
  }

  Future<String> ensureScClientId({bool force = false}) async {
    if (!force && _cachedScCid.isNotEmpty) return _cachedScCid;
    final userCid = store.scClientId.trim();
    if (!force && userCid.isNotEmpty) {
      _cachedScCid = userCid;
      return userCid;
    }
    if (!force) {
      try {
        final chk = await http
            .get(Uri.parse('$_scApiV2/search/tracks?q=a&limit=1&client_id=$_fallbackScCid'))
            .timeout(const Duration(seconds: 7));
        if (chk.statusCode == 200) {
          _cachedScCid = _fallbackScCid;
          return _fallbackScCid;
        }
      } catch (_) {}
    }
    final discovered = await discoverSoundCloudClientId();
    _cachedScCid = discovered;
    store.update(() => store.scClientId = discovered);
    return discovered;
  }

  Future<String> validateSoundCloud(String raw) async {
    final cred = raw.trim().isEmpty ? await ensureScClientId(force: false) : raw.trim();
    final res = await http
        .get(Uri.parse('$_scApiV2/search/tracks?q=lofi&limit=1&client_id=$cred'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      _cachedScCid = cred;
      return 'Client ID активен';
    }
    throw Exception('SoundCloud отклонил ключ (${res.statusCode})');
  }

  Future<String> discoverSoundCloudClientId() async {
    try {
      final page = await http
          .get(Uri.parse('https://soundcloud.com/discover'), headers: {'User-Agent': _webUa})
          .timeout(const Duration(seconds: 10));
      final jsUrls = RegExp(r'https://a-v2\.sndcdn\.com/assets/[^"\s]+\.js')
          .allMatches(page.body)
          .map((m) => m.group(0)!)
          .toList();
      for (final url in jsUrls.reversed.take(6)) {
        final js = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 9));
        final match = RegExp(r'client_id\s*[:=]\s*["\x27]([a-zA-Z0-9]{20,40})["\x27]').firstMatch(js.body);
        if (match != null) {
          final cid = match.group(1)!;
          final check = await http
              .get(Uri.parse('$_scApiV2/search/tracks?q=test&limit=1&client_id=$cid'))
              .timeout(const Duration(seconds: 7));
          if (check.statusCode == 200) return cid;
        }
      }
    } catch (_) {}
    return _fallbackScCid;
  }

  // --- SPOTIFY AUTH & API (Client Credentials works from Russia WITHOUT VPN!) ---

  Future<String> _fetchSpotifyClientToken(String cid, String secret) async {
    final basic = base64Encode(utf8.encode('$cid:$secret'));
    final res = await http.post(
      Uri.parse(_spAccounts),
      headers: {
        'Authorization': 'Basic $basic',
        'Content-Type': 'application/x-www-form-urlencoded',
        'User-Agent': _webUa,
      },
      body: 'grant_type=client_credentials',
    ).timeout(const Duration(seconds: 12));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final tok = data['access_token']?.toString() ?? '';
    if (res.statusCode >= 400 || tok.isEmpty) {
      throw Exception(data['error_description'] ?? data['error'] ?? 'Неверные ключи Spotify');
    }
    final exp = DateTime.now().millisecondsSinceEpoch + (((data['expires_in'] as num?)?.toInt() ?? 3600) - 60) * 1000;
    store.update(() {
      store.spotifyAccessToken = tok;
      store.spotifyTokenExpiresAt = exp;
    });
    return tok;
  }

  Future<String> _ensureSpotifyToken({bool force = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force &&
        store.spotifyAccessToken.trim().isNotEmpty &&
        (store.spotifyTokenExpiresAt == 0 || store.spotifyTokenExpiresAt > now + 45000)) {
      return store.spotifyAccessToken.trim();
    }
    if (store.spotifyClientId.trim().isNotEmpty && store.spotifyClientSecret.trim().isNotEmpty) {
      return _fetchSpotifyClientToken(store.spotifyClientId.trim(), store.spotifyClientSecret.trim());
    }
    if (store.spotifyAccessToken.trim().isNotEmpty && !force) return store.spotifyAccessToken.trim();
    throw Exception('Подключи Spotify (ClientID:ClientSecret) в Настройках → Сервисы');
  }

  Future<Map<String, dynamic>> _spGet(String path, [Map<String, String>? params, bool retry = true]) async {
    final tok = await _ensureSpotifyToken();
    final base = path.startsWith('http') ? Uri.parse(path) : Uri.parse('$_spApi$path');
    final uri = params != null && params.isNotEmpty ? base.replace(queryParameters: params) : base;
    final res = await http.get(uri, headers: {
      'Authorization': 'Bearer $tok',
      'Accept': 'application/json',
      'User-Agent': _webUa,
    }).timeout(const Duration(seconds: 12));
    if (res.statusCode == 401 && retry) {
      await _ensureSpotifyToken(force: true);
      return _spGet(path, params, false);
    }
    if (res.statusCode == 429) throw Exception('Spotify перегружен (429), попробуй позже');
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw Exception(data['error']?['message'] ?? 'Spotify HTTP ${res.statusCode}');
    }
    return data;
  }

  Future<String> validateSpotify(String rawInput) async {
    final raw = rawInput.trim();
    if (raw.isEmpty) throw Exception('Вставь ClientID:ClientSecret или Bearer-токен Spotify');
    final pair = RegExp(r'^([a-f0-9]{32})\s*[:\s/|]+\s*([a-f0-9]{32})$', caseSensitive: false).firstMatch(raw);
    if (pair != null) {
      store.update(() {
        store.spotifyClientId = pair.group(1)!;
        store.spotifyClientSecret = pair.group(2)!;
      });
      await _fetchSpotifyClientToken(pair.group(1)!, pair.group(2)!);
      final sr = await _spGet('/search', {'q': 'a', 'type': 'track', 'limit': '1'});
      if (sr['tracks'] != null) return 'Spotify API';
    } else {
      final clean = raw.replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '').trim();
      store.update(() {
        store.spotifyAccessToken = clean;
        store.spotifyTokenExpiresAt = DateTime.now().millisecondsSinceEpoch + 3300000;
      });
      try {
        final me = await _spGet('/me');
        if (me['id'] != null) return (me['display_name'] ?? me['id']).toString();
      } catch (_) {}
      final sr = await _spGet('/search', {'q': 'a', 'type': 'track', 'limit': '1'});
      if (sr['tracks'] != null) return 'Spotify';
    }
    throw Exception('Не удалось подключить Spotify');
  }

  // --- UNIFIED RICH SEARCH (ALL / YANDEX / SPOTIFY / DEEZER / SOUNDCLOUD / VK) ---

  Future<SearchBundle> searchRich(String query, String source) async {
    final q = query.trim();
    if (q.isEmpty) return const SearchBundle();

    if (source == 'all') {
      final futures = <Future<SearchBundle>>[];
      if (store.yandexToken.trim().isNotEmpty) {
        futures.add(_searchYandex(q).catchError((_) => const SearchBundle()));
      }
      if (store.hasSpotify) {
        futures.add(_searchSpotify(q).catchError((_) => const SearchBundle()));
      }
      futures.add(_searchDeezer(q).catchError((_) => const SearchBundle()));
      futures.add(_searchSoundCloud(q).catchError((_) => const SearchBundle()));
      if (store.vkToken.trim().isNotEmpty) {
        futures.add(_searchVk(q).catchError((_) => const SearchBundle()));
      }
      final buckets = await Future.wait(futures);
      String norm(String a, String b) =>
          '${a.toLowerCase().replaceAll(RegExp(r'[^a-zа-яё0-9]+'), '')}|${b.toLowerCase().replaceAll(RegExp(r'[^a-zа-яё0-9]+'), '')}';

      List<T> interleave<T>(List<List<T>> lists, String Function(T) keyOf, int limit) {
        final seen = <String>{};
        final out = <T>[];
        var maxLen = 0;
        for (final l in lists) {
          if (l.length > maxLen) maxLen = l.length;
        }
        for (var i = 0; i < maxLen && out.length < limit; i++) {
          for (final l in lists) {
            if (i >= l.length) continue;
            final it = l[i];
            final k = keyOf(it);
            if (k.isNotEmpty && seen.contains(k)) continue;
            if (k.isNotEmpty) seen.add(k);
            out.add(it);
            if (out.length >= limit) break;
          }
        }
        return out;
      }

      return SearchBundle(
        tracks: interleave(buckets.map((b) => b.tracks).toList(), (t) => norm(t.artist.split(',').first, t.title), 40),
        artists: interleave(buckets.map((b) => b.artists).toList(), (a) => norm('', a.name), 16),
        albums: interleave(buckets.map((b) => b.albums).toList(), (a) => norm(a.artist, a.title), 16),
        playlists: interleave(buckets.map((b) => b.playlists).toList(), (p) => norm(p.source, p.title), 12),
      );
    }

    switch (source) {
      case 'yandex':
        return _searchYandex(q);
      case 'spotify':
        return _searchSpotify(q);
      case 'deezer':
        return _searchDeezer(q);
      case 'soundcloud':
        return _searchSoundCloud(q);
      case 'vk':
        return _searchVk(q);
      default:
        return _searchDeezer(q);
    }
  }

  Future<List<Track>> search(String query, String source) async {
    final b = await searchRich(query, source);
    return b.tracks;
  }

  Future<SearchBundle> _searchYandex(String q) async {
    final oauth = _cleanYmToken(store.yandexToken);
    if (oauth.isEmpty) throw Exception('Подключи Яндекс Музыку в Настройках → Сервисы');
    final uri = Uri.parse('$_ymBase/search').replace(queryParameters: {'text': q, 'type': 'all', 'page': '0'});
    final res = await http.get(uri, headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 12));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final r = data['result'] as Map<String, dynamic>? ?? {};

    final tracks = (r['tracks']?['results'] as List? ?? []).whereType<Map>().map(_mapYmTrack).toList();
    final artists = (r['artists']?['results'] as List? ?? []).whereType<Map>().take(12).map((a) {
      return ArtistSummary(
        id: (a['id'] ?? '').toString(),
        source: 'yandex',
        name: (a['name'] ?? 'Исполнитель').toString(),
        avatar: _ymCover(a, size: 400),
        followers: (a['likesCount'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final albums = (r['albums']?['results'] as List? ?? []).whereType<Map>().take(12).map((a) {
      final arts = (a['artists'] as List? ?? []).whereType<Map>().map((x) => (x['name'] ?? '').toString()).join(', ');
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'yandex',
        title: (a['title'] ?? 'Альбом').toString(),
        artist: arts.isEmpty ? '—' : arts,
        year: (a['year'] ?? '').toString(),
        cover: _ymCover(a, size: 400),
        trackCount: (a['trackCount'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final playlists = (r['playlists']?['results'] as List? ?? []).whereType<Map>().take(10).map((p) {
      final owner = p['owner'] is Map ? p['owner'] as Map : const {};
      return PlaylistSummary(
        id: (p['kind'] ?? p['id'] ?? '').toString(),
        source: 'yandex',
        title: (p['title'] ?? 'Плейлист').toString(),
        author: (owner['name'] ?? owner['login'] ?? 'Яндекс Музыка').toString(),
        ownerUid: (owner['uid'] ?? p['uid'] ?? '').toString(),
        kind: (p['kind'] ?? p['id'] ?? '').toString(),
        cover: _ymCover(p, size: 400),
        trackCount: (p['trackCount'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return SearchBundle(tracks: tracks, artists: artists, albums: albums, playlists: playlists);
  }

  Future<SearchBundle> _searchSpotify(String q) async {
    final d = await _spGet('/search', {'q': q, 'type': 'track,album,artist,playlist', 'limit': '20'});
    final tracks = (d['tracks']?['items'] as List? ?? []).whereType<Map>().map(_mapSpTrack).whereType<Track>().toList();
    final artists = (d['artists']?['items'] as List? ?? []).whereType<Map>().take(12).map((a) {
      return ArtistSummary(
        id: (a['id'] ?? '').toString(),
        source: 'spotify',
        name: (a['name'] ?? 'Исполнитель').toString(),
        avatar: _pickSpImage(a['images']),
        followers: (a['followers']?['total'] as num?)?.toInt() ?? 0,
        verified: ((a['followers']?['total'] as num?)?.toInt() ?? 0) >= 10000,
      );
    }).toList();
    final albums = (d['albums']?['items'] as List? ?? []).whereType<Map>().take(12).map((a) {
      final arts = (a['artists'] as List? ?? []).whereType<Map>().map((x) => (x['name'] ?? '').toString()).join(', ');
      final rd = (a['release_date'] ?? '').toString();
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'spotify',
        title: (a['name'] ?? 'Альбом').toString(),
        artist: arts.isEmpty ? '—' : arts,
        year: rd.length >= 4 ? rd.substring(0, 4) : '',
        cover: _pickSpImage(a['images']),
        trackCount: (a['total_tracks'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final playlists = (d['playlists']?['items'] as List? ?? []).whereType<Map>().take(10).map((p) {
      return PlaylistSummary(
        id: (p['id'] ?? '').toString(),
        source: 'spotify',
        title: (p['name'] ?? 'Плейлист').toString(),
        author: (p['owner']?['display_name'] ?? 'Spotify').toString(),
        cover: _pickSpImage(p['images']),
        trackCount: (p['tracks']?['total'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return SearchBundle(tracks: tracks, artists: artists, albums: albums, playlists: playlists);
  }

  Future<SearchBundle> _searchDeezer(String q) async {
    final enc = Uri.encodeQueryComponent(q);
    final results = await Future.wait([
      http.get(Uri.parse('$_dzApi/search/track?q=$enc&limit=22')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
      http.get(Uri.parse('$_dzApi/search/artist?q=$enc&limit=10')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
      http.get(Uri.parse('$_dzApi/search/album?q=$enc&limit=10')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
      http.get(Uri.parse('$_dzApi/search/playlist?q=$enc&limit=8')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
    ]);

    List<Map> parseData(http.Response r) {
      if (r.statusCode != 200) return [];
      try {
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        return (j['data'] as List? ?? []).whereType<Map>().toList();
      } catch (_) {
        return [];
      }
    }

    final tracks = parseData(results[0]).map((t) => _mapDzTrack(t)).toList();
    final artists = parseData(results[1]).map((a) {
      return ArtistSummary(
        id: (a['id'] ?? '').toString(),
        source: 'deezer',
        name: (a['name'] ?? 'Исполнитель').toString(),
        avatar: (a['picture_big'] ?? a['picture_medium'])?.toString(),
        followers: (a['nb_fan'] as num?)?.toInt() ?? 0,
        verified: ((a['nb_fan'] as num?)?.toInt() ?? 0) >= 10000,
      );
    }).toList();
    final albums = parseData(results[2]).map((a) {
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'deezer',
        title: (a['title'] ?? 'Альбом').toString(),
        artist: (a['artist']?['name'] ?? '—').toString(),
        cover: (a['cover_big'] ?? a['cover_medium'])?.toString(),
        trackCount: (a['nb_tracks'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final playlists = parseData(results[3]).map((p) {
      return PlaylistSummary(
        id: (p['id'] ?? '').toString(),
        source: 'deezer',
        title: (p['title'] ?? 'Плейлист').toString(),
        author: (p['user']?['name'] ?? 'Deezer').toString(),
        cover: (p['picture_big'] ?? p['picture_medium'])?.toString(),
        trackCount: (p['nb_tracks'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return SearchBundle(tracks: tracks, artists: artists, albums: albums, playlists: playlists);
  }

  Future<SearchBundle> _searchSoundCloud(String q) async {
    final cid = await ensureScClientId();
    final enc = Uri.encodeQueryComponent(q);
    final results = await Future.wait([
      http.get(Uri.parse('$_scApiV2/search/tracks?q=$enc&limit=24&client_id=$cid')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
      http.get(Uri.parse('$_scApiV2/search/users?q=$enc&limit=10&client_id=$cid')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
      http.get(Uri.parse('$_scApiV2/search/playlists?q=$enc&limit=8&client_id=$cid')).timeout(const Duration(seconds: 10)).catchError((_) => http.Response('{}', 500)),
    ]);

    List<Map> parseCol(http.Response r) {
      if (r.statusCode != 200) return [];
      try {
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        return (j['collection'] as List? ?? []).whereType<Map>().toList();
      } catch (_) {
        return [];
      }
    }

    final tracks = parseCol(results[0]).map(_mapScTrack).toList();
    final artists = parseCol(results[1]).map((u) {
      return ArtistSummary(
        id: (u['id'] ?? '').toString(),
        source: 'soundcloud',
        name: (u['username'] ?? u['full_name'] ?? 'Исполнитель').toString(),
        avatar: _scArt(u['avatar_url']?.toString()),
        followers: (u['followers_count'] as num?)?.toInt() ?? 0,
        verified: u['verified'] == true,
      );
    }).toList();
    final playlists = parseCol(results[2]).map((p) {
      return PlaylistSummary(
        id: (p['id'] ?? '').toString(),
        source: 'soundcloud',
        title: (p['title'] ?? 'Плейлист').toString(),
        author: (p['user']?['username'] ?? 'SoundCloud').toString(),
        cover: _scArt(p['artwork_url']?.toString() ?? p['user']?['avatar_url']?.toString()),
        trackCount: (p['track_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return SearchBundle(tracks: tracks, artists: artists, playlists: playlists);
  }

  Future<SearchBundle> _searchVk(String q) async {
    final vk = store.vkToken.trim();
    if (vk.isEmpty) throw Exception('Подключи VK в Настройках → Сервисы');
    final res = await http.post(
      Uri.parse('https://api.vk.com/method/audio.search'),
      headers: {'User-Agent': _vkUa},
      body: {'q': q, 'access_token': vk, 'count': '25', 'auto_complete': '1', 'v': '5.131'},
    ).timeout(const Duration(seconds: 12));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final resp = data['response'];
    final items = resp is List ? resp : (resp is Map ? (resp['items'] as List? ?? []) : []);
    final tracks = items.whereType<Map>().where((t) => (t['url'] ?? '').toString().isNotEmpty).map((t) {
      return Track(
        id: '${t['owner_id'] ?? 0}_${t['id']}',
        source: 'vk',
        title: (t['title'] ?? 'Без названия').toString(),
        artist: (t['artist'] ?? '—').toString(),
        album: t['album']?['title']?.toString(),
        url: t['url'].toString(),
        cover: t['album']?['thumb']?['photo_300']?.toString(),
        durationMs: ((t['duration'] as num?)?.toInt() ?? 0) * 1000,
      );
    }).toList();
    return SearchBundle(tracks: tracks);
  }

  // --- SEARCH BY LYRICS (RU & EN) ---

  Future<SearchBundle> searchByLyrics(String rawQ) async {
    final q = rawQ.trim();
    if (q.isEmpty) return const SearchBundle();
    final oauth = _cleanYmToken(store.yandexToken);
    final ql = q.toLowerCase();

    final responses = await Future.wait([
      http
          .get(Uri.parse('$_ymBase/search').replace(queryParameters: {'text': q, 'type': 'track', 'page': '0'}),
              headers: _ymHeaders(oauth))
          .timeout(const Duration(seconds: 9))
          .catchError((_) => http.Response('{}', 500)),
      http
          .get(Uri.parse('https://lrclib.net/api/search?q=${Uri.encodeQueryComponent(q)}'), headers: {'User-Agent': _webUa})
          .timeout(const Duration(seconds: 8))
          .catchError((_) => http.Response('[]', 500)),
    ]);

    String extractSnippet(String? text) {
      if (text == null || text.isEmpty) return '';
      final lines = text
          .replaceAll(RegExp(r'\[\d{1,2}:\d{2}(?:\.\d{1,3})?\]'), '')
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final words = ql.split(RegExp(r'\s+')).where((w) => w.length >= 3).toList();
      for (final l in lines) {
        if (l.toLowerCase().contains(ql)) return '«${l.length > 72 ? l.substring(0, 72) : l}»';
      }
      if (words.isNotEmpty) {
        for (final l in lines) {
          final low = l.toLowerCase();
          final hits = words.where((w) => low.contains(w)).length;
          if (hits >= (words.length >= 2 ? 2 : 1)) return '«${l.length > 72 ? l.substring(0, 72) : l}»';
        }
      }
      return '';
    }

    final lrcSnippets = <String, String>{};
    final lrcSeeds = <({String artist, String title, String snip})>[];
    if (responses[1].statusCode == 200) {
      try {
        final arr = jsonDecode(utf8.decode(responses[1].bodyBytes));
        if (arr is List) {
          for (final item in arr.whereType<Map>().take(10)) {
            final a = (item['artistName'] ?? '').toString();
            final t = (item['trackName'] ?? '').toString();
            final sn = extractSnippet((item['plainLyrics'] ?? item['syncedLyrics'])?.toString());
            final k = '${a.toLowerCase()}|${t.toLowerCase()}';
            if (sn.isNotEmpty) lrcSnippets[k] = sn;
            if (t.isNotEmpty) lrcSeeds.add((artist: a, title: t, snip: sn));
          }
        }
      } catch (_) {}
    }

    final tracks = <Track>[];
    final seen = <String>{};
    void push(Track tr) {
      final k = '${tr.artist.split(',').first.toLowerCase().trim()}|${tr.title.toLowerCase().trim()}';
      if (seen.contains(k)) return;
      seen.add(k);
      tracks.add(tr);
    }

    if (responses[0].statusCode == 200) {
      try {
        final ymJson = jsonDecode(utf8.decode(responses[0].bodyBytes)) as Map<String, dynamic>;
        final rows = ymJson['result']?['tracks']?['results'] as List? ?? [];
        for (final m in rows.whereType<Map>().take(16)) {
          final tr = _mapYmTrack(m);
          final k = '${tr.artist.split(',').first.toLowerCase().trim()}|${tr.title.toLowerCase().trim()}';
          final sn = lrcSnippets[k] ?? 'По тексту: «${q.length > 52 ? q.substring(0, 52) : q}»';
          push(tr.copyWith(lyricSnippet: sn, unavailable: oauth.isEmpty ? true : tr.unavailable));
        }
      } catch (_) {}
    }

    if (tracks.length < 10 && lrcSeeds.isNotEmpty) {
      final extra = await Future.wait(lrcSeeds.take(5).map((s) async {
        final sq = '${s.artist} ${s.title}'.trim();
        final b = await (oauth.isNotEmpty ? _searchYandex(sq) : _searchSoundCloud(sq))
            .catchError((_) => const SearchBundle());
        if (b.tracks.isNotEmpty) {
          return b.tracks.first.copyWith(lyricSnippet: s.snip.isNotEmpty ? s.snip : 'По тексту: «$q»');
        }
        return null;
      }));
      for (final tr in extra.whereType<Track>()) {
        push(tr);
      }
    }
    return SearchBundle(tracks: tracks);
  }

  // --- ARTIST / ALBUM / PLAYLIST DETAILS ---

  Future<ArtistDetail> getArtistInfo({String id = '', String name = '', String source = ''}) async {
    final src = source.isNotEmpty
        ? Track.normalizeSource(source)
        : (store.yandexToken.trim().isNotEmpty ? 'yandex' : (store.hasSpotify ? 'spotify' : 'deezer'));
    final cleanId = id.trim();

    if (cleanId.isNotEmpty) {
      try {
        if (src == 'yandex' && RegExp(r'^\d+$').hasMatch(cleanId)) return await _getYmArtist(cleanId);
        if (src == 'deezer' && RegExp(r'^\d+$').hasMatch(cleanId)) return await _getDzArtist(cleanId);
        if (src == 'soundcloud' && RegExp(r'^\d+$').hasMatch(cleanId)) return await _getScArtist(cleanId);
        if (src == 'spotify' && cleanId.length == 22 && store.hasSpotify) return await _getSpArtist(cleanId);
      } catch (_) {}
    }

    final cleanName = name.split(RegExp(r',|feat\.|ft\.|&|·', caseSensitive: false)).first.trim();
    if (cleanName.isNotEmpty) {
      final order = <String>[
        if (src == 'spotify' && store.hasSpotify) 'spotify',
        if (src == 'deezer') 'deezer',
        if (src == 'soundcloud') 'soundcloud',
        if (store.yandexToken.trim().isNotEmpty) 'yandex',
        if (store.hasSpotify && src != 'spotify') 'spotify',
        if (src != 'deezer') 'deezer',
        if (src != 'soundcloud') 'soundcloud',
      ];
      for (final s in order) {
        try {
          final b = await searchRich(cleanName, s);
          if (b.artists.isEmpty) continue;
          final best = b.artists.firstWhere(
            (a) => a.name.toLowerCase() == cleanName.toLowerCase(),
            orElse: () => b.artists.first,
          );
          if (s == 'yandex') return await _getYmArtist(best.id);
          if (s == 'deezer') return await _getDzArtist(best.id);
          if (s == 'soundcloud') return await _getScArtist(best.id);
          if (s == 'spotify') return await _getSpArtist(best.id);
        } catch (_) {}
      }
    }

    // Fallback from local likes/recent
    final ql = cleanName.toLowerCase();
    final local = [...store.likes, ...store.recent].where((t) => t.artist.toLowerCase().contains(ql)).toList();
    if (local.isEmpty) throw Exception('Исполнитель не найден');
    return ArtistDetail(
      id: cleanId.isNotEmpty ? cleanId : cleanName,
      source: src,
      name: cleanName.isNotEmpty ? cleanName : name,
      avatar: local.firstWhere((t) => t.cover != null, orElse: () => local.first).cover,
      popular: local,
    );
  }

  Future<ArtistDetail> _getYmArtist(String id) async {
    final oauth = _cleanYmToken(store.yandexToken);
    if (oauth.isEmpty) throw Exception('Нужен токен Яндекса');
    final res = await http
        .get(Uri.parse('$_ymBase/artists/${Uri.encodeComponent(id)}/brief-info'), headers: _ymHeaders(oauth))
        .timeout(const Duration(seconds: 12));
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final r = data['result'] as Map<String, dynamic>? ?? {};
    final art = r['artist'] as Map? ?? {};
    if (art.isEmpty) throw Exception('Артист Яндекса не найден');
    final popular = (r['popularTracks'] as List? ?? []).whereType<Map>().map(_mapYmTrack).toList();
    final albums = (r['albums'] as List? ?? []).whereType<Map>().take(24).map((a) {
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'yandex',
        title: (a['title'] ?? 'Альбом').toString(),
        artist: (art['name'] ?? '—').toString(),
        year: (a['year'] ?? '').toString(),
        cover: _ymCover(a, size: 400),
        trackCount: (a['trackCount'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final related = (r['similarArtists'] as List? ?? []).whereType<Map>().take(14).map((sa) {
      return ArtistSummary(
        id: (sa['id'] ?? '').toString(),
        source: 'yandex',
        name: (sa['name'] ?? 'Исполнитель').toString(),
        avatar: _ymCover(sa, size: 400),
        followers: (sa['likesCount'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final stats = r['stats'] is Map ? r['stats'] as Map : const {};
    return ArtistDetail(
      id: id,
      source: 'yandex',
      name: (art['name'] ?? 'Исполнитель').toString(),
      avatar: _ymCover(art, size: 600),
      verified: true,
      followers: (art['likesCount'] as num?)?.toInt() ?? 0,
      listeners: (stats['lastMonthListeners'] as num?)?.toInt() ?? 0,
      genres: (art['genres'] as List? ?? []).map((g) => g.toString()).take(4).toList(),
      description: (art['description']?['text'] ?? '').toString(),
      popular: popular,
      albums: albums,
      related: related,
    );
  }

  Future<ArtistDetail> _getDzArtist(String id) async {
    final enc = Uri.encodeComponent(id);
    final res = await Future.wait([
      http.get(Uri.parse('$_dzApi/artist/$enc')).timeout(const Duration(seconds: 10)),
      http.get(Uri.parse('$_dzApi/artist/$enc/top?limit=35')).timeout(const Duration(seconds: 10)),
      http.get(Uri.parse('$_dzApi/artist/$enc/albums?limit=24')).timeout(const Duration(seconds: 10)),
      http.get(Uri.parse('$_dzApi/artist/$enc/related?limit=12')).timeout(const Duration(seconds: 10)),
    ]);
    final art = jsonDecode(utf8.decode(res[0].bodyBytes)) as Map<String, dynamic>;
    if (art['id'] == null) throw Exception('Артист Deezer не найден');
    final top = (jsonDecode(utf8.decode(res[1].bodyBytes))['data'] as List? ?? [])
        .whereType<Map>()
        .map((t) => _mapDzTrack(t))
        .toList();
    final albs = (jsonDecode(utf8.decode(res[2].bodyBytes))['data'] as List? ?? []).whereType<Map>().map((a) {
      final rd = (a['release_date'] ?? '').toString();
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'deezer',
        title: (a['title'] ?? 'Альбом').toString(),
        artist: (art['name'] ?? '—').toString(),
        year: rd.length >= 4 ? rd.substring(0, 4) : '',
        cover: (a['cover_big'] ?? a['cover_medium'])?.toString(),
      );
    }).toList();
    final rel = (jsonDecode(utf8.decode(res[3].bodyBytes))['data'] as List? ?? []).whereType<Map>().map((ra) {
      return ArtistSummary(
        id: (ra['id'] ?? '').toString(),
        source: 'deezer',
        name: (ra['name'] ?? 'Исполнитель').toString(),
        avatar: (ra['picture_big'] ?? ra['picture_medium'])?.toString(),
        followers: (ra['nb_fan'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return ArtistDetail(
      id: id,
      source: 'deezer',
      name: (art['name'] ?? 'Исполнитель').toString(),
      avatar: (art['picture_xl'] ?? art['picture_big'] ?? art['picture_medium'])?.toString(),
      verified: ((art['nb_fan'] as num?)?.toInt() ?? 0) >= 10000,
      followers: (art['nb_fan'] as num?)?.toInt() ?? 0,
      popular: top,
      albums: albs,
      related: rel,
    );
  }

  Future<ArtistDetail> _getScArtist(String id) async {
    final cid = await ensureScClientId();
    final enc = Uri.encodeComponent(id);
    final res = await Future.wait([
      http.get(Uri.parse('$_scApiV2/users/$enc?client_id=$cid')).timeout(const Duration(seconds: 10)),
      http.get(Uri.parse('$_scApiV2/users/$enc/toptracks?limit=30&client_id=$cid')).timeout(const Duration(seconds: 10)),
      http.get(Uri.parse('$_scApiV2/users/$enc/albums?limit=16&client_id=$cid')).timeout(const Duration(seconds: 10)),
      http.get(Uri.parse('$_scApiV2/users/$enc/relatedartists?limit=12&client_id=$cid')).timeout(const Duration(seconds: 10)),
    ]);
    final u = jsonDecode(utf8.decode(res[0].bodyBytes)) as Map<String, dynamic>;
    if (u['id'] == null) throw Exception('Артист SoundCloud не найден');
    final popular = (jsonDecode(utf8.decode(res[1].bodyBytes))['collection'] as List? ?? [])
        .whereType<Map>()
        .map(_mapScTrack)
        .toList();
    final albs = (jsonDecode(utf8.decode(res[2].bodyBytes))['collection'] as List? ?? []).whereType<Map>().map((a) {
      final rd = (a['release_date'] ?? a['created_at'] ?? '').toString();
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'soundcloud',
        title: (a['title'] ?? 'Альбом').toString(),
        artist: (u['username'] ?? '—').toString(),
        year: rd.length >= 4 ? rd.substring(0, 4) : '',
        cover: _scArt(a['artwork_url']?.toString() ?? u['avatar_url']?.toString()),
        trackCount: (a['track_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final rel = (jsonDecode(utf8.decode(res[3].bodyBytes))['collection'] as List? ?? []).whereType<Map>().map((ru) {
      return ArtistSummary(
        id: (ru['id'] ?? '').toString(),
        source: 'soundcloud',
        name: (ru['username'] ?? 'Исполнитель').toString(),
        avatar: _scArt(ru['avatar_url']?.toString()),
        followers: (ru['followers_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return ArtistDetail(
      id: id,
      source: 'soundcloud',
      name: (u['username'] ?? u['full_name'] ?? 'Исполнитель').toString(),
      avatar: _scArt(u['avatar_url']?.toString()),
      verified: u['verified'] == true,
      followers: (u['followers_count'] as num?)?.toInt() ?? 0,
      description: (u['description'] ?? '').toString(),
      popular: popular,
      albums: albs,
      related: rel,
    );
  }

  Future<ArtistDetail> _getSpArtist(String id) async {
    final enc = Uri.encodeComponent(id);
    final art = await _spGet('/artists/$enc');
    final top = await _spGet('/artists/$enc/top-tracks', {'market': 'US'}).catchError((_) => <String, dynamic>{});
    final albs = await _spGet('/artists/$enc/albums', {'include_groups': 'album,single', 'limit': '24', 'market': 'US'})
        .catchError((_) => <String, dynamic>{});
    final rel = await _spGet('/artists/$enc/related-artists').catchError((_) => <String, dynamic>{});
    final popular = (top['tracks'] as List? ?? []).whereType<Map>().map(_mapSpTrack).whereType<Track>().toList();
    final albums = (albs['items'] as List? ?? []).whereType<Map>().map((a) {
      final rd = (a['release_date'] ?? '').toString();
      return AlbumSummary(
        id: (a['id'] ?? '').toString(),
        source: 'spotify',
        title: (a['name'] ?? 'Альбом').toString(),
        artist: (art['name'] ?? '—').toString(),
        year: rd.length >= 4 ? rd.substring(0, 4) : '',
        cover: _pickSpImage(a['images']),
        trackCount: (a['total_tracks'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    final related = (rel['artists'] as List? ?? []).whereType<Map>().take(12).map((ra) {
      return ArtistSummary(
        id: (ra['id'] ?? '').toString(),
        source: 'spotify',
        name: (ra['name'] ?? 'Исполнитель').toString(),
        avatar: _pickSpImage(ra['images']),
        followers: (ra['followers']?['total'] as num?)?.toInt() ?? 0,
      );
    }).toList();
    return ArtistDetail(
      id: id,
      source: 'spotify',
      name: (art['name'] ?? 'Исполнитель').toString(),
      avatar: _pickSpImage(art['images']),
      verified: ((art['followers']?['total'] as num?)?.toInt() ?? 0) >= 10000,
      followers: (art['followers']?['total'] as num?)?.toInt() ?? 0,
      genres: (art['genres'] as List? ?? []).map((e) => e.toString()).take(4).toList(),
      popular: popular,
      albums: albums,
      related: related,
    );
  }

  Future<PlaylistModel> getAlbumTracks(String id, String source) async {
    final src = Track.normalizeSource(source);
    if (src == 'yandex') {
      final oauth = _cleanYmToken(store.yandexToken);
      final res = await http
          .get(Uri.parse('$_ymBase/albums/${Uri.encodeComponent(id)}/with-tracks'), headers: _ymHeaders(oauth))
          .timeout(const Duration(seconds: 14));
      final r = (jsonDecode(utf8.decode(res.bodyBytes))['result'] as Map?) ?? {};
      final rows = <Map>[];
      for (final vol in (r['volumes'] as List? ?? [])) {
        if (vol is List) rows.addAll(vol.whereType<Map>());
      }
      return PlaylistModel(
        id: 'alb_ym_$id',
        name: (r['title'] ?? 'Альбом').toString(),
        coverData: _ymCover(r, size: 400) ?? '',
        tracks: rows.map(_mapYmTrack).toList(),
      );
    }
    if (src == 'deezer') {
      final res = await http.get(Uri.parse('$_dzApi/album/${Uri.encodeComponent(id)}')).timeout(const Duration(seconds: 12));
      final al = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final cov = (al['cover_big'] ?? al['cover_medium'])?.toString();
      final tracks = (al['tracks']?['data'] as List? ?? [])
          .whereType<Map>()
          .map((t) => _mapDzTrack(t, fallbackAlbum: al['title']?.toString(), fallbackCover: cov))
          .toList();
      return PlaylistModel(id: 'alb_dz_$id', name: (al['title'] ?? 'Альбом').toString(), coverData: cov ?? '', tracks: tracks);
    }
    if (src == 'spotify') {
      final al = await _spGet('/albums/${Uri.encodeComponent(id)}');
      final cov = _pickSpImage(al['images']);
      final tracks = (al['tracks']?['items'] as List? ?? [])
          .whereType<Map>()
          .map((t) => _mapSpTrack({...t, 'album': {'id': al['id'], 'name': al['name'], 'images': al['images']}}, fallbackCover: cov))
          .whereType<Track>()
          .toList();
      return PlaylistModel(id: 'alb_sp_$id', name: (al['name'] ?? 'Альбом').toString(), coverData: cov ?? '', tracks: tracks);
    }
    return getPlaylistTracks(id, src);
  }

  Future<PlaylistModel> getPlaylistTracks(String id, String source, {String? ownerUid, String? kind}) async {
    final src = Track.normalizeSource(source);
    if (src == 'yandex') {
      final oauth = _cleanYmToken(store.yandexToken);
      final k = (kind != null && kind.isNotEmpty) ? kind : id;
      final urls = <Uri>[
        if (ownerUid != null && ownerUid.isNotEmpty)
          Uri.parse('$_ymBase/users/${Uri.encodeComponent(ownerUid)}/playlists/${Uri.encodeComponent(k)}?rich-tracks=true'),
        Uri.parse('$_ymBase/playlist/${Uri.encodeComponent(k)}?rich-tracks=true'),
      ];
      for (final u in urls) {
        final res = await http.get(u, headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) continue;
        final pl = jsonDecode(utf8.decode(res.bodyBytes))['result'] as Map?;
        if (pl == null) continue;
        final tracks = _mapYmRows(pl['tracks'] as List? ?? []);
        if (tracks.isNotEmpty) {
          final enriched = await _enrichYmCovers(oauth, tracks);
          return PlaylistModel(
            id: 'pl_ym_$k',
            name: (pl['title'] ?? 'Плейлист').toString(),
            coverData: _ymCover(pl, size: 400) ?? enriched.firstWhere((x) => x.cover != null, orElse: () => enriched.first).cover ?? '',
            tracks: enriched,
          );
        }
      }
      throw Exception('Плейлист Яндекса недоступен');
    }
    if (src == 'deezer') {
      final res = await http.get(Uri.parse('$_dzApi/playlist/${Uri.encodeComponent(id)}')).timeout(const Duration(seconds: 12));
      final pl = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final tracks = (pl['tracks']?['data'] as List? ?? []).whereType<Map>().map((t) => _mapDzTrack(t)).toList();
      return PlaylistModel(
        id: 'pl_dz_$id',
        name: (pl['title'] ?? 'Плейлист Deezer').toString(),
        coverData: (pl['picture_big'] ?? pl['picture_medium'] ?? '').toString(),
        tracks: tracks,
      );
    }
    if (src == 'spotify') {
      final pl = await _spGet('/playlists/${Uri.encodeComponent(id)}');
      final tracks = (pl['tracks']?['items'] as List? ?? [])
          .whereType<Map>()
          .map((row) => _mapSpTrack(row['track'] is Map ? row['track'] as Map : null))
          .whereType<Track>()
          .toList();
      return PlaylistModel(
        id: 'pl_sp_$id',
        name: (pl['name'] ?? 'Плейлист Spotify').toString(),
        coverData: _pickSpImage(pl['images']) ?? '',
        tracks: tracks,
      );
    }
    final cid = await ensureScClientId();
    final res = await http
        .get(Uri.parse('$_scApiV2/playlists/${Uri.encodeComponent(id)}?representation=full&client_id=$cid'))
        .timeout(const Duration(seconds: 12));
    final pl = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final tracks = (pl['tracks'] as List? ?? []).whereType<Map>().where((t) => t['title'] != null).map(_mapScTrack).toList();
    return PlaylistModel(
      id: 'pl_sc_$id',
      name: (pl['title'] ?? 'Плейлист SoundCloud').toString(),
      coverData: _scArt(pl['artwork_url']?.toString()) ?? '',
      tracks: tracks,
    );
  }

  // --- UNCENSORED & SPOTIFY CROSS-PLATFORM MATCHER ---

  String _cleanSearchTitle(String raw) {
    return raw
        .replaceAll(RegExp(r'[\(\[]\s*(?:clean|censored|edited|radio\s*edit|explicit|prod\.?[^)\]]*|feat\.?[^)\]]*|ft\.?[^)\]]*)\s*[\)\]]', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+(?:feat\.?|ft\.?|x)\s+.*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<Track?> findAlternativeTrack(Track track, {bool forUncensored = true, bool force = false}) async {
    final key = track.key;
    if (forUncensored && !force) {
      if (store.uncensoredOverrides.containsKey(key)) return store.uncensoredOverrides[key];
      if (_uncensoredCache.containsKey(key)) return _uncensoredCache[key];
    }
    if (!forUncensored && !force && _spotifyBridgeCache.containsKey(key)) {
      return _spotifyBridgeCache[key];
    }

    final mainArtist = track.artist.split(RegExp(r',|&|feat\.|ft\.', caseSensitive: false)).first.trim();
    final cleanTitle = _cleanSearchTitle(track.title);
    final query = '${mainArtist != '—' ? mainArtist : ''} $cleanTitle'.trim();
    if (query.isEmpty) return null;

    final origLow = track.title.toLowerCase();
    const badWords = [
      'clean', 'censored', 'instrumental', 'karaoke', 'cover', 'sped up',
      'speed up', 'slowed', 'nightcore', 'remix', '8d', 'bass boost', 'type beat',
      'live', 'acoustic', 'snippet', 'teaser', 'reverb',
    ];
    final activeBad = badWords.where((w) => !origLow.contains(w)).toList();
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-zа-яё0-9]+'), ' ').trim();
    final wantTitle = norm(cleanTitle);
    final wantArtist = norm(mainArtist);
    final wantDur = track.durationMs ?? 0;

    final jobs = <Future<List<Track>>>[];
    if (!forUncensored && store.yandexToken.trim().isNotEmpty && track.source != 'yandex') {
      jobs.add(_searchYandex(query).then((b) => b.tracks).catchError((_) => <Track>[]));
    }
    if (track.source != 'soundcloud') {
      jobs.add(_searchSoundCloud(query).then((b) => b.tracks).catchError((_) => <Track>[]));
    }
    if (track.source != 'vk' && store.vkToken.trim().isNotEmpty) {
      jobs.add(_searchVk(query).then((b) => b.tracks).catchError((_) => <Track>[]));
    }
    if (track.source != 'deezer') {
      jobs.add(_searchDeezer(query).then((b) => b.tracks).catchError((_) => <Track>[]));
    }
    if (forUncensored && track.source != 'yandex' && store.yandexToken.trim().isNotEmpty) {
      jobs.add(_searchYandex(query).then((b) => b.tracks).catchError((_) => <Track>[]));
    }

    final settled = await Future.wait(jobs);
    Track? best;
    double bestScore = 36;

    for (final list in settled) {
      for (final cand in list.take(10)) {
        if (cand.key == track.key || cand.unavailable) continue;
        if (forUncensored && cand.censored) continue;
        final ct = norm(cand.title);
        final ca = norm(cand.artist);
        final fullLow = '${cand.title} ${cand.artist}'.toLowerCase();
        double sc = 0;
        if (ct == wantTitle) {
          sc += 62;
        } else if (ct.contains(wantTitle) || wantTitle.contains(ct)) {
          sc += 42;
        } else {
          final toks = wantTitle.split(' ').where((w) => w.length >= 2).toList();
          final hits = toks.where((w) => ct.contains(w)).length;
          if (toks.isNotEmpty) sc += (hits / toks.length) * 35;
        }
        if (wantArtist.isNotEmpty) {
          if (ca.contains(wantArtist) || fullLow.contains(wantArtist)) {
            sc += 32;
          } else {
            final aToks = wantArtist.split(' ').where((w) => w.length >= 2).toList();
            final ahits = aToks.where((w) => fullLow.contains(w)).length;
            if (aToks.isNotEmpty) sc += (ahits / aToks.length) * 20;
          }
        }
        final cdur = cand.durationMs ?? 0;
        if (wantDur > 20000 && cdur > 0) {
          final diff = (cdur - wantDur).abs() / 1000.0;
          if (diff <= 6) {
            sc += 28;
          } else if (diff <= 15) {
            sc += 16;
          } else if (diff > 60) {
            sc -= 35;
          }
        }
        if (cdur > 0 && cdur < 45000 && wantDur > 60000) sc -= 50;
        for (final bw in activeBad) {
          if (fullLow.contains(bw)) sc -= 38;
        }
        if (cand.source == 'vk') sc += 16;
        if (cand.source == 'soundcloud') sc += 14;
        if (cand.source == 'yandex') sc += (forUncensored ? -6 : (store.uncensoredFallback && track.explicit ? -4 : 18));
        if (cand.source == 'deezer') sc -= 14;

        if (sc > bestScore) {
          bestScore = sc;
          best = cand;
        }
      }
    }

    if (best != null) {
      if (forUncensored) {
        _uncensoredCache[key] = best;
      } else {
        _spotifyBridgeCache[key] = best;
      }
    }
    return best;
  }

  // --- RESOLVE AUDIO STREAM ---

  Future<({String url, String? switchedFrom})> resolveTrackStream(Track track, {bool skipFallback = false}) async {
    if (!skipFallback && store.uncensoredOverrides.containsKey(track.key)) {
      final ov = store.uncensoredOverrides[track.key]!;
      try {
        final r = await resolveTrackStream(ov, skipFallback: true);
        return (url: r.url, switchedFrom: ov.sourceBadge);
      } catch (_) {}
    }

    final shouldPreempt = !skipFallback &&
        store.uncensoredFallback &&
        (track.unavailable ||
            track.censored ||
            (track.source == 'yandex' && store.uncensoredReplaceExplicit && track.explicit));
    if (shouldPreempt) {
      final alt = await findAlternativeTrack(track, forUncensored: true);
      if (alt != null) {
        try {
          final r = await resolveTrackStream(alt, skipFallback: true);
          return (url: r.url, switchedFrom: alt.sourceBadge);
        } catch (_) {}
      }
    }

    try {
      final u = await _resolveDirect(track);
      return (url: u, switchedFrom: null);
    } catch (e) {
      if (!skipFallback && (store.uncensoredFallback || track.unavailable || track.source == 'spotify')) {
        final alt = await findAlternativeTrack(track, forUncensored: track.source != 'spotify');
        if (alt != null) {
          final r = await resolveTrackStream(alt, skipFallback: true);
          return (url: r.url, switchedFrom: alt.sourceBadge);
        }
      }
      rethrow;
    }
  }

  Future<String> resolveTrackUrl(Track track) async {
    final res = await resolveTrackStream(track);
    return res.url;
  }

  Future<String> _resolveDirect(Track track) async {
    if (track.source == 'spotify') {
      final bridge = await findAlternativeTrack(track, forUncensored: false);
      if (bridge != null) return _resolveDirect(bridge);
      if (track.previewUrl != null && track.previewUrl!.isNotEmpty) return track.previewUrl!;
      throw Exception('Не удалось подобрать аудиопоток для трека Spotify');
    }

    if (track.url != null && track.url!.isNotEmpty && track.source == 'vk') {
      return track.url!;
    }
    if (track.source == 'deezer') {
      if (track.previewUrl != null && track.previewUrl!.isNotEmpty) return track.previewUrl!;
      final r = await http.get(Uri.parse('$_dzApi/track/${Uri.encodeComponent(track.id)}')).timeout(const Duration(seconds: 9));
      final p = jsonDecode(utf8.decode(r.bodyBytes))['preview']?.toString();
      if (p != null && p.isNotEmpty) return p;
      throw Exception('У трека Deezer нет открытого потока');
    }

    if (store.apiMode == 'gateway' && store.hasGateway) {
      final data = await _postGateway('/resolve', {'track': track.toJson(), 'tokens': _gatewayTokens(), 'preferMobile': true});
      final u = data['url']?.toString();
      if (u != null && u.isNotEmpty) return u;
    }

    try {
      if (track.source == 'yandex') {
        final oauth = _cleanYmToken(store.yandexToken);
        if (oauth.isEmpty) throw Exception('Нужен токен Яндекса');
        final infoRes = await http
            .get(Uri.parse('$_ymBase/tracks/${Uri.encodeComponent(track.id)}/download-info'), headers: _ymHeaders(oauth))
            .timeout(const Duration(seconds: 12));
        final info = jsonDecode(utf8.decode(infoRes.bodyBytes)) as Map<String, dynamic>;
        final rows = (info['result'] as List? ?? []).whereType<Map>().toList();
        if (rows.isEmpty) throw Exception('Яндекс: поток недоступен');
        rows.sort((a, b) => ((b['bitrateInKbps'] as num?) ?? 0).compareTo((a['bitrateInKbps'] as num?) ?? 0));
        final mp3 = rows.where((r) => (r['codec'] ?? '').toString().toLowerCase().contains('mp3')).toList();
        final chosen = mp3.isNotEmpty ? mp3.first : rows.first;
        final xmlUrl = chosen['downloadInfoUrl']?.toString();
        if (xmlUrl == null) throw Exception('Яндекс: нет downloadInfoUrl');
        final xmlRes = await http
            .get(Uri.parse(xmlUrl), headers: {'Authorization': 'OAuth $oauth', 'Accept': 'application/xml'})
            .timeout(const Duration(seconds: 12));
        final raw = xmlRes.body;
        final host = RegExp(r'<host>([^<]+)</host>').firstMatch(raw)?.group(1);
        final path = RegExp(r'<path>([^<]+)</path>').firstMatch(raw)?.group(1);
        final ts = RegExp(r'<ts>([^<]+)</ts>').firstMatch(raw)?.group(1);
        final s = RegExp(r'<s>([^<]+)</s>').firstMatch(raw)?.group(1);
        if (host == null || path == null || ts == null || s == null) {
          throw Exception('Яндекс: ошибка разбора XML потока');
        }
        final sign = md5.convert(utf8.encode('XGRlBW9FXlekgbPrRHuSiA${path.substring(1)}$s')).toString();
        return 'https://$host/get-mp3/$sign/$ts$path';
      }

      if (track.source == 'soundcloud') {
        final cid = await ensureScClientId();
        List<dynamic> trans = track.scTranscoding ?? [];
        if (trans.isEmpty) {
          final r = await http.get(Uri.parse('$_scApiV2/tracks/${track.id}?client_id=$cid')).timeout(const Duration(seconds: 12));
          final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          trans = d['media']?['transcodings'] as List? ?? [];
        }
        final prog = trans.cast<Map>().where((x) => x['format']?['protocol'] == 'progressive' && x['snipped'] != true).toList();
        final hls = trans.cast<Map>().where((x) => x['format']?['protocol'] == 'hls' && x['snipped'] != true).toList();
        final picked = prog.isNotEmpty ? prog.first : (hls.isNotEmpty ? hls.first : (trans.isNotEmpty ? trans.first as Map : null));
        if (picked == null) throw Exception('SoundCloud: поток недоступен');
        final streamApi = '${picked['url']}?client_id=$cid';
        final sr = await http.get(Uri.parse(streamApi)).timeout(const Duration(seconds: 12));
        final sd = jsonDecode(utf8.decode(sr.bodyBytes)) as Map<String, dynamic>;
        final u = sd['url']?.toString();
        if (u != null && u.isNotEmpty) return u;
      }

      if (track.url != null && track.url!.isNotEmpty) return track.url!;
      throw Exception('Не удалось получить аудиопоток');
    } catch (e) {
      if (store.apiMode == 'auto' && store.hasGateway) {
        final data = await _postGateway('/resolve', {'track': track.toJson(), 'tokens': _gatewayTokens(), 'preferMobile': true});
        final u = data['url']?.toString();
        if (u != null && u.isNotEmpty) return u;
      }
      rethrow;
    }
  }

  // --- MY WAVE + CHARTS + RELEASES + FOR YOU ---

  void _rememberWaveId(String id) {
    final clean = id.split(':').first;
    if (clean.isEmpty) return;
    _waveSeenIds.remove(clean);
    _waveSeenIds.add(clean);
    if (_waveSeenIds.length > 140) _waveSeenIds.removeAt(0);
  }

  Future<void> waveFeedback(String type, {String? trackId, double? totalPlayedSeconds}) async {
    final oauth = _cleanYmToken(store.yandexToken);
    final sid = store.radioSessionId;
    if (oauth.isEmpty || sid == null || sid.isEmpty) return;
    try {
      final event = <String, dynamic>{
        'type': type,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      };
      if (trackId != null && trackId.isNotEmpty) event['trackId'] = trackId.split(':').first;
      if (totalPlayedSeconds != null && totalPlayedSeconds.isFinite) {
        event['totalPlayedSeconds'] = totalPlayedSeconds.clamp(0, 3600);
      }
      await http
          .post(
            Uri.parse('$_ymBase/rotor/session/${Uri.encodeComponent(sid)}/feedback'),
            headers: _ymRotorHeaders(oauth),
            body: jsonEncode({'event': event, 'from': 'mobile-home-rup_main-radio-default'}),
          )
          .timeout(const Duration(seconds: 7));
    } catch (_) {}
  }

  Future<List<Track>> waveFetch({bool resetSession = false, Set<String> excludeIds = const {}}) async {
    final oauth = _cleanYmToken(store.yandexToken);
    if (oauth.isEmpty) {
      if (store.hasGateway) {
        final data = await _postGateway('/wave', {
          'mood': store.waveMood,
          'diversity': store.waveDiversity,
          'resetSession': resetSession,
          'tokens': _gatewayTokens(),
        });
        return (data['tracks'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      // Graceful fallback: Deezer chart tracks when no Yandex token
      return fetchCharts();
    }

    final moodMap = {'default': 'all', 'calm': 'calm', 'happy': 'fun', 'energetic': 'active', 'sad': 'sad', 'romantic': 'calm'};
    final moodEnergy = moodMap[store.waveMood] ?? 'all';
    final sig = '$moodEnergy|${store.waveDiversity}|${store.waveLanguage}';
    if (resetSession || _waveSettingsSig != sig) {
      _waveQueueIds.clear();
      _waveSettingsSig = sig;
    }

    final excludeSet = <String>{
      ...excludeIds.map((e) => e.split(':').first),
      ..._waveSeenIds.reversed.take(45),
    };

    Future<List<Track>> createSession() async {
      final seeds = <String>[_ymWaveStation];
      if (moodEnergy != 'all') seeds.add('mood:$moodEnergy');
      if (store.waveLanguage == 'russian') seeds.add('language:russian');
      if (store.waveLanguage == 'not-russian') seeds.add('language:not-russian');
      final res = await http
          .post(
            Uri.parse('$_ymBase/rotor/session/new'),
            headers: _ymRotorHeaders(oauth),
            body: jsonEncode({
              'seeds': seeds,
              'includeTracksInResponse': true,
              'includeWaveModel': true,
              'interactive': true,
              'waveSettings': {
                'moodEnergy': moodEnergy,
                'diversity': store.waveDiversity,
                'language': store.waveLanguage,
              },
            }),
          )
          .timeout(const Duration(seconds: 14));
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      _waveQueueIds.clear();
      return _parseRotorBody(data, data['result']?['radioSessionId']?.toString());
    }

    Future<List<Track>> fetchSessionNext(String sid) async {
      final tail = _waveQueueIds.length > 30 ? _waveQueueIds.sublist(_waveQueueIds.length - 30) : List<String>.from(_waveQueueIds);
      final res = await http
          .post(
            Uri.parse('$_ymBase/rotor/session/${Uri.encodeComponent(sid)}/tracks'),
            headers: _ymRotorHeaders(oauth),
            body: jsonEncode({'queue': tail}),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return _parseRotorBody(data, sid);
    }

    List<Track> rawTracks = [];
    if (!resetSession && store.radioSessionId != null && store.radioSessionId!.isNotEmpty) {
      try {
        rawTracks = await fetchSessionNext(store.radioSessionId!);
      } catch (_) {}
    }
    if (rawTracks.isEmpty) {
      rawTracks = await createSession();
    }

    final collected = <Track>[];
    final localSeen = <String>{};
    void acceptBatch(List<Track> batch) {
      for (final t in batch) {
        final cid = t.id.split(':').first;
        if (cid.isEmpty) continue;
        if (!_waveQueueIds.contains(cid)) _waveQueueIds.add(cid);
        if (localSeen.contains(cid) || excludeSet.contains(cid)) continue;
        localSeen.add(cid);
        collected.add(t);
      }
    }

    acceptBatch(rawTracks);
    final sid = store.radioSessionId;
    if (sid != null && sid.isNotEmpty) {
      for (int attempt = 0; attempt < 2 && collected.length < 4; attempt++) {
        try {
          final extra = await fetchSessionNext(sid);
          if (extra.isEmpty) break;
          acceptBatch(extra);
        } catch (_) {
          break;
        }
      }
    }

    final finalTracks = collected.isNotEmpty ? collected : rawTracks;
    for (final t in finalTracks) {
      _rememberWaveId(t.id);
    }
    return _enrichYmCovers(oauth, finalTracks);
  }

  Future<List<Track>> fetchWaveByTrack(Track track) async {
    final oauth = _cleanYmToken(store.yandexToken);
    if (track.source == 'yandex' && oauth.isNotEmpty) {
      try {
        final res = await http
            .post(
              Uri.parse('$_ymBase/rotor/session/new'),
              headers: _ymRotorHeaders(oauth),
              body: jsonEncode({
                'seeds': ['track:${track.id.split(':').first}'],
                'includeTracksInResponse': true,
                'interactive': true,
              }),
            )
            .timeout(const Duration(seconds: 12));
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final seq = (data['result']?['sequence'] as List? ?? []).whereType<Map>().toList();
        final tracks = seq
            .map((row) => row['track'] is Map ? _mapYmTrack(row['track'] as Map) : null)
            .whereType<Track>()
            .where((t) => t.id != track.id)
            .toList();
        if (tracks.isNotEmpty) return _enrichYmCovers(oauth, tracks);
      } catch (_) {}
    }
    final q = track.artist != '—' ? track.artist.split(',').first.trim() : track.title;
    final b = await searchRich(q, track.source == 'spotify' && !store.hasSpotify ? 'deezer' : track.source)
        .catchError((_) => const SearchBundle());
    return b.tracks.where((t) => t.key != track.key).toList();
  }

  Future<List<Track>> fetchCharts() async {
    final oauth = _cleanYmToken(store.yandexToken);
    if (oauth.isNotEmpty) {
      for (final path in ['/landing3/chart', '/chart']) {
        try {
          final res = await http.get(Uri.parse('$_ymBase$path'), headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 10));
          if (res.statusCode != 200) continue;
          final r = jsonDecode(utf8.decode(res.bodyBytes))['result'] as Map?;
          final list = (r?['chart']?['tracks'] ?? r?['tracks'] ?? r?['blocks']?[0]?['entities'] ?? []) as List;
          final out = <Track>[];
          for (var i = 0; i < list.length && out.length < 20; i++) {
            final row = list[i];
            if (row is! Map) continue;
            final t = (row['track'] ?? row['data']?['track'] ?? row) as Map?;
            if (t == null || t['id'] == null) continue;
            final rank = (row['chart']?['position'] ?? row['position'] ?? (out.length + 1)) as num;
            out.add(_mapYmTrack(t, chartRank: rank.toInt()));
          }
          if (out.isNotEmpty) return _enrichYmCovers(oauth, out);
        } catch (_) {}
      }
    }
    // Public Deezer Global Chart fallback (zero-config!)
    try {
      final res = await http.get(Uri.parse('$_dzApi/chart/0/tracks?limit=20')).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final list = (jsonDecode(utf8.decode(res.bodyBytes))['data'] as List? ?? []).whereType<Map>().toList();
        return [
          for (var i = 0; i < list.length; i++) _mapDzTrack(list[i]).copyWith(chartRank: i + 1),
        ];
      }
    } catch (_) {}
    return [];
  }

  Future<List<Track>> fetchForYou() async {
    // Taste-based picks from user's top listened / liked artists
    final counts = <String, int>{};
    for (final t in [...store.likes.take(25), ...store.recent.take(25)]) {
      final a = t.artist.split(RegExp(r',|&|feat\.|ft\.', caseSensitive: false)).first.trim();
      if (a.isEmpty || a == '—') continue;
      counts[a] = (counts[a] ?? 0) + 1;
    }
    final topArtists = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (topArtists.isNotEmpty) {
      final seed = topArtists.first.key;
      final src = store.yandexToken.trim().isNotEmpty ? 'yandex' : 'soundcloud';
      try {
        final b = await searchRich(seed, src);
        final seen = store.recent.take(10).map((t) => t.key).toSet();
        final fresh = b.tracks.where((t) => !seen.contains(t.key)).take(14).toList();
        if (fresh.isNotEmpty) return fresh;
      } catch (_) {}
    }
    if (store.yandexToken.trim().isNotEmpty) {
      try {
        return await waveFetch(resetSession: false);
      } catch (_) {}
    }
    return soundCloudDiscover(limit: 12);
  }

  Future<List<Track>> _enrichYmCovers(String oauth, List<Track> tracks) async {
    final missingIds = tracks
        .where((t) => (t.cover == null || t.cover!.isEmpty) && t.id.isNotEmpty)
        .map((t) => t.id)
        .toList();
    if (missingIds.isEmpty) return tracks;
    try {
      final res = await http
          .post(
            Uri.parse('$_ymBase/tracks'),
            headers: {..._ymHeaders(oauth), 'Content-Type': 'application/x-www-form-urlencoded'},
            body: {'track-ids': missingIds.join(',')},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return tracks;
      final list = jsonDecode(utf8.decode(res.bodyBytes))['result'] as List? ?? [];
      final coverMap = <String, String>{};
      for (final item in list.whereType<Map>()) {
        final id = (item['id'] ?? '').toString().split(':').first;
        final c = _ymCover(item, size: 400);
        if (id.isNotEmpty && c != null) coverMap[id] = c;
      }
      if (coverMap.isEmpty) return tracks;
      return tracks.map((t) => ((t.cover == null || t.cover!.isEmpty) && coverMap.containsKey(t.id)) ? t.copyWith(cover: coverMap[t.id]) : t).toList();
    } catch (_) {
      return tracks;
    }
  }

  List<Track> _parseRotorBody(Map<String, dynamic> data, String? sessionId) {
    final r = data['result'] as Map<String, dynamic>?;
    if (r == null) return [];
    final batchId = r['batchId']?.toString();
    final seq = r['sequence'] as List? ?? [];
    final tracks = <Track>[];
    for (final item in seq.whereType<Map>()) {
      final t = item['track'] as Map?;
      if (t == null) continue;
      tracks.add(_mapYmTrack(t, batchId: batchId, radioSessionId: sessionId ?? r['radioSessionId']?.toString()));
    }
    if (tracks.isNotEmpty) {
      store.setRotorMeta(sessionId ?? r['radioSessionId']?.toString(), tracks.last.id);
    }
    return tracks;
  }

  Future<List<Track>> soundCloudDiscover({String query = 'phonk', int limit = 14}) async {
    try {
      final cid = await ensureScClientId();
      final uri = Uri.parse('$_scApiV2/search/tracks').replace(queryParameters: {'q': query, 'limit': '$limit', 'client_id': cid});
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final col = jsonDecode(utf8.decode(res.bodyBytes))['collection'] as List? ?? [];
      return col.whereType<Map>().map(_mapScTrack).toList();
    } catch (_) {
      return [];
    }
  }

  // --- PLAYLIST IMPORT (YANDEX / YOUTUBE MUSIC / SPOTIFY / DEEZER / SOUNDCLOUD / VK / TEXT) ---

  List<Track> _mapYmRows(List rows) {
    return rows.whereType<Map>().map((row) {
      final t = (row['track'] as Map?) ?? row;
      return _mapYmTrack(t);
    }).where((t) => t.id.isNotEmpty).toList();
  }

  Future<PlaylistModel> importFromTextList(String text, {String name = 'Импорт списком'}) async {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.replaceFirst(RegExp(r'^\s*\d+[.)]\s*'), '').replaceFirst(RegExp(r'^[-•*]\s+'), '').trim())
        .where((l) => l.isNotEmpty)
        .take(50)
        .toList();
    if (lines.isEmpty) throw Exception('Вставь хотя бы один трек (Исполнитель - Название)');
    final hasYm = store.yandexToken.trim().isNotEmpty;
    final matched = <Track>[];
    for (var i = 0; i < lines.length; i += 4) {
      final batch = lines.skip(i).take(4);
      final res = await Future.wait(batch.map((q) async {
        if (hasYm) {
          final b = await _searchYandex(q).catchError((_) => const SearchBundle());
          if (b.tracks.isNotEmpty) return b.tracks.first;
        }
        final sc = await _searchSoundCloud(q).catchError((_) => const SearchBundle());
        if (sc.tracks.isNotEmpty) return sc.tracks.first;
        final dz = await _searchDeezer(q).catchError((_) => const SearchBundle());
        return dz.tracks.isNotEmpty ? dz.tracks.first : null;
      }));
      matched.addAll(res.whereType<Track>());
    }
    if (matched.isEmpty) throw Exception('Не удалось найти треки по списку');
    return PlaylistModel(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      coverData: matched.firstWhere((t) => t.cover != null, orElse: () => matched.first).cover ?? '',
      tracks: matched,
    );
  }

  Future<PlaylistModel> importByLink(String url) async {
    final link = url.trim();
    if (link.isEmpty) throw Exception('Вставь ссылку на плейлист');

    // 1. YouTube / YouTube Music (native WEB_REMIX — works without API keys!)
    final ytM = RegExp(r'(?:music\.youtube\.com|youtube\.com|youtu\.be)/.*[?&]list=([a-zA-Z0-9_-]+)', caseSensitive: false).firstMatch(link);
    if (ytM != null) {
      final listId = ytM.group(1)!;
      final browseId = listId.startsWith('VL') ? listId : 'VL$listId';
      final res = await http.post(
        Uri.parse('https://music.youtube.com/youtubei/v1/browse'),
        headers: {'User-Agent': _webUa, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'context': {
            'client': {'clientName': 'WEB_REMIX', 'clientVersion': '1.20241120.01.00', 'hl': 'en', 'gl': 'US'},
          },
          'browseId': browseId,
        }),
      ).timeout(const Duration(seconds: 16));
      final yd = jsonDecode(utf8.decode(res.bodyBytes));
      var plTitle = 'Плейлист YouTube Music';
      final lines = <String>[];
      void walk(dynamic obj) {
        if (obj is Map) {
          if (obj['musicResponsiveHeaderRenderer']?['title']?['runs'] is List) {
            plTitle = (obj['musicResponsiveHeaderRenderer']['title']['runs'] as List).map((x) => x['text'] ?? '').join();
          }
          if (obj['musicResponsiveListItemRenderer'] is Map) {
            final cols = (obj['musicResponsiveListItemRenderer']['flexColumns'] as List? ?? []);
            final txts = cols.map((c) => ((c['musicResponsiveListItemFlexColumnRenderer']?['text']?['runs'] as List?) ?? [])
                .map((x) => x['text'] ?? '').join().trim()).toList();
            final title = txts.isNotEmpty ? txts[0] : '';
            final artist = txts.length > 1 ? txts[1].split('•').first.trim() : '';
            if (title.isNotEmpty) lines.add(artist.isNotEmpty ? '$artist - $title' : title);
          }
          for (final v in obj.values) {
            walk(v);
          }
        } else if (obj is List) {
          for (final v in obj) {
            walk(v);
          }
        }
      }
      walk(yd);
      if (lines.isEmpty) throw Exception('В плейлисте YouTube Music не найдено треков');
      return importFromTextList(lines.join('\n'), name: plTitle);
    }

    // 2. Spotify playlist / album
    final spM = RegExp(r'open\.spotify\.com/(?:intl-[a-z-]+/)?(playlist|album)/([a-zA-Z0-9]+)', caseSensitive: false).firstMatch(link);
    if (spM != null) {
      final kind = spM.group(1)!.toLowerCase();
      final spId = spM.group(2)!;
      if (store.hasSpotify) {
        return kind == 'album' ? getAlbumTracks(spId, 'spotify') : getPlaylistTracks(spId, 'spotify');
      }
      throw Exception('Подключи Spotify (ClientID:ClientSecret) в Настройках → Сервисы для импорта ссылок Spotify');
    }

    // 3. Deezer playlist / album
    final dzPl = RegExp(r'deezer\.com/(?:[a-z]{2}/)?playlist/(\d+)', caseSensitive: false).firstMatch(link);
    if (dzPl != null) return getPlaylistTracks(dzPl.group(1)!, 'deezer');
    final dzAl = RegExp(r'deezer\.com/(?:[a-z]{2}/)?album/(\d+)', caseSensitive: false).firstMatch(link);
    if (dzAl != null) return getAlbumTracks(dzAl.group(1)!, 'deezer');

    // 4. SoundCloud playlist
    if (link.toLowerCase().contains('soundcloud.com/')) {
      final cid = await ensureScClientId();
      final r = await http
          .get(Uri.parse('$_scApiV2/resolve?url=${Uri.encodeQueryComponent(link)}&client_id=$cid'))
          .timeout(const Duration(seconds: 12));
      final obj = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (obj['kind'] == 'playlist' && obj['id'] != null) {
        return getPlaylistTracks(obj['id'].toString(), 'soundcloud');
      }
    }

    // 5. Yandex playlist / album
    if (link.toLowerCase().contains('yandex') && store.yandexToken.trim().isNotEmpty) {
      final oauth = _cleanYmToken(store.yandexToken);
      final albumM = RegExp(r'/album/(\d+)', caseSensitive: false).firstMatch(link);
      if (albumM != null) return getAlbumTracks(albumM.group(1)!, 'yandex');

      final ymFull = RegExp(r'/users/([^/?#]+)/playlists/([^/?#]+)', caseSensitive: false).firstMatch(link);
      final ymShort = RegExp(r'/playlists/([^/?#]+)', caseSensitive: false).firstMatch(link);
      String? owner = ymFull != null ? Uri.decodeComponent(ymFull.group(1)!) : null;
      final kind = ymFull != null
          ? Uri.decodeComponent(ymFull.group(2)!)
          : (ymShort != null ? Uri.decodeComponent(ymShort.group(1)!) : null);
      if (owner == null && kind != null && !kind.contains('.')) {
        final accRes = await http.get(Uri.parse('$_ymBase/account/status'), headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 10));
        owner = (jsonDecode(utf8.decode(accRes.bodyBytes))['result']?['account']?['uid'] ?? '').toString();
      }
      if (kind != null && kind.isNotEmpty) {
        return getPlaylistTracks(kind, 'yandex', ownerUid: owner, kind: kind);
      }
    }

    // 6. VK playlist
    final vkM = RegExp(r'(?:music\.vk\.com/playlist|vk\.com/music/playlist|audio_playlist)(-?\d+)_(\d+)(?:_([a-zA-Z0-9_-]+))?', caseSensitive: false).firstMatch(link);
    if (vkM != null && store.vkToken.trim().isNotEmpty) {
      final body = <String, String>{
        'owner_id': vkM.group(1)!,
        'album_id': vkM.group(2)!,
        'access_token': store.vkToken.trim(),
        'count': '500',
        'v': '5.131',
        if (vkM.group(3) != null) 'access_key': vkM.group(3)!,
      };
      final res = await http.post(Uri.parse('https://api.vk.com/method/audio.get'), headers: {'User-Agent': _vkUa}, body: body).timeout(const Duration(seconds: 18));
      final resp = jsonDecode(utf8.decode(res.bodyBytes))['response'];
      final items = resp is List ? resp : (resp is Map ? (resp['items'] as List? ?? []) : []);
      final tracks = items.whereType<Map>().where((t) => (t['url'] ?? '').toString().isNotEmpty).map((t) {
        return Track(
          id: '${t['owner_id'] ?? vkM.group(1)}_${t['id']}',
          source: 'vk',
          title: (t['title'] ?? 'Без названия').toString(),
          artist: (t['artist'] ?? '—').toString(),
          url: t['url'].toString(),
          cover: t['album']?['thumb']?['photo_300']?.toString(),
          durationMs: ((t['duration'] as num?)?.toInt() ?? 0) * 1000,
        );
      }).toList();
      if (tracks.isNotEmpty) {
        return PlaylistModel(id: 'pl_${DateTime.now().millisecondsSinceEpoch}', name: 'VK плейлист', tracks: tracks);
      }
    }

    if (store.hasGateway) {
      final data = await _postGateway('/playlist/import', {'url': link, 'tokens': _gatewayTokens()});
      final plMap = (data['playlist'] as Map?) ?? data;
      return PlaylistModel.fromJson(Map<String, dynamic>.from(plMap));
    }

    throw Exception('Не удалось импортировать плейлист. Проверь ссылку и доступ.');
  }

  // --- LYRICS (KARAOKE LRC + PLAIN) ---

  Future<LyricsResult> fetchLyrics(Track track) async {
    if (track.source == 'yandex' && store.yandexToken.trim().isNotEmpty) {
      try {
        final oauth = _cleanYmToken(store.yandexToken);
        final metaRes = await http
            .get(Uri.parse('$_ymBase/tracks/${Uri.encodeComponent(track.id)}/lyrics'), headers: _ymHeaders(oauth))
            .timeout(const Duration(seconds: 8));
        if (metaRes.statusCode == 200) {
          final dlUrl = jsonDecode(utf8.decode(metaRes.bodyBytes))['result']?['downloadUrl']?.toString();
          if (dlUrl != null && dlUrl.isNotEmpty) {
            final lrcRes = await http.get(Uri.parse(dlUrl)).timeout(const Duration(seconds: 8));
            final parsed = _parseLrc(utf8.decode(lrcRes.bodyBytes));
            if (parsed.isNotEmpty) return LyricsResult(ok: true, synced: parsed);
          }
        }
      } catch (_) {}
    }

    try {
      final params = <String, String>{
        'track_name': track.title,
        'artist_name': track.artist.split(',').first.trim(),
        if (track.durationMs != null && track.durationMs! > 0) 'duration': '${(track.durationMs! / 1000).round()}',
      };
      final res = await http.get(Uri.parse('https://lrclib.net/api/get').replace(queryParameters: params)).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final synced = _parseLrc((data['syncedLyrics'] ?? '').toString());
        final plain = (data['plainLyrics'] ?? '').toString().trim();
        if (synced.isNotEmpty || plain.isNotEmpty) return LyricsResult(ok: true, synced: synced, plain: plain);
      }
    } catch (_) {}

    return const LyricsResult();
  }

  List<LyricLine> _parseLrc(String raw) {
    final out = <LyricLine>[];
    final re = RegExp(r'^\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]\s*(.*)$');
    for (final line in raw.split('\n')) {
      final m = re.firstMatch(line.trim());
      if (m == null) continue;
      final min = int.parse(m.group(1)!);
      final sec = int.parse(m.group(2)!);
      final msStr = (m.group(3) ?? '0').padRight(3, '0').substring(0, 3);
      final ms = int.parse(msStr);
      final text = m.group(4)!.replaceAll(RegExp(r'<\d{1,2}:\d{2}(?:\.\d{1,3})?>'), '').trim();
      if (text.isEmpty) continue;
      out.add(LyricLine(timeSec: min * 60 + sec + ms / 1000.0, text: text));
    }
    out.sort((a, b) => a.timeSec.compareTo(b.timeSec));
    return out;
  }
}
