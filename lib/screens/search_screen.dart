import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/solar_icon.dart';
import '../widgets/track_sheets.dart';

class SearchScreen extends StatefulWidget {
  final ValueChanged<Track> onAddTrackToPlaylist;
  const SearchScreen({super.key, required this.onAddTrackToPlaylist});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  String _source = 'all'; // all | yandex | spotify | deezer | soundcloud | vk
  String _type = 'all'; // all | tracks | artists | albums | playlists | lyrics
  SearchBundle _bundle = const SearchBundle();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onTextChanged(String val) {
    setState(() {});
    _debounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() {
        _bundle = const SearchBundle();
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () => _doSearch(saveHistory: false));
  }

  Future<void> _doSearch({bool saveHistory = true}) async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    if (saveHistory) {
      FocusScope.of(context).unfocus();
      context.read<NexoryStore>().addSearchQuery(q);
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<NexoryApi>();
      final res = _type == 'lyrics'
          ? await api.searchByLyrics(q)
          : await api.searchRich(q, _source);
      if (mounted) setState(() => _bundle = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;
    final hasQuery = _ctrl.text.trim().isNotEmpty;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Поиск', style: store.headingStyle(26)),
                const SizedBox(height: 10),
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: fg.withValues(alpha: 0.08)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      SolarIcon('magnifer-linear', size: 20, color: muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          style: TextStyle(color: fg, fontSize: 15),
                          textInputAction: TextInputAction.search,
                          onChanged: _onTextChanged,
                          onSubmitted: (_) => _doSearch(saveHistory: true),
                          decoration: InputDecoration(
                            hintText: _type == 'lyrics' ? 'Введи строчку из песни...' : 'Что включить?',
                            hintStyle: TextStyle(color: muted),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      if (hasQuery)
                        IconButton(
                          onPressed: () {
                            _ctrl.clear();
                            setState(() {
                              _bundle = const SearchBundle();
                              _error = null;
                            });
                          },
                          icon: Icon(Icons.close_rounded, color: muted, size: 20),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Platform Switcher (All / Yandex / Spotify / Deezer / SoundCloud / VK)
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _sourceChip('all', 'Все', null, fg, card),
                      const SizedBox(width: 7),
                      _sourceChip('yandex', 'Яндекс', 'assets/images/source-yandex-music.png', fg, card),
                      const SizedBox(width: 7),
                      _sourceChip('spotify', 'Spotify', 'assets/images/source-spotify.svg', fg, card),
                      const SizedBox(width: 7),
                      _sourceChip('deezer', 'Deezer', 'assets/images/source-deezer.svg', fg, card),
                      const SizedBox(width: 7),
                      _sourceChip('soundcloud', 'SoundCloud', 'assets/images/source-soundcloud.png', fg, card),
                      const SizedBox(width: 7),
                      _sourceChip('vk', 'VK', 'assets/images/source-vk.png', fg, card),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Result Type Pills (All / Tracks / Artists / Albums / Playlists / Lyrics)
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _typePill('all', 'Все', fg, muted, card),
                      const SizedBox(width: 6),
                      _typePill('tracks', 'Треки', fg, muted, card),
                      const SizedBox(width: 6),
                      _typePill('artists', 'Исполнители', fg, muted, card),
                      const SizedBox(width: 6),
                      _typePill('albums', 'Альбомы', fg, muted, card),
                      const SizedBox(width: 6),
                      _typePill('playlists', 'Плейлисты', fg, muted, card),
                      const SizedBox(width: 6),
                      _typePill('lyrics', 'По тексту', fg, muted, card),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center),
                        ),
                      )
                    : !hasQuery
                        ? _buildHistoryEmpty(store, fg, muted, card)
                        : _bundle.isEmpty
                            ? Center(child: Text('Ничего не найдено', style: TextStyle(color: muted, fontSize: 15)))
                            : _buildResults(context, player, fg, muted, card),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryEmpty(NexoryStore store, Color fg, Color muted, Color card) {
    if (store.searchHistory.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SolarIcon('magnifer-linear', size: 46, color: muted.withValues(alpha: 0.45)),
              const SizedBox(height: 12),
              Text('Найди любимую музыку', style: store.headingStyle(17)),
              const SizedBox(height: 6),
              Text(
                'Ищи сразу по всем площадкам или переключись на «По тексту», чтобы найти песню по строчке',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 13, height: 1.45),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 175),
      children: [
        Row(
          children: [
            Text('Недавние запросы', style: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w600)),
            const Spacer(),
            TextButton(
              onPressed: store.clearSearchHistory,
              child: Text('Очистить', style: TextStyle(color: muted, fontSize: 12.5)),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: store.searchHistory.map((h) {
            return GestureDetector(
              onTap: () {
                _ctrl.text = h;
                _doSearch(saveHistory: true);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: fg.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded, size: 15, color: muted),
                    const SizedBox(width: 6),
                    Text(h, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context, NexoryPlayer player, Color fg, Color muted, Color card) {
    final store = context.read<NexoryStore>();
    final showArtists = (_type == 'all' || _type == 'artists') && _bundle.artists.isNotEmpty;
    final showTracks = (_type == 'all' || _type == 'tracks' || _type == 'lyrics') && _bundle.tracks.isNotEmpty;
    final showAlbums = (_type == 'all' || _type == 'albums') && _bundle.albums.isNotEmpty;
    final showPlaylists = (_type == 'all' || _type == 'playlists') && _bundle.playlists.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 178),
      children: [
        if (showArtists) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('Исполнители', style: store.headingStyle(16)),
          ),
          SizedBox(
            height: 146,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _bundle.artists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) {
                final a = _bundle.artists[i];
                return GestureDetector(
                  onTap: () => openArtistPage(context, id: a.id, name: a.name, source: a.source, avatar: a.avatar),
                  child: SizedBox(
                    width: 98,
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            ClipOval(
                              child: NexoryCover(url: a.avatar, width: 92, height: 92, borderRadius: BorderRadius.circular(999)),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Track(id: '', source: a.source, title: '', artist: '').sourceColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: store.bgColor, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],

        if (showTracks) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(_type == 'lyrics' ? 'Совпадения по тексту' : 'Треки', style: store.headingStyle(16)),
          ),
          ...List.generate(_bundle.tracks.length, (i) {
            final tr = _bundle.tracks[i];
            final active = player.currentTrack?.key == tr.key;
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              leading: NexoryCover(url: tr.cover, width: 48, height: 48, borderRadius: BorderRadius.circular(11)),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      tr.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? const Color(0xFF1ED760) : fg,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                  if (tr.explicit)
                    Container(
                      margin: const EdgeInsets.only(left: 5),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(color: fg.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(4)),
                      child: Text('E', style: TextStyle(color: muted, fontSize: 9.5, fontWeight: FontWeight.w800)),
                    ),
                  if (tr.censored || tr.unavailable)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(color: Colors.orangeAccent.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(4)),
                      child: const Text('!', style: TextStyle(color: Colors.orangeAccent, fontSize: 9.5, fontWeight: FontWeight.w800)),
                    ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          tr.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: tr.sourceColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tr.sourceBadge,
                          style: TextStyle(color: tr.sourceColor, fontSize: 9.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (tr.lyricSnippet != null && tr.lyricSnippet!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        tr.lyricSnippet!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 11.5, fontStyle: FontStyle.italic),
                      ),
                    ),
                ],
              ),
              trailing: IconButton(
                icon: Icon(Icons.more_horiz_rounded, color: muted),
                onPressed: () => showTrackContextMenu(context, tr),
              ),
              onTap: () => player.playQueue(_bundle.tracks, startIndex: i, contextLabel: 'Поиск'),
              onLongPress: () => showTrackContextMenu(context, tr),
            );
          }),
        ],

        if (showAlbums) ...[
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('Альбомы', style: store.headingStyle(16)),
          ),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _bundle.albums.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final al = _bundle.albums[i];
                return GestureDetector(
                  onTap: () => openAlbumBySummary(context, al),
                  child: SizedBox(
                    width: 140,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NexoryCover(url: al.cover, width: 140, height: 140, borderRadius: BorderRadius.circular(16)),
                        const SizedBox(height: 7),
                        Text(al.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13)),
                        Text(al.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        if (showPlaylists) ...[
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('Плейлисты', style: store.headingStyle(16)),
          ),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _bundle.playlists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final pl = _bundle.playlists[i];
                return GestureDetector(
                  onTap: () => openPlaylistBySummary(context, pl),
                  child: SizedBox(
                    width: 140,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NexoryCover(url: pl.cover, width: 140, height: 140, borderRadius: BorderRadius.circular(16)),
                        const SizedBox(height: 7),
                        Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13)),
                        Text(pl.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _sourceChip(String id, String label, String? asset, Color fg, Color card) {
    final active = _source == id;
    final onFg = fg == Colors.white ? Colors.black : Colors.white;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _source = id);
        if (_ctrl.text.trim().isNotEmpty) _doSearch(saveHistory: false);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? fg : card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: fg.withValues(alpha: active ? 0.0 : 0.08)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (asset != null) ...[
              asset.endsWith('.svg')
                  ? SvgPicture.asset(asset, width: 15, height: 15)
                  : ClipOval(child: Image.asset(asset, width: 15, height: 15)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(color: active ? onFg : fg, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typePill(String id, String label, Color fg, Color muted, Color card) {
    final active = _type == id;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        final prev = _type;
        setState(() => _type = id);
        if (_ctrl.text.trim().isNotEmpty && (prev == 'lyrics' || id == 'lyrics')) {
          _doSearch(saveHistory: false);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? fg.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? fg.withValues(alpha: 0.25) : fg.withValues(alpha: 0.08)),
        ),
        child: Text(
          label,
          style: TextStyle(color: active ? fg : muted, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
