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

/// Authentic Dotify Mobile Search Screen (frames 00:30, 00:31, 00:33, 00:35):
/// Top search pill + circular colored platform picker button opening bottom sheet,
/// compact filter pills ("Всё", "Треки", "Альбомы", "Артисты", "Плейлисты", "По тексту"),
/// "Недавнее / Очистить" rows, and subtle skeleton empty state.
class SearchScreen extends StatefulWidget {
  final ValueChanged<Track> onAddTrackToPlaylist;
  const SearchScreen({super.key, required this.onAddTrackToPlaylist});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;
  String _source = 'all'; // 'all' | 'yandex' | 'spotify' | 'deezer' | 'soundcloud' | 'vk'
  String _filter = 'all'; // 'all' | 'tracks' | 'albums' | 'artists' | 'playlists' | 'lyrics'
  bool _loading = false;
  SearchBundle _bundle = const SearchBundle();
  List<Track> _lyricTracks = [];
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    final def = context.read<NexoryStore>().defaultPlatform;
    if (def != 'auto') _source = def;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    final q = val.trim();
    if (q.isEmpty) {
      setState(() {
        _lastQuery = '';
        _bundle = const SearchBundle();
        _lyricTracks = [];
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 360), () => _runSearch(q));
  }

  Future<void> _runSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    setState(() {
      _loading = true;
      _lastQuery = q;
    });
    final api = context.read<NexoryApi>();
    context.read<NexoryStore>().addSearchQuery(q);
    try {
      if (_filter == 'lyrics') {
        final res = await api.searchByLyrics(q);
        if (mounted && _lastQuery == q) {
          setState(() => _lyricTracks = res.tracks);
        }
      } else {
        final res = await api.searchRich(q, _source);
        if (mounted && _lastQuery == q) {
          setState(() => _bundle = res);
        }
      }
    } finally {
      if (mounted && _lastQuery == q) {
        setState(() => _loading = false);
      }
    }
  }

  Color _sourceCircleBg(String id) {
    switch (id) {
      case 'yandex':
        return const Color(0xFFFED42B);
      case 'spotify':
        return const Color(0xFF1ED760);
      case 'deezer':
        return const Color(0xFFA238FF);
      case 'soundcloud':
        return const Color(0xFFFF5500);
      case 'vk':
        return const Color(0xFF0077FF);
      default:
        return const Color(0xFF23232A);
    }
  }

  Widget _sourceIconWidget(String id, {double size = 22}) {
    switch (id) {
      case 'yandex':
        return Image.asset('assets/images/source-yandex-music.png', width: size, height: size);
      case 'spotify':
        return SvgPicture.asset('assets/images/source-spotify.svg', width: size, height: size);
      case 'deezer':
        return SvgPicture.asset('assets/images/source-deezer.svg', width: size, height: size);
      case 'soundcloud':
        return Image.asset('assets/images/source-soundcloud.png', width: size, height: size);
      case 'vk':
        return Image.asset('assets/images/source-vk.png', width: size, height: size);
      default:
        return const Icon(Icons.public_rounded, color: Colors.white, size: 21);
    }
  }

  void _openPlatformPicker() {
    HapticFeedback.selectionClick();
    const platforms = [
      ('all', 'Все площадки'),
      ('soundcloud', 'SoundCloud'),
      ('spotify', 'Spotify'),
      ('deezer', 'Deezer'),
      ('yandex', 'Yandex'),
      ('vk', 'VK'),
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121215),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
              ),
              const SizedBox(height: 12),
              for (final p in platforms)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(ctx);
                    setState(() => _source = p.$1);
                    if (_ctrl.text.trim().isNotEmpty) _runSearch(_ctrl.text);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                    child: Row(
                      children: [
                        SizedBox(width: 28, height: 28, child: Center(child: _sourceIconWidget(p.$1, size: 24))),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            p.$2,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (_source == p.$1)
                          const Icon(Icons.check_rounded, color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;
    final isLight = store.isLight;
    final pillBg = isLight ? Colors.black.withValues(alpha: 0.06) : const Color(0xFF141418);

    const filterItems = [
      ('all', 'Всё'),
      ('tracks', 'Треки'),
      ('albums', 'Альбомы'),
      ('artists', 'Артисты'),
      ('playlists', 'Плейлисты'),
      ('lyrics', 'По тексту'),
    ];

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Top search pill + circular platform picker button (frames 00:30, 00:35)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        SolarIcon('magnifer-linear', size: 20, color: muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            style: TextStyle(color: fg, fontSize: 15),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: _filter == 'lyrics' ? 'Строка из песни...' : 'Поиск',
                              hintStyle: TextStyle(color: muted, fontSize: 15),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            onChanged: _onChanged,
                            onSubmitted: _runSearch,
                          ),
                        ),
                        if (_ctrl.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _ctrl.clear();
                              _onChanged('');
                            },
                            child: Icon(Icons.close_rounded, size: 19, color: muted),
                          )
                        else
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _filter = _filter == 'lyrics' ? 'all' : 'lyrics');
                            },
                            child: Icon(
                              Icons.lyrics_outlined,
                              size: 19,
                              color: _filter == 'lyrics' ? fg : muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _openPlatformPicker,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _sourceCircleBg(_source).withValues(alpha: _source == 'all' ? 1.0 : 0.22),
                      shape: BoxShape.circle,
                    ),
                    child: Center(child: _sourceIconWidget(_source, size: 24)),
                  ),
                ),
              ],
            ),
          ),

          // Filter pills ("Всё", "Треки", "Альбомы", "Артисты", "Плейлисты", "По тексту") — frame 00:30
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filterItems.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final item = filterItems[i];
                final active = _filter == item.$1;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _filter = item.$1);
                    if (_ctrl.text.trim().isNotEmpty) _runSearch(_ctrl.text);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? fg : pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.$2,
                      style: TextStyle(
                        color: active ? (isLight ? Colors.white : Colors.black) : muted,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // Body
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: fg, strokeWidth: 2))
                : _lastQuery.isEmpty
                    ? _buildIdleView(store, fg, muted, card)
                    : _buildResults(store, fg, muted, card),
          ),
        ],
      ),
    );
  }

  Widget _buildIdleView(NexoryStore store, Color fg, Color muted, Color card) {
    if (store.searchHistory.isNotEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 170),
        children: [
          Row(
            children: [
              Text('Недавнее', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
              const Spacer(),
              GestureDetector(
                onTap: () => store.clearSearchHistory(),
                child: Text('Очистить', style: TextStyle(color: muted, fontSize: 13.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final q in store.searchHistory)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                _ctrl.text = q;
                _runSearch(q);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    SolarIcon('history-linear', size: 19, color: muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(q, style: TextStyle(color: fg, fontSize: 15)),
                    ),
                    GestureDetector(
                      onTap: () => store.removeSearchQuery(q),
                      child: Icon(Icons.close_rounded, size: 18, color: muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    // Subtle Dotify skeleton empty state (frame 00:35)
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 160),
      child: Column(
        children: [
          for (int i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Opacity(
                opacity: 0.45 - i * 0.08,
                child: Row(
                  children: [
                    Container(width: 48, height: 48, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(10))),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 140 - i * 14, height: 12, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(6))),
                        const SizedBox(height: 6),
                        Container(width: 90, height: 10, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(5))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          Text('Найдите музыку', style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            'Треки, артисты, альбомы, плейлисты и тексты',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(NexoryStore store, Color fg, Color muted, Color card) {
    final player = context.read<NexoryPlayer>();
    final api = context.read<NexoryApi>();

    if (_filter == 'lyrics') {
      if (_lyricTracks.isEmpty) {
        return Center(child: Text('По тексту ничего не найдено', style: TextStyle(color: muted)));
      }
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
        itemCount: _lyricTracks.length,
        itemBuilder: (_, i) => _trackRow(_lyricTracks[i], _lyricTracks, i, fg, muted, store, player),
      );
    }

    final showArtists = (_filter == 'all' || _filter == 'artists') && _bundle.artists.isNotEmpty;
    final showTracks = (_filter == 'all' || _filter == 'tracks') && _bundle.tracks.isNotEmpty;
    final showAlbums = (_filter == 'all' || _filter == 'albums') && _bundle.albums.isNotEmpty;
    final showPlaylists = (_filter == 'all' || _filter == 'playlists') && _bundle.playlists.isNotEmpty;

    if (!showArtists && !showTracks && !showAlbums && !showPlaylists) {
      return Center(child: Text('Ничего не найдено', style: TextStyle(color: muted)));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
      children: [
        if (showArtists) ...[
          if (_filter == 'all')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Артисты', style: store.headingStyle(18)),
            ),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _bundle.artists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, i) {
                final a = _bundle.artists[i];
                return GestureDetector(
                  onTap: () => openArtistPage(context, name: a.name, id: a.id, source: a.source, avatar: a.avatar),
                  child: SizedBox(
                    width: 82,
                    child: Column(
                      children: [
                        NexoryCover(url: a.avatar, width: 76, height: 76, borderRadius: BorderRadius.circular(999)),
                        const SizedBox(height: 6),
                        Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (showTracks) ...[
          if (_filter == 'all')
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Треки', style: store.headingStyle(18)),
            ),
          for (int i = 0; i < _bundle.tracks.length; i++)
            _trackRow(_bundle.tracks[i], _bundle.tracks, i, fg, muted, store, player),
          const SizedBox(height: 14),
        ],
        if (showAlbums) ...[
          if (_filter == 'all')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Альбомы', style: store.headingStyle(18)),
            ),
          SizedBox(
            height: 186,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _bundle.albums.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final alb = _bundle.albums[i];
                return GestureDetector(
                  onTap: () async {
                    final col = await api.getAlbumTracks(alb.id, alb.source);
                    if (mounted && col.tracks.isNotEmpty) {
                      openPlaylistModalScreen(context, col);
                    }
                  },
                  child: SizedBox(
                    width: 134,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NexoryCover(url: alb.cover, width: 134, height: 134, borderRadius: BorderRadius.circular(14)),
                        const SizedBox(height: 6),
                        Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600)),
                        Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (showPlaylists) ...[
          if (_filter == 'all')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Плейлисты', style: store.headingStyle(18)),
            ),
          SizedBox(
            height: 186,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _bundle.playlists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final pl = _bundle.playlists[i];
                return GestureDetector(
                  onTap: () async {
                    final col = await api.getPlaylistTracks(pl.id, pl.source, ownerUid: pl.ownerUid, kind: pl.kind);
                    if (mounted && col.tracks.isNotEmpty) {
                      openPlaylistModalScreen(context, col);
                    }
                  },
                  child: SizedBox(
                    width: 134,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NexoryCover(url: pl.cover, width: 134, height: 134, borderRadius: BorderRadius.circular(14)),
                        const SizedBox(height: 6),
                        Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600)),
                        Text(pl.author.isNotEmpty ? pl.author : '${pl.trackCount} треков', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12)),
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

  Widget _trackRow(
    Track tr,
    List<Track> list,
    int index,
    Color fg,
    Color muted,
    NexoryStore store,
    NexoryPlayer player,
  ) {
    final isCur = player.currentTrack?.key == tr.key;
    final sec = (tr.durationMs ?? 0) ~/ 1000;
    final dur = sec > 0 ? '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}' : '';
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        player.playQueue(list, startIndex: index, contextLabel: 'Поиск');
      },
      onLongPress: () => showTrackContextMenu(context, tr),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            NexoryCover(url: tr.cover, width: 48, height: 48, borderRadius: BorderRadius.circular(10)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: isCur ? store.accentColor : fg, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (store.showPlatformBadges)
                        Container(
                          margin: const EdgeInsets.only(right: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                          decoration: BoxDecoration(
                            color: tr.sourceColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(tr.sourceBadge, style: TextStyle(color: tr.sourceColor, fontSize: 9, fontWeight: FontWeight.w700)),
                        ),
                      if (tr.explicit)
                        Container(
                          margin: const EdgeInsets.only(right: 5),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                          decoration: BoxDecoration(
                            color: fg.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('E', style: TextStyle(color: muted, fontSize: 9.5, fontWeight: FontWeight.w700)),
                        ),
                      Expanded(
                        child: Text(tr.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12.5)),
                      ),
                    ],
                  ),
                  if ((tr.lyricSnippet ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '«${tr.lyricSnippet!}»',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: fg.withValues(alpha: 0.65), fontSize: 11.5, fontStyle: FontStyle.italic),
                      ),
                    ),
                ],
              ),
            ),
            if (dur.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(dur, style: TextStyle(color: muted, fontSize: 12)),
            ],
            IconButton(
              onPressed: () => showTrackContextMenu(context, tr),
              icon: Icon(Icons.more_vert_rounded, size: 19, color: muted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
            ),
          ],
        ),
      ),
    );
  }
}
