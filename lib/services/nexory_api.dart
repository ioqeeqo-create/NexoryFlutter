import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../models/track.dart';
import 'nexory_store.dart';

class NexoryApi {
  static const _ymBase = 'https://api.music.yandex.net';
  static const _ymWaveStation = 'user:onyourwave';
  static const _vkUa = 'KateMobileAndroid/56 lite-460 (Android 9; 9; SDK 28; HIGH)';
  static const _scApiV2 = 'https://api-v2.soundcloud.com';

  final NexoryStore store;
  NexoryApi(this.store);

  String? _ymCover(Map t, {int size = 300}) {
    var raw = t['coverUri']?.toString();
    if (raw == null || raw.isEmpty) {
      final albums = t['albums'];
      if (albums is List && albums.isNotEmpty && albums.first is Map) {
        raw = (albums.first as Map)['coverUri']?.toString();
      }
    }
    raw ??= t['ogImage']?.toString();
    if (raw == null || raw.trim().isEmpty) return null;
    raw = raw.trim().replaceAll('%%', '${size}x$size');
    if (raw.startsWith('//')) return 'https:$raw';
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) return 'https://$raw';
    return raw.replaceFirst('http://', 'https://');
  }

  String _cleanYmToken(String raw) {
    var t = raw.trim();
    t = t.replaceFirst(RegExp(r'^OAuth\s+', caseSensitive: false), '');
    return t.trim();
  }

  Map<String, String> _ymHeaders(String oauth) => {
        'Authorization': 'OAuth $oauth',
        'X-Yandex-Music-Client': 'YandexMusicAndroid/24023621',
        'Accept': 'application/json',
      };

  Map<String, String> _ymRotorHeaders(String oauth) => {
        ..._ymHeaders(oauth),
        'Content-Type': 'application/json',
      };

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
    if (oauth.isEmpty) throw Exception('Пустой токен');
    final res = await http
        .get(Uri.parse('$_ymBase/account/status'), headers: _ymHeaders(oauth))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw Exception('Токен Яндекса недействителен');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final acc = data['result']?['account'];
    final login = (acc?['login'] ?? data['result']?['login'] ?? 'OK').toString();
    return login;
  }

  Future<String> validateVk(String raw) async {
    final token = raw.trim();
    if (token.isEmpty) throw Exception('Пустой токен');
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

  Future<String> validateSoundCloud(String raw) async {
    final cred = raw.trim();
    if (cred.isEmpty) throw Exception('Пустой Client ID / Token');
    final res = await http
        .get(Uri.parse('$_scApiV2/search/tracks?q=lofi&limit=1&client_id=$cred'))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) return 'Client ID активен';
    throw Exception('SoundCloud отклонил ключ (${res.statusCode})');
  }

  Future<String> discoverSoundCloudClientId() async {
    final page = await http.get(Uri.parse('https://soundcloud.com/discover')).timeout(const Duration(seconds: 12));
    final jsUrls = RegExp(r'https://a-v2\.sndcdn\.com/assets/[^"\s]+\.js')
        .allMatches(page.body)
        .map((m) => m.group(0)!)
        .toList();
    for (final url in jsUrls.reversed.take(6)) {
      final js = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      final match = RegExp(r'client_id\s*[:=]\s*["\x27]([a-zA-Z0-9]{20,40})["\x27]').firstMatch(js.body);
      if (match != null) {
        final cid = match.group(1)!;
        final check = await http
            .get(Uri.parse('$_scApiV2/search/tracks?q=test&limit=1&client_id=$cid'))
            .timeout(const Duration(seconds: 8));
        if (check.statusCode == 200) return cid;
      }
    }
    throw Exception('Не удалось автоматически найти Client ID SoundCloud');
  }

  // --- SEARCH ---

  Future<List<Track>> search(String query, String source) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final mode = store.apiMode;
    if (mode == 'gateway' && store.hasGateway) {
      final data = await _postGateway('/search', {'q': q, 'source': source, 'tokens': _gatewayTokens()});
      return (data['tracks'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    try {
      if (source == 'yandex') {
        final oauth = _cleanYmToken(store.yandexToken);
        if (oauth.isEmpty) throw Exception('Добавь токен Яндекса в настройках');
        final uri = Uri.parse('$_ymBase/search').replace(queryParameters: {'text': q, 'type': 'track', 'page': '0'});
        final res = await http.get(uri, headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 14));
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final rows = data['result']?['tracks']?['results'] as List? ?? [];
        return rows.whereType<Map>().map((t) {
          final artists = (t['artists'] as List? ?? []).map((a) => a['name']?.toString() ?? '').where((s) => s.isNotEmpty).join(', ');
          return Track(
            id: t['id'].toString(),
            source: 'yandex',
            title: (t['title'] ?? 'Без названия').toString(),
            artist: artists.isEmpty ? '—' : artists,
            cover: _ymCover(t, size: 400),
            durationMs: (t['durationMs'] as num?)?.toInt(),
          );
        }).toList();
      } else if (source == 'vk') {
        final vk = store.vkToken.trim();
        if (vk.isEmpty) throw Exception('Добавь токен VK в настройках');
        final res = await http
            .post(
              Uri.parse('https://api.vk.com/method/audio.search'),
              headers: {'User-Agent': _vkUa},
              body: {'q': q, 'access_token': vk, 'count': '25', 'auto_complete': '1', 'v': '5.131'},
            )
            .timeout(const Duration(seconds: 14));
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final resp = data['response'];
        final items = resp is List ? resp : (resp is Map ? (resp['items'] as List? ?? []) : []);
        return items.whereType<Map>().where((t) => (t['url'] ?? '').toString().isNotEmpty).map((t) {
          return Track(
            id: t['id'].toString(),
            source: 'vk',
            title: (t['title'] ?? 'Без названия').toString(),
            artist: (t['artist'] ?? '—').toString(),
            url: t['url'].toString(),
            cover: t['album']?['thumb']?['photo_300']?.toString(),
            durationMs: ((t['duration'] as num?)?.toInt() ?? 0) * 1000,
          );
        }).toList();
      } else if (source == 'soundcloud') {
        final cid = store.scClientId.trim();
        if (cid.isEmpty) throw Exception('Добавь Client ID SoundCloud в настройках');
        final uri = Uri.parse('$_scApiV2/search/tracks').replace(queryParameters: {'q': q, 'limit': '25', 'client_id': cid});
        final res = await http.get(uri).timeout(const Duration(seconds: 14));
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final col = data['collection'] as List? ?? [];
        return col.whereType<Map>().map((t) {
          var art = t['artwork_url']?.toString() ?? t['user']?['avatar_url']?.toString();
          if (art != null) art = art.replaceAll('-large.', '-t500x500.');
          return Track(
            id: t['id'].toString(),
            source: 'soundcloud',
            title: (t['title'] ?? 'Без названия').toString(),
            artist: (t['user']?['username'] ?? '—').toString(),
            cover: art,
            durationMs: (t['duration'] as num?)?.toInt(),
            scTranscoding: t['media']?['transcodings'] as List?,
          );
        }).toList();
      }
    } catch (e) {
      if (mode == 'auto' && store.hasGateway) {
        final data = await _postGateway('/search', {'q': q, 'source': source, 'tokens': _gatewayTokens()});
        return (data['tracks'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      rethrow;
    }
    return [];
  }

  // --- RESOLVE AUDIO STREAM ---

  Future<String> resolveTrackUrl(Track track) async {
    if (track.url != null && track.url!.isNotEmpty && track.source == 'vk') {
      return track.url!;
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
        if (rows.isEmpty) throw Exception('Яндекс: нет потока (нужен Плюс?)');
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
        final cid = store.scClientId.trim();
        if (cid.isEmpty) throw Exception('Нужен Client ID SoundCloud');
        List<dynamic> trans = track.scTranscoding ?? [];
        if (trans.isEmpty) {
          final r = await http.get(Uri.parse('$_scApiV2/tracks/${track.id}?client_id=$cid')).timeout(const Duration(seconds: 12));
          final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          trans = d['media']?['transcodings'] as List? ?? [];
        }
        final prog = trans.cast<Map>().where((x) => x['format']?['protocol'] == 'progressive').toList();
        final hls = trans.cast<Map>().where((x) => x['format']?['protocol'] == 'hls').toList();
        final picked = prog.isNotEmpty ? prog.first : (hls.isNotEmpty ? hls.first : null);
        if (picked == null) throw Exception('SoundCloud: поток недоступен');
        final streamApi = '${picked['url']}?client_id=$cid';
        final sr = await http.get(Uri.parse(streamApi)).timeout(const Duration(seconds: 12));
        final sd = jsonDecode(utf8.decode(sr.bodyBytes)) as Map<String, dynamic>;
        final u = sd['url']?.toString();
        if (u != null && u.isNotEmpty) return u;
      }

      if (track.url != null && track.url!.isNotEmpty) return track.url!;
    } catch (e) {
      if (store.hasGateway) {
        final data = await _postGateway('/resolve', {'track': track.toJson(), 'tokens': _gatewayTokens(), 'preferMobile': true});
        final u = data['url']?.toString();
        if (u != null && u.isNotEmpty) return u;
      }
      rethrow;
    }
    throw Exception('Не удалось получить поток трека');
  }

  // --- YANDEX MY WAVE ---

  String _mapMoodEnergy(String mode) {
    switch (mode) {
      case 'sad':
        return 'sad';
      case 'happy':
      case 'romantic':
        return 'fun';
      case 'energetic':
        return 'active';
      case 'calm':
        return 'calm';
      default:
        return 'all';
    }
  }

  final List<String> _waveQueueIds = [];
  final List<String> _waveSeenOrder = [];
  String? _waveBatchId;
  String _waveSettingsSig = '';

  void _rememberWaveId(String id) {
    final clean = id.split(':').first.trim();
    if (clean.isEmpty) return;
    if (!_waveQueueIds.contains(clean)) {
      _waveQueueIds.add(clean);
      if (_waveQueueIds.length > 60) {
        _waveQueueIds.removeRange(0, _waveQueueIds.length - 60);
      }
    }
    _waveSeenOrder.remove(clean);
    _waveSeenOrder.add(clean);
    if (_waveSeenOrder.length > 160) {
      _waveSeenOrder.removeRange(0, _waveSeenOrder.length - 160);
    }
  }

  Future<void> waveFeedback(String type, {String? trackId, double totalPlayedSeconds = 0}) async {
    final sid = store.radioSessionId;
    if (sid == null || sid.isEmpty) return;
    final oauth = _cleanYmToken(store.yandexToken);
    if (oauth.isEmpty) return;
    try {
      final event = <String, dynamic>{
        'type': type,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      };
      if (trackId != null && trackId.isNotEmpty) {
        event['trackId'] = trackId.split(':').first;
      }
      if (totalPlayedSeconds > 0) {
        event['totalPlayedSeconds'] = double.parse(totalPlayedSeconds.toStringAsFixed(1));
      }
      final payload = <String, dynamic>{
        'event': event,
        if (_waveBatchId != null && _waveBatchId!.isNotEmpty) 'batchId': _waveBatchId,
      };
      await http
          .post(
            Uri.parse('$_ymBase/rotor/session/${Uri.encodeComponent(sid)}/feedback'),
            headers: _ymRotorHeaders(oauth),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  Future<List<Track>> waveFetch({bool resetSession = false, Set<String> excludeIds = const {}}) async {
    final oauth = _cleanYmToken(store.yandexToken);
    if (oauth.isEmpty) throw Exception('Нужен токен Яндекса в настройках');

    final mode = store.waveMood;
    final div = store.waveDiversity;
    final sig = '$mode|$div';
    final effectiveReset = resetSession || (_waveSettingsSig.isNotEmpty && _waveSettingsSig != sig);

    final excludeSet = <String>{
      ..._waveSeenOrder,
      ...excludeIds.map((e) => e.split(':').first),
    };

    Future<List<Track>> fetchSessionNext(String sid) async {
      final tail = _waveQueueIds.length > 30
          ? _waveQueueIds.sublist(_waveQueueIds.length - 30)
          : List<String>.from(_waveQueueIds);
      final res = await http
          .post(
            Uri.parse('$_ymBase/rotor/session/${Uri.encodeComponent(sid)}/tracks'),
            headers: _ymRotorHeaders(oauth),
            body: jsonEncode({'queue': tail}),
          )
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final b = data['result']?['batchId']?.toString();
      if (b != null && b.isNotEmpty) _waveBatchId = b;
      return _parseRotorBody(data, sid);
    }

    Future<List<Track>> createNewSession() async {
      final moodEnergy = _mapMoodEnergy(mode);
      final seeds = moodEnergy == 'all' ? [_ymWaveStation] : [_ymWaveStation, 'mood:$moodEnergy'];
      final body = <String, dynamic>{
        'seeds': seeds,
        'includeTracksInResponse': true,
        'includeWaveModel': true,
        'interactive': true,
        if (moodEnergy != 'all' || div != 'default')
          'waveSettings': {
            'moodEnergy': moodEnergy,
            'diversity': div == 'default' ? 'default' : div,
            'language': 'any',
          },
      };
      final res = await http
          .post(Uri.parse('$_ymBase/rotor/session/new'), headers: _ymRotorHeaders(oauth), body: jsonEncode(body))
          .timeout(const Duration(seconds: 24));
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final sid = data['result']?['radioSessionId']?.toString();
      _waveBatchId = data['result']?['batchId']?.toString();
      _waveSettingsSig = sig;
      _waveQueueIds.clear();
      return _parseRotorBody(data, sid);
    }

    List<Track> rawTracks = [];
    if (!effectiveReset && (store.radioSessionId ?? '').isNotEmpty) {
      try {
        rawTracks = await fetchSessionNext(store.radioSessionId!);
      } catch (_) {}
    }

    if (rawTracks.isEmpty) {
      try {
        rawTracks = await createNewSession();
      } catch (_) {}
    }

    if (rawTracks.isEmpty) {
      final res = await http
          .get(Uri.parse('$_ymBase/rotor/station/$_ymWaveStation/tracks'), headers: _ymHeaders(oauth))
          .timeout(const Duration(seconds: 24));
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      rawTracks = _parseRotorStationTracks(data);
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

    // Pull up to 2 extra batches from the same session if Yandex returned mostly duplicates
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

    final finalTracks = collected.isNotEmpty
        ? collected
        : rawTracks.fold<List<Track>>([], (acc, t) {
            if (!acc.any((x) => x.id == t.id)) acc.add(t);
            return acc;
          });
    for (final t in finalTracks) {
      _rememberWaveId(t.id);
    }
    return _enrichYmCovers(oauth, finalTracks);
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
            headers: {
              ..._ymHeaders(oauth),
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {'track-ids': missingIds.join(',')},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return tracks;
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final list = data['result'] as List? ?? [];
      final coverMap = <String, String>{};
      for (final item in list) {
        if (item is! Map) continue;
        final id = (item['id'] ?? '').toString().split(':').first;
        final c = _ymCover(item, size: 300);
        if (id.isNotEmpty && c != null) coverMap[id] = c;
      }
      if (coverMap.isEmpty) return tracks;
      return tracks.map((t) {
        if ((t.cover == null || t.cover!.isEmpty) && coverMap.containsKey(t.id)) {
          return t.copyWith(cover: coverMap[t.id]);
        }
        return t;
      }).toList();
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
    for (final item in seq) {
      if (item is! Map) continue;
      final t = item['track'] as Map?;
      if (t == null) continue;
      final artists = (t['artists'] as List? ?? []).map((a) => a['name']?.toString() ?? '').where((s) => s.isNotEmpty).join(', ');
      tracks.add(Track(
        id: t['id'].toString().split(':').first,
        source: 'yandex',
        title: (t['title'] ?? 'Без названия').toString(),
        artist: artists.isEmpty ? '—' : artists,
        cover: _ymCover(t, size: 300),
        durationMs: (t['durationMs'] as num?)?.toInt(),
        batchId: batchId,
        radioSessionId: sessionId ?? r['radioSessionId']?.toString(),
      ));
    }
    if (tracks.isNotEmpty) {
      store.setRotorMeta(sessionId ?? r['radioSessionId']?.toString(), tracks.last.id);
    }
    return tracks;
  }

  List<Track> _parseRotorStationTracks(Map<String, dynamic> data) {
    final r = data['result'] as Map<String, dynamic>?;
    if (r == null) return [];
    final batchId = r['batchId']?.toString();
    final seq = r['sequence'] as List? ?? [];
    return seq.whereType<Map>().map((item) {
      final t = item['track'] as Map? ?? {};
      final artists = (t['artists'] as List? ?? []).map((a) => a['name']?.toString() ?? '').where((s) => s.isNotEmpty).join(', ');
      return Track(
        id: (t['id'] ?? '').toString().split(':').first,
        source: 'yandex',
        title: (t['title'] ?? 'Без названия').toString(),
        artist: artists.isEmpty ? '—' : artists,
        cover: _ymCover(t, size: 300),
        durationMs: (t['durationMs'] as num?)?.toInt(),
        batchId: batchId,
      );
    }).where((t) => t.id.isNotEmpty).toList();
  }

  // --- SOUNDCLOUD DISCOVER ---

  Future<List<Track>> soundCloudDiscover({String query = 'phonk', int limit = 16}) async {
    final cid = store.scClientId.trim();
    if (cid.isEmpty) return [];
    try {
      final uri = Uri.parse('$_scApiV2/search/tracks').replace(queryParameters: {'q': query, 'limit': '$limit', 'client_id': cid});
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final col = data['collection'] as List? ?? [];
      return col.whereType<Map>().map((t) {
        var art = t['artwork_url']?.toString() ?? t['user']?['avatar_url']?.toString();
        if (art != null) art = art.replaceAll('-large.', '-t500x500.');
        return Track(
          id: t['id'].toString(),
          source: 'soundcloud',
          title: (t['title'] ?? 'Без названия').toString(),
          artist: (t['user']?['username'] ?? '—').toString(),
          cover: art,
          durationMs: (t['duration'] as num?)?.toInt(),
          scTranscoding: t['media']?['transcodings'] as List?,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // --- PLAYLIST IMPORT ---

  List<Track> _mapYmRows(List rows) {
    return rows.whereType<Map>().map((row) {
      final t = (row['track'] as Map?) ?? row;
      final artists = (t['artists'] as List? ?? [])
          .map((a) => a['name']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
      return Track(
        id: (t['id'] ?? row['id'] ?? '').toString().split(':').first,
        source: 'yandex',
        title: (t['title'] ?? 'Трек').toString(),
        artist: artists.isEmpty ? '—' : artists,
        cover: _ymCover(t, size: 300),
        durationMs: (t['durationMs'] as num?)?.toInt(),
      );
    }).where((t) => t.id.isNotEmpty).toList();
  }

  Future<PlaylistModel> importByLink(String url) async {
    final link = url.trim();
    if (link.isEmpty) throw Exception('Вставь ссылку на плейлист');

    // 1. Yandex direct import (full URL, short /playlists/<uuid>, or /album/<id>)
    if (link.contains('yandex') && store.yandexToken.trim().isNotEmpty) {
      final oauth = _cleanYmToken(store.yandexToken);

      final albumM = RegExp(r'/album/(\d+)', caseSensitive: false).firstMatch(link);
      if (albumM != null) {
        final aid = albumM.group(1)!;
        final res = await http
            .get(Uri.parse('$_ymBase/albums/$aid/with-tracks'), headers: _ymHeaders(oauth))
            .timeout(const Duration(seconds: 20));
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final r = data['result'] as Map<String, dynamic>? ?? {};
        final vols = r['volumes'] as List? ?? [];
        final allRows = <dynamic>[];
        for (final v in vols) {
          if (v is List) allRows.addAll(v);
        }
        final tracks = _mapYmRows(allRows);
        if (tracks.isNotEmpty) {
          return PlaylistModel(
            id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
            name: (r['title'] ?? 'Альбом Яндекса').toString(),
            tracks: tracks,
          );
        }
      }

      String? owner;
      String? kind;
      final ymFull = RegExp(r'/users/([^/?#]+)/playlists/([^/?#]+)', caseSensitive: false).firstMatch(link);
      final ymShort = RegExp(r'/playlists/([^/?#]+)', caseSensitive: false).firstMatch(link);
      if (ymFull != null) {
        owner = Uri.decodeComponent(ymFull.group(1)!);
        kind = Uri.decodeComponent(ymFull.group(2)!);
      } else if (ymShort != null) {
        kind = Uri.decodeComponent(ymShort.group(1)!);
        // Resolve current user UID
        final accRes = await http.get(Uri.parse('$_ymBase/account/status'), headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 12));
        final accData = jsonDecode(utf8.decode(accRes.bodyBytes)) as Map<String, dynamic>;
        owner = (accData['result']?['account']?['uid'] ?? '').toString();
      }

      if (kind != null && kind.isNotEmpty) {
        // Try /playlist/{uuid} first for UUID-like links, then /users/{owner}/playlists/{kind}
        final candidates = <Uri>[
          if (ymFull == null) Uri.parse('$_ymBase/playlist/${Uri.encodeComponent(kind)}?rich-tracks=true'),
          if (owner != null && owner.isNotEmpty)
            Uri.parse('$_ymBase/users/${Uri.encodeComponent(owner)}/playlists/${Uri.encodeComponent(kind)}?rich-tracks=true'),
        ];
        for (final u in candidates) {
          try {
            final res = await http.get(u, headers: _ymHeaders(oauth)).timeout(const Duration(seconds: 18));
            if (res.statusCode != 200) continue;
            final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
            final pl = data['result'] as Map<String, dynamic>?;
            if (pl == null) continue;
            final tracks = _mapYmRows(pl['tracks'] as List? ?? []);
            if (tracks.isNotEmpty) {
              return PlaylistModel(
                id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
                name: (pl['title'] ?? 'Плейлист Яндекса').toString(),
                tracks: tracks,
              );
            }
          } catch (_) {}
        }
      }
    }

    // 2. VK direct import
    final vkM = RegExp(r'(?:music\.vk\.com/playlist|vk\.com/music/playlist|audio_playlist)(-?\d+)_(\d+)(?:_([a-zA-Z0-9_-]+))?', caseSensitive: false).firstMatch(link);
    if (vkM != null && store.vkToken.trim().isNotEmpty) {
      final ownerId = vkM.group(1)!;
      final albumId = vkM.group(2)!;
      final accessKey = vkM.group(3);
      final body = <String, String>{
        'owner_id': ownerId,
        'album_id': albumId,
        'access_token': store.vkToken.trim(),
        'count': '500',
        'v': '5.131',
      };
      if (accessKey != null && accessKey.isNotEmpty) body['access_key'] = accessKey;
      final res = await http
          .post(Uri.parse('https://api.vk.com/method/audio.get'), headers: {'User-Agent': _vkUa}, body: body)
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final resp = data['response'];
      final items = resp is List ? resp : (resp is Map ? (resp['items'] as List? ?? []) : []);
      final tracks = items.whereType<Map>().where((t) => (t['url'] ?? '').toString().isNotEmpty).map((t) {
        return Track(
          id: '${t['owner_id'] ?? ownerId}_${t['id']}',
          source: 'vk',
          title: (t['title'] ?? 'Без названия').toString(),
          artist: (t['artist'] ?? '—').toString(),
          url: t['url'].toString(),
          cover: t['album']?['thumb']?['photo_300']?.toString(),
          durationMs: ((t['duration'] as num?)?.toInt() ?? 0) * 1000,
        );
      }).toList();
      if (tracks.isNotEmpty) {
        return PlaylistModel(
          id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
          name: 'VK плейлист',
          tracks: tracks,
        );
      }
    }

    // 3. Gateway fallback
    if (store.hasGateway) {
      final data = await _postGateway('/playlist/import', {'url': link, 'tokens': _gatewayTokens()});
      final plMap = (data['playlist'] as Map?) ?? data;
      return PlaylistModel.fromJson(Map<String, dynamic>.from(plMap));
    }

    throw Exception('Не удалось импортировать. Проверь токен Яндекса/VK или настройки Gateway');
  }

  // --- LYRICS (KARAOKE LRC + PLAIN) ---

  Future<LyricsResult> fetchLyrics(Track track) async {
    // 1. Yandex lyrics if yandex track
    if (track.source == 'yandex' && store.yandexToken.trim().isNotEmpty) {
      try {
        final oauth = _cleanYmToken(store.yandexToken);
        final metaRes = await http
            .get(Uri.parse('$_ymBase/tracks/${Uri.encodeComponent(track.id)}/lyrics'), headers: _ymHeaders(oauth))
            .timeout(const Duration(seconds: 8));
        if (metaRes.statusCode == 200) {
          final meta = jsonDecode(utf8.decode(metaRes.bodyBytes)) as Map<String, dynamic>;
          final dlUrl = meta['result']?['downloadUrl']?.toString();
          if (dlUrl != null && dlUrl.isNotEmpty) {
            final lrcRes = await http.get(Uri.parse(dlUrl)).timeout(const Duration(seconds: 8));
            final parsed = _parseLrc(utf8.decode(lrcRes.bodyBytes));
            if (parsed.isNotEmpty) return LyricsResult(ok: true, synced: parsed);
          }
        }
      } catch (_) {}
    }

    // 2. LRCLIB
    try {
      final dur = track.durationMs != null ? '&duration=${(track.durationMs! / 1000).round()}' : '';
      final uri = Uri.parse(
        'https://lrclib.net/api/get?track_name=${Uri.encodeComponent(track.title)}&artist_name=${Uri.encodeComponent(track.artist)}$dur',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final syncedRaw = data['syncedLyrics']?.toString() ?? '';
        final plainRaw = data['plainLyrics']?.toString() ?? '';
        final parsed = _parseLrc(syncedRaw);
        if (parsed.isNotEmpty || plainRaw.isNotEmpty) {
          return LyricsResult(ok: true, synced: parsed, plain: plainRaw);
        }
      }
    } catch (_) {}

    // 3. Lyrics.ovh fallback
    try {
      final uri = Uri.parse(
        'https://api.lyrics.ovh/v1/${Uri.encodeComponent(track.artist)}/${Uri.encodeComponent(track.title)}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final plain = data['lyrics']?.toString() ?? '';
        if (plain.isNotEmpty) return LyricsResult(ok: true, plain: plain);
      }
    } catch (_) {}

    return const LyricsResult(ok: false);
  }

  List<LyricLine> _parseLrc(String text) {
    final out = <LyricLine>[];
    final rx = RegExp(r'^\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]\s*(.*)$');
    for (final line in text.split('\n')) {
      final m = rx.firstMatch(line.trim());
      if (m == null) continue;
      final min = int.tryParse(m.group(1)!) ?? 0;
      final sec = int.tryParse(m.group(2)!) ?? 0;
      final msStr = (m.group(3) ?? '0').padRight(3, '0').substring(0, 3);
      final ms = int.tryParse(msStr) ?? 0;
      final txt = m.group(4)?.trim() ?? '';
      if (txt.isEmpty) continue;
      out.add(LyricLine(timeSec: min * 60 + sec + ms / 1000.0, text: txt));
    }
    out.sort((a, b) => a.timeSec.compareTo(b.timeSec));
    return out;
  }
}
