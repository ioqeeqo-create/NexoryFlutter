import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/dotify_icons.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/solar_icon.dart';
import '../widgets/track_sheets.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 1; // 0: Все, 1: Плейлисты (default like video 00:00/00:20), 2: Альбомы, 3: Артисты
  bool _sortDesc = true;
  bool _showSearch = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _pluralTracks(int n) {
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod100 >= 11 && mod100 <= 14) return '$n треков';
    if (mod10 == 1) return '$n трек';
    if (mod10 >= 2 && mod10 <= 4) return '$n трека';
    return '$n треков';
  }

  void _openPlaylistDetail(PlaylistModel playlist, {bool isLikes = false}) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => _DotifyPlaylistDetailPage(
          playlist: playlist,
          isLikes: isLikes,
        ),
      ),
    );
  }

  void _openAddOrImportMenu() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121215),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(DotifyIcons.download, color: Colors.white, size: 22),
                title: const Text('Перенести плейлист', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: const Text('По ссылке (YM, Spotify, Deezer, SC, VK, YT) или списком', style: TextStyle(color: Colors.white54, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    CupertinoPageRoute(builder: (_) => const _DotifyImportScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(DotifyIcons.playlistAdd, color: Colors.white, size: 22),
                title: const Text('Создать плейлист', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                subtitle: const Text('Новый пустой локальный плейлист', style: TextStyle(color: Colors.white54, fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _createPlaylistDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _createPlaylistDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141418),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Новый плейлист', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Название плейлиста',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: const Color(0xFF1E1E24),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                context.read<NexoryStore>().addPlaylist(name);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Создать', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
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

    final q = _searchQuery.trim().toLowerCase();
    var playlists = store.playlists
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
        .toList();
    if (!_sortDesc) playlists = playlists.reversed.toList();

    final artists = store.subscribedArtists
        .where((a) => q.isEmpty || a.name.toLowerCase().contains(q))
        .toList();

    // Albums collected from likes & recent
    final albumMap = <String, List<Track>>{};
    for (final t in [...store.likes, ...store.recent]) {
      final alName = (t.album ?? '').trim();
      if (alName.isNotEmpty) {
        albumMap.putIfAbsent(alName, () => []).add(t);
      }
    }
    final albums = albumMap.entries
        .where((e) => q.isEmpty || e.key.toLowerCase().contains(q))
        .toList();

    final pillBg = isLight ? Colors.black.withValues(alpha: 0.06) : const Color(0xFF151518);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top action bar: Left [Filter | Sort] pill, Right (Search) (Add/Import) circles — frames 00:00, 00:20
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Row(
              children: [
                Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _tab = (_tab + 1) % 4);
                        },
                        icon: Icon(DotifyIcons.filterLines, size: 19, color: fg),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      ),
                      IconButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _sortDesc = !_sortDesc);
                        },
                        icon: Icon(DotifyIcons.sortVertical, size: 19, color: fg),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                _circleTopBtn(
                  bg: pillBg,
                  icon: DotifyIcons.search,
                  fg: fg,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) {
                        _searchCtrl.clear();
                        _searchQuery = '';
                      }
                    });
                  },
                ),
                const SizedBox(width: 10),
                _circleTopBtn(
                  bg: pillBg,
                  icon: DotifyIcons.add,
                  fg: fg,
                  onTap: _openAddOrImportMenu,
                ),
              ],
            ),
          ),

          if (_showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Icon(DotifyIcons.search, size: 18, color: muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        autofocus: true,
                        style: TextStyle(color: fg, fontSize: 14.5),
                        decoration: InputDecoration(
                          hintText: 'Поиск в медиатеке',
                          hintStyle: TextStyle(color: muted, fontSize: 14.5),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: Icon(DotifyIcons.close, size: 17, color: muted),
                      ),
                  ],
                ),
              ),
            ),

          // Giant typographic horizontal tabs ("Все  Плейлисты  Альбомы  Артисты") — frames 00:00, 00:20
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _bigTab(0, 'Все', fg),
                const SizedBox(width: 18),
                _bigTab(1, 'Плейлисты', fg),
                const SizedBox(width: 18),
                _bigTab(2, 'Альбомы', fg),
                const SizedBox(width: 18),
                _bigTab(3, 'Артисты', fg),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Content grid
          Expanded(
            child: _tab == 3
                ? _buildArtistsList(artists, fg, muted, card)
                : _tab == 2
                    ? _buildAlbumsGrid(albums, fg, muted, card)
                    : _buildPlaylistsGrid(store, playlists, fg, muted, card),
          ),
        ],
      ),
    );
  }

  Widget _circleTopBtn({required Color bg, required IconData icon, required Color fg, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, size: 21, color: fg),
      ),
    );
  }

  Widget _bigTab(int idx, String label, Color fg) {
    final active = _tab == idx;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _tab = idx);
      },
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 180),
        style: TextStyle(
          fontFamily: context.read<NexoryStore>().fontFamily,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: active ? fg : fg.withValues(alpha: 0.28),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildPlaylistsGrid(
    NexoryStore store,
    List<PlaylistModel> playlists,
    Color fg,
    Color muted,
    Color card,
  ) {
    final likesModel = PlaylistModel(
      id: '__likes__',
      name: 'Любимые',
      tracks: store.likes,
      coverData: store.likes.isNotEmpty ? (store.likes.first.cover ?? '') : '',
    );
    final cachedModel = PlaylistModel(
      id: '__cached__',
      name: 'Скачанные',
      tracks: const [],
    );

    final items = <Widget>[
      _specialSquareCard(
        title: 'Любимые',
        subtitle: _pluralTracks(store.likes.length),
        icon: 'heart-bold',
        fg: fg,
        muted: muted,
        card: card,
        onTap: () => _openPlaylistDetail(likesModel, isLikes: true),
      ),
      _specialSquareCard(
        title: 'Скачанные',
        subtitle: _pluralTracks(0),
        icon: 'download-minimalistic-linear',
        fg: fg,
        muted: muted,
        card: card,
        onTap: () => _openPlaylistDetail(cachedModel),
      ),
      ...playlists.map((pl) {
        final cover = pl.coverData.isNotEmpty
            ? pl.coverData
            : (pl.tracks.isNotEmpty ? (pl.tracks.first.cover ?? '') : '');
        return _playlistSquareCard(
          pl: pl,
          cover: cover,
          subtitle: _pluralTracks(pl.tracks.length),
          fg: fg,
          muted: muted,
          card: card,
          onTap: () => _openPlaylistDetail(pl),
          onLongPress: () => _showPlaylistOptions(pl),
        );
      }),
    ];

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 14,
        childAspectRatio: 0.77,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => items[i],
    );
  }

  Widget _specialSquareCard({
    required String title,
    required String subtitle,
    required String icon,
    required Color fg,
    required Color muted,
    required Color card,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.all(16),
              child: SolarIcon(icon, size: 28, color: fg),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(color: muted, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _playlistSquareCard({
    required PlaylistModel pl,
    required String cover,
    required String subtitle,
    required Color fg,
    required Color muted,
    required Color card,
    required VoidCallback onTap,
    required VoidCallback onLongPress,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: cover.isNotEmpty
                ? NexoryCover(url: cover, borderRadius: BorderRadius.circular(20))
                : Container(
                    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
                    alignment: Alignment.bottomLeft,
                    padding: const EdgeInsets.all(16),
                    child: SolarIcon('music-library-2-linear', size: 28, color: muted),
                  ),
          ),
          const SizedBox(height: 9),
          Text(
            pl.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(color: muted, fontSize: 12.5)),
        ],
      ),
    );
  }

  void _showPlaylistOptions(PlaylistModel pl) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121215),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99))),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(DotifyIcons.edit, color: Colors.white, size: 20),
              title: const Text('Переименовать', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                final ctrl = TextEditingController(text: pl.name);
                showDialog(
                  context: context,
                  builder: (dctx) => AlertDialog(
                    backgroundColor: const Color(0xFF141418),
                    title: const Text('Переименовать', style: TextStyle(color: Colors.white)),
                    content: TextField(controller: ctrl, style: const TextStyle(color: Colors.white)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Отмена')),
                      TextButton(
                        onPressed: () {
                          context.read<NexoryStore>().renamePlaylist(pl.id, ctrl.text);
                          Navigator.pop(dctx);
                        },
                        child: const Text('Сохранить', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(DotifyIcons.trash, color: Color(0xFFF87171), size: 20),
              title: const Text('Удалить плейлист', style: TextStyle(color: Color(0xFFF87171))),
              onTap: () {
                context.read<NexoryStore>().deletePlaylist(pl.id);
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumsGrid(
    List<MapEntry<String, List<Track>>> albums,
    Color fg,
    Color muted,
    Color card,
  ) {
    if (albums.isEmpty) {
      return Center(
        child: Text('Нет сохранённых альбомов', style: TextStyle(color: muted, fontSize: 14)),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 14,
        childAspectRatio: 0.77,
      ),
      itemCount: albums.length,
      itemBuilder: (_, i) {
        final entry = albums[i];
        final first = entry.value.first;
        return GestureDetector(
          onTap: () => _openPlaylistDetail(
            PlaylistModel(id: 'alb_$i', name: entry.key, tracks: entry.value, coverData: first.cover ?? ''),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: NexoryCover(url: first.cover, borderRadius: BorderRadius.circular(20)),
              ),
              const SizedBox(height: 9),
              Text(entry.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(first.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12.5)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildArtistsList(List<ArtistSummary> artists, Color fg, Color muted, Color card) {
    if (artists.isEmpty) {
      return Center(
        child: Text('Подпишитесь на артистов в поиске', style: TextStyle(color: muted, fontSize: 14)),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 14,
        childAspectRatio: 0.80,
      ),
      itemCount: artists.length,
      itemBuilder: (_, i) {
        final a = artists[i];
        return GestureDetector(
          onTap: () => openArtistPage(context, name: a.name, id: a.id, source: a.source, avatar: a.avatar),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: NexoryCover(url: a.avatar, borderRadius: BorderRadius.circular(999)),
              ),
              const SizedBox(height: 9),
              Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Артист', style: TextStyle(color: muted, fontSize: 12.5)),
            ],
          ),
        );
      },
    );
  }
}

/// Authentic Dotify Mobile Playlist Detail Screen (frames 00:21, 00:23):
/// Full-bleed hero cover behind status bar, smooth dark gradient fade, floating glass buttons,
/// wide white "Слушать" pill + shuffle/download circles, clean track rows + iOS edge swipe-back.
class _DotifyPlaylistDetailPage extends StatefulWidget {
  final PlaylistModel playlist;
  final bool isLikes;
  const _DotifyPlaylistDetailPage({required this.playlist, this.isLikes = false});

  @override
  State<_DotifyPlaylistDetailPage> createState() => _DotifyPlaylistDetailPageState();
}

class _DotifyPlaylistDetailPageState extends State<_DotifyPlaylistDetailPage> {
  bool _searching = false;
  String _filter = '';
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _fmtMs(int? ms) {
    final sec = (ms ?? 0) ~/ 1000;
    if (sec <= 0) return '';
    final m = sec ~/ 60;
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final bg = store.bgColor;

    final matched = store.playlists.where((p) => p.id == widget.playlist.id).toList();
    final liveTracks = widget.isLikes
        ? store.likes
        : (matched.isNotEmpty ? matched.first.tracks : widget.playlist.tracks);

    final q = _filter.trim().toLowerCase();
    final tracks = q.isEmpty
        ? liveTracks
        : liveTracks.where((t) => t.title.toLowerCase().contains(q) || t.artist.toLowerCase().contains(q)).toList();

    final heroCover = widget.playlist.coverData.isNotEmpty
        ? widget.playlist.coverData
        : (liveTracks.isNotEmpty ? (liveTracks.first.cover ?? '') : '');
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                // Full-bleed hero cover behind status bar with vertical fade to bg
                SizedBox(
                  height: 330 + topPad,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (heroCover.isNotEmpty)
                        NexoryCover(url: heroCover, fit: BoxFit.cover)
                      else
                        Container(color: store.cardColor),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.42, 0.78, 1.0],
                            colors: [
                              Colors.black.withValues(alpha: 0.25),
                              Colors.black.withValues(alpha: 0.15),
                              bg.withValues(alpha: 0.85),
                              bg,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Top floating circular glass controls (<  |  search, filter, more)
                Positioned(
                  top: topPad + 8,
                  left: 14,
                  right: 14,
                  child: Row(
                    children: [
                      _glassCircleBtn(
                        icon: DotifyIcons.chevronLeft,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      _glassCircleBtn(
                        icon: DotifyIcons.search,
                        onTap: () => setState(() {
                          _searching = !_searching;
                          if (!_searching) {
                            _ctrl.clear();
                            _filter = '';
                          }
                        }),
                      ),
                      const SizedBox(width: 8),
                      _glassCircleBtn(
                        icon: DotifyIcons.filterFunnel,
                        onTap: () {
                          if (tracks.isNotEmpty) {
                            player.playQueue(List<Track>.from(tracks)..shuffle(), contextLabel: widget.playlist.name);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      _glassCircleBtn(
                        icon: DotifyIcons.moreDotsBold,
                        onTap: () => _openPlaylistActionSheet(context, store, player, tracks, heroCover),
                      ),
                    ],
                  ),
                ),

                // Title, track count & action buttons anchored at bottom of hero
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.playlist.name, style: store.headingStyle(26)),
                      const SizedBox(height: 4),
                      Text(
                        '${liveTracks.length} треков',
                        style: TextStyle(color: muted, fontSize: 13.5),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: fg,
                                  foregroundColor: store.isLight ? Colors.white : Colors.black,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                ),
                                onPressed: tracks.isEmpty
                                    ? null
                                    : () {
                                        HapticFeedback.mediumImpact();
                                        player.playQueue(tracks, contextLabel: widget.playlist.name);
                                      },
                                icon: Icon(DotifyIcons.playBold, size: 18, color: store.isLight ? Colors.white : Colors.black),
                                label: const Text('Слушать', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _actionCircleBtn(
                            bg: store.cardColor,
                            fg: fg,
                            icon: 'shuffle-linear',
                            onTap: () {
                              if (tracks.isEmpty) return;
                              HapticFeedback.lightImpact();
                              final sh = List<Track>.from(tracks)..shuffle();
                              player.playQueue(sh, contextLabel: widget.playlist.name);
                            },
                          ),
                          const SizedBox(width: 10),
                          _actionCircleBtn(
                            bg: store.cardColor,
                            fg: fg,
                            icon: 'download-minimalistic-linear',
                            onTap: () {
                              if (tracks.isEmpty) return;
                              player.addToQueue(tracks);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Добавлено в очередь'), duration: Duration(seconds: 2)),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_searching)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  style: TextStyle(color: fg, fontSize: 14.5),
                  decoration: InputDecoration(
                    hintText: 'Фильтр треков...',
                    hintStyle: TextStyle(color: muted),
                    filled: true,
                    fillColor: store.cardColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                  ),
                  onChanged: (v) => setState(() => _filter = v),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
            sliver: tracks.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Center(child: Text('Список пока пуст', style: TextStyle(color: muted))),
                    ),
                  )
                : SliverList.builder(
                    itemCount: tracks.length,
                    itemBuilder: (_, i) {
                      final tr = tracks[i];
                      final isCur = player.currentTrack?.key == tr.key;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          player.playQueue(tracks, startIndex: i, contextLabel: widget.playlist.name);
                        },
                        onLongPress: () => showTrackContextMenu(context, tr),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              NexoryCover(
                                url: tr.cover,
                                width: 48,
                                height: 48,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isCur ? store.accentColor : fg,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tr.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: muted, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                              if ((tr.durationMs ?? 0) > 0) ...[
                                const SizedBox(width: 8),
                                Text(_fmtMs(tr.durationMs), style: TextStyle(color: muted, fontSize: 12.5)),
                              ],
                              IconButton(
                                onPressed: () => showTrackContextMenu(context, tr),
                                icon: Icon(DotifyIcons.moreDotsBold, size: 16, color: muted),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _openPlaylistActionSheet(
    BuildContext context,
    NexoryStore store,
    NexoryPlayer player,
    List<Track> tracks,
    String heroCover,
  ) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF111114),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (heroCover.isNotEmpty)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 140,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: Opacity(opacity: 0.45, child: NexoryCover(url: heroCover, fit: BoxFit.cover)),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x22111114), Color(0xFF111114)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(99))),
                    ),
                    const SizedBox(height: 18),
                    Text(widget.playlist.name, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${tracks.length} треков', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13.5)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pop(ctx);
                              if (tracks.isNotEmpty) player.playQueue(tracks, contextLabel: widget.playlist.name);
                            },
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                              child: const Center(child: Icon(DotifyIcons.playBold, color: Colors.white, size: 20)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pop(ctx);
                              if (tracks.isNotEmpty) {
                                player.playQueue(List<Track>.from(tracks)..shuffle(), contextLabel: widget.playlist.name);
                              }
                            },
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                              child: const Center(child: Icon(DotifyIcons.shuffle, color: Colors.white, size: 20)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pop(ctx);
                              if (tracks.isNotEmpty) {
                                player.addToQueue(tracks);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Добавлено в очередь')),
                                );
                              }
                            },
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                              child: const Center(child: Icon(DotifyIcons.playlistAdd, color: Colors.white, size: 20)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (!widget.isLikes)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: const Icon(DotifyIcons.edit, color: Colors.white, size: 20),
                        title: const Text('Переименовать', style: TextStyle(color: Colors.white, fontSize: 15)),
                        onTap: () {
                          Navigator.pop(ctx);
                          final c = TextEditingController(text: widget.playlist.name);
                          showDialog(
                            context: context,
                            builder: (dctx) => AlertDialog(
                              backgroundColor: const Color(0xFF141418),
                              title: const Text('Переименовать', style: TextStyle(color: Colors.white)),
                              content: TextField(controller: c, style: const TextStyle(color: Colors.white)),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Отмена')),
                                TextButton(
                                  onPressed: () {
                                    store.renamePlaylist(widget.playlist.id, c.text);
                                    Navigator.pop(dctx);
                                  },
                                  child: const Text('Сохранить', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: const Icon(DotifyIcons.waveform, color: Colors.white, size: 20),
                      title: const Text('Вкус по плейлисту', style: TextStyle(color: Colors.white, fontSize: 15)),
                      onTap: () {
                        Navigator.pop(ctx);
                        if (tracks.isNotEmpty) player.startWaveByTrack(tracks.first);
                      },
                    ),
                    if (!widget.isLikes)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: const Icon(DotifyIcons.trash, color: Color(0xFFF87171), size: 20),
                        title: const Text('Удалить плейлист', style: TextStyle(color: Color(0xFFF87171), fontSize: 15)),
                        onTap: () {
                          store.deletePlaylist(widget.playlist.id);
                          Navigator.pop(ctx);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassCircleBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: 40,
            height: 40,
            color: Colors.black.withValues(alpha: 0.34),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _actionCircleBtn({
    required Color bg,
    required Color fg,
    required String icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Center(child: SolarIcon(icon, size: 20, color: fg)),
      ),
    );
  }
}

/// Authentic Dotify Mobile Import / Transfer Screen (frames 00:26, 00:28):
/// Circular ring of platform icons, pill link input, "Нет ссылки?" 2 cards ("Из файла", "Списком"),
/// full-width "Перенести" & "Назад" buttons.
class _DotifyImportScreen extends StatefulWidget {
  const _DotifyImportScreen();

  @override
  State<_DotifyImportScreen> createState() => _DotifyImportScreenState();
}

class _DotifyImportScreenState extends State<_DotifyImportScreen> {
  final TextEditingController _linkCtrl = TextEditingController();
  bool _importing = false;
  String? _status;

  @override
  void dispose() {
    _linkCtrl.dispose();
    super.dispose();
  }

  Future<void> _doImportLink() async {
    final link = _linkCtrl.text.trim();
    if (link.isEmpty || _importing) return;
    setState(() {
      _importing = true;
      _status = 'Загружаю треки...';
    });
    final api = context.read<NexoryApi>();
    final store = context.read<NexoryStore>();
    try {
      final res = await api.importByLink(link);
      if (res.tracks.isEmpty) {
        setState(() => _status = 'Не удалось найти треки по этой ссылке');
      } else {
        store.addPlaylist(res.name, tracks: res.tracks, coverData: res.coverData);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Импортировано: ${res.name} (${res.tracks.length} треков)')),
          );
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      setState(() => _status = 'Ошибка импорта: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _openTextListSheet() {
    final nameCtrl = TextEditingController(text: 'Импорт списком');
    final listCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121215),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 14),
            const Text('Импорт списком', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Название плейлиста',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF1C1C22),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: listCtrl,
              maxLines: 6,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Исполнитель - Название трека\nПо одному треку на строку',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF1C1C22),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  final raw = listCtrl.text.trim();
                  if (raw.isEmpty) return;
                  Navigator.pop(ctx);
                  setState(() {
                    _importing = true;
                    _status = 'Ищу треки из списка...';
                  });
                  final api = context.read<NexoryApi>();
                  final store = context.read<NexoryStore>();
                  final nav = Navigator.of(context);
                  try {
                    final pl = await api.importFromTextList(raw, name: nameCtrl.text.trim());
                    if (pl.tracks.isNotEmpty) {
                      store.addPlaylist(pl.name, tracks: pl.tracks, coverData: pl.coverData);
                      if (mounted) nav.pop();
                    } else {
                      setState(() => _status = 'Ни одного трека не найдено');
                    }
                  } finally {
                    if (mounted) setState(() => _importing = false);
                  }
                },
                child: const Text('Перенести список', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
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

    final orbitItems = <Widget>[
      Icon(DotifyIcons.playBold, color: fg, size: 24),
      ColorFiltered(
        colorFilter: ColorFilter.mode(fg, BlendMode.srcATop),
        child: Image.asset('assets/images/source-vk.png', width: 26, height: 26),
      ),
      SvgPicture.asset('assets/images/source-spotify.svg', width: 26, height: 26, colorFilter: ColorFilter.mode(fg, BlendMode.srcIn)),
      Icon(DotifyIcons.musicNote, color: fg, size: 25),
      SvgPicture.asset('assets/images/source-deezer.svg', width: 26, height: 26, colorFilter: ColorFilter.mode(fg, BlendMode.srcIn)),
      ColorFiltered(
        colorFilter: ColorFilter.mode(fg, BlendMode.srcATop),
        child: Image.asset('assets/images/source-yandex-music.png', width: 26, height: 26),
      ),
      ColorFiltered(
        colorFilter: ColorFilter.mode(fg, BlendMode.srcATop),
        child: Image.asset('assets/images/source-soundcloud.png', width: 26, height: 26),
      ),
    ];

    return Scaffold(
      backgroundColor: store.bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            children: [
              const Spacer(),
              // Real Dotify.apk falling-silhouette asset (b7.webp) + clean floating monochrome platform ring (frame 00:26!)
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ColorFiltered(
                      colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),
                      child: Image.asset('assets/dotify/import-fall.webp', width: 132, height: 132, fit: BoxFit.contain),
                    ),
                    for (int i = 0; i < orbitItems.length; i++)
                      Transform.translate(
                        offset: Offset(
                          math.cos((i * 2 * math.pi / orbitItems.length) - math.pi / 2) * 116,
                          math.sin((i * 2 * math.pi / orbitItems.length) - math.pi / 2) * 116,
                        ),
                        child: orbitItems[i],
                      ),
                  ],
                ),
              ),
              const Spacer(),
              // Pill link input
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Icon(DotifyIcons.link, size: 19, color: muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _linkCtrl,
                        style: TextStyle(color: fg, fontSize: 14.5),
                        decoration: InputDecoration(
                          hintText: 'Ссылка на плейлист, любимое...',
                          hintStyle: TextStyle(color: muted, fontSize: 14),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onSubmitted: (_) => _doImportLink(),
                      ),
                    ),
                  ],
                ),
              ),
              if (_status != null) ...[
                const SizedBox(height: 10),
                Text(_status!, style: TextStyle(color: muted, fontSize: 12.5)),
              ],
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Нет ссылки?', style: TextStyle(color: muted, fontSize: 13)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _altImportCard(
                      icon: DotifyIcons.fileDoc,
                      title: 'Из файла',
                      subtitle: 'TXT или CSV',
                      card: card,
                      fg: fg,
                      muted: muted,
                      onTap: _openTextListSheet,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _altImportCard(
                      icon: DotifyIcons.listMenu,
                      title: 'Списком',
                      subtitle: 'Исполнитель — ...',
                      card: card,
                      fg: fg,
                      muted: muted,
                      onTap: _openTextListSheet,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: fg.withValues(alpha: _importing ? 0.45 : 0.92),
                    foregroundColor: store.isLight ? Colors.white : Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _importing ? null : _doImportLink,
                  child: _importing
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Перенести', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: card,
                    foregroundColor: fg,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Назад', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _altImportCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color card,
    required Color fg,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600)),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 11.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
