import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/solar_icon.dart';
import '../widgets/track_sheets.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0: Все, 1: Плейлисты, 2: Исполнители, 3: Импорт
  int _importMode = 0; // 0: По ссылке, 1: Списком
  bool _newestFirst = true;
  String _filterQuery = '';
  bool _showSearch = false;
  String? _openedPlaylistId;
  bool _openedLikes = false;
  double _detailDragX = 0;
  bool _detailDragging = false;

  final _searchCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _textListCtrl = TextEditingController();
  final _textNameCtrl = TextEditingController();
  bool _importing = false;
  String? _importStatus;
  bool _importOk = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _urlCtrl.dispose();
    _textListCtrl.dispose();
    _textNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _doImportUrl() async {
    final link = _urlCtrl.text.trim();
    if (link.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _importing = true;
      _importStatus = null;
      _importOk = false;
    });
    try {
      final pl = await context.read<NexoryApi>().importByLink(link);
      if (!mounted) return;
      context.read<NexoryStore>().addPlaylist(pl.name, tracks: pl.tracks, coverData: pl.coverData);
      _urlCtrl.clear();
      setState(() {
        _importOk = true;
        _importStatus = 'Импортировано: ${pl.name} (${pl.tracks.length} треков)';
        _tab = 1;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _importOk = false;
          _importStatus = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _doImportText() async {
    final raw = _textListCtrl.text.trim();
    if (raw.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _importing = true;
      _importStatus = null;
      _importOk = false;
    });
    try {
      final name = _textNameCtrl.text.trim().isEmpty ? 'Импорт списком' : _textNameCtrl.text.trim();
      final pl = await context.read<NexoryApi>().importFromTextList(raw, name: name);
      if (!mounted) return;
      context.read<NexoryStore>().addPlaylist(pl.name, tracks: pl.tracks, coverData: pl.coverData);
      _textListCtrl.clear();
      _textNameCtrl.clear();
      setState(() {
        _importOk = true;
        _importStatus = 'Найдено и добавлено: ${pl.tracks.length} треков';
        _tab = 1;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _importOk = false;
          _importStatus = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _createPlaylistDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14151A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Новый плейлист', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Название плейлиста',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                context.read<NexoryStore>().addPlaylist(ctrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: const Text('Создать', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _renamePlaylistDialog(PlaylistModel pl) {
    final ctrl = TextEditingController(text: pl.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14151A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Переименовать', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () {
              context.read<NexoryStore>().renamePlaylist(pl.id, ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    final q = _filterQuery.trim().toLowerCase();
    final rawPls = _newestFirst ? store.playlists : store.playlists.reversed.toList();
    final pls = q.isEmpty
        ? rawPls
        : rawPls.where((p) => p.name.toLowerCase().contains(q)).toList();

    final inDetail = _openedLikes || _openedPlaylistId != null;

    return SafeArea(
      bottom: false,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final isDetail = child.key == const ValueKey('detail');
          final offset = isDetail
              ? Tween(begin: const Offset(0.16, 0), end: Offset.zero).animate(anim)
              : Tween(begin: const Offset(-0.08, 0), end: Offset.zero).animate(anim);
          return SlideTransition(position: offset, child: FadeTransition(opacity: anim, child: child));
        },
        child: inDetail
            ? KeyedSubtree(
                key: const ValueKey('detail'),
                child: _buildPlaylistDetail(store, player, fg, muted, card),
              )
            : Column(
                key: const ValueKey('root'),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                    child: Row(
                      children: [
                        Text('Медиатека', style: store.headingStyle(26)),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _showSearch = !_showSearch;
                              if (!_showSearch) {
                                _searchCtrl.clear();
                                _filterQuery = '';
                              }
                            });
                          },
                          icon: SolarIcon('magnifer-linear', size: 21, color: _showSearch ? fg : muted),
                        ),
                        IconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _newestFirst = !_newestFirst);
                          },
                          icon: Icon(
                            _newestFirst ? Icons.south_rounded : Icons.north_rounded,
                            color: muted,
                            size: 20,
                          ),
                        ),
                        IconButton(
                          onPressed: _createPlaylistDialog,
                          icon: Icon(Icons.add_rounded, color: fg, size: 26),
                        ),
                      ],
                    ),
                  ),

                  if (_showSearch)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: fg.withValues(alpha: 0.08)),
                        ),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _filterQuery = v),
                          style: TextStyle(color: fg, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Фильтр по медиатеке...',
                            hintStyle: TextStyle(color: muted),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),

                  // 4 Clean Tabs (matches Desktop Library)
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _tabPill(0, 'Все', fg, card),
                        const SizedBox(width: 8),
                        _tabPill(1, 'Плейлисты', fg, card),
                        const SizedBox(width: 8),
                        _tabPill(2, 'Исполнители', fg, card),
                        const SizedBox(width: 8),
                        _tabPill(3, 'Импорт', fg, card),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  Expanded(
                    child: _tab == 3
                        ? _buildImportTab(store, fg, muted, card)
                        : (_tab == 2
                            ? _buildArtistsTab(store, fg, muted, card)
                            : _buildCollectionGrid(store, pls, _tab == 0, fg, muted, card)),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildArtistsTab(NexoryStore store, Color fg, Color muted, Color card) {
    final map = <String, ArtistSummary>{};
    for (final a in store.subscribedArtists) {
      map[a.name.toLowerCase()] = a;
    }
    for (final t in [...store.likes, ...store.recent]) {
      final n = t.artist.split(',').first.trim();
      if (n.isEmpty || n == '—') continue;
      map.putIfAbsent(
        n.toLowerCase(),
        () => ArtistSummary(id: t.artistId ?? '', source: t.source, name: n, avatar: t.cover),
      );
    }
    final q = _filterQuery.trim().toLowerCase();
    final artists = map.values.where((a) => q.isEmpty || a.name.toLowerCase().contains(q)).toList();

    if (artists.isEmpty) {
      return _buildEmptyDuck(fg, muted, title: 'Нет исполнителей', sub: 'Подпишись на любимых артистов или добавь треки в любимые');
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 178),
      itemCount: artists.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 14,
        mainAxisSpacing: 16,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (_, i) {
        final a = artists[i];
        return GestureDetector(
          onTap: () => openArtistPage(context, id: a.id, name: a.name, source: a.source, avatar: a.avatar),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: ClipOval(
                  child: NexoryCover(url: a.avatar, borderRadius: BorderRadius.circular(999)),
                ),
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
        );
      },
    );
  }

  Widget _buildCollectionGrid(
    NexoryStore store,
    List<PlaylistModel> pls,
    bool showLikes,
    Color fg,
    Color muted,
    Color card,
  ) {
    final items = <Widget>[];
    if (showLikes && (store.likes.isNotEmpty || _filterQuery.isEmpty)) {
      items.add(_playlistCard(
        title: 'Любимые треки',
        subtitle: '${store.likes.length} треков',
        covers: store.likes.map((t) => t.cover).whereType<String>().toSet().take(4).toList(),
        isLikes: true,
        fg: fg,
        muted: muted,
        card: card,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _openedLikes = true);
        },
      ));
    }
    for (final p in pls) {
      final covers = [
        if (p.coverData.isNotEmpty) p.coverData,
        ...p.tracks.map((t) => t.cover).whereType<String>(),
      ].toSet().take(4).toList();
      items.add(_playlistCard(
        title: p.name,
        subtitle: '${p.tracks.length} треков',
        covers: covers,
        fg: fg,
        muted: muted,
        card: card,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _openedPlaylistId = p.id);
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          showModalBottomSheet(
            context: context,
            backgroundColor: const Color(0xFF14151A),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined, color: Colors.white),
                    title: const Text('Переименовать', style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _renamePlaylistDialog(p);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    title: Text('Удалить «${p.name}»', style: const TextStyle(color: Colors.redAccent)),
                    onTap: () {
                      Navigator.pop(ctx);
                      store.deletePlaylist(p.id);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ));
    }

    if (items.isEmpty) {
      return _buildEmptyDuck(fg, muted);
    }

    return GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 178),
      crossAxisSpacing: 14,
      mainAxisSpacing: 16,
      childAspectRatio: 0.78,
      children: items,
    );
  }

  Widget _playlistCard({
    required String title,
    required String subtitle,
    required List<String> covers,
    bool isLikes = false,
    required Color fg,
    required Color muted,
    required Color card,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                color: card,
                child: isLikes && covers.isEmpty
                    ? Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFF4D6D), Color(0xFF7C3AED)],
                          ),
                        ),
                        child: const Center(child: Icon(Icons.favorite_rounded, color: Colors.white, size: 50)),
                      )
                    : covers.isEmpty
                        ? Center(child: Icon(Icons.music_note_rounded, color: muted, size: 42))
                        : covers.length < 4
                            ? NexoryCover(url: covers.first, fit: BoxFit.cover)
                            : GridView.count(
                                crossAxisCount: 2,
                                physics: const NeverScrollableScrollPhysics(),
                                children: covers.take(4).map((c) => NexoryCover(url: c, fit: BoxFit.cover)).toList(),
                              ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w700)),
          Text(subtitle, maxLines: 1, style: TextStyle(color: muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildPlaylistDetail(NexoryStore store, NexoryPlayer player, Color fg, Color muted, Color card) {
    final isLikes = _openedLikes;
    PlaylistModel? pl;
    if (!isLikes) {
      final matches = store.playlists.where((p) => p.id == _openedPlaylistId).toList();
      pl = matches.isNotEmpty ? matches.first : null;
    }
    final title = isLikes ? 'Любимые треки' : (pl?.name ?? 'Плейлист');
    final tracks = isLikes ? store.likes : (pl?.tracks ?? const <Track>[]);
    final heroCover = (pl?.coverData.isNotEmpty == true)
        ? pl!.coverData
        : (tracks.isNotEmpty ? tracks.first.cover : null);

    return GestureDetector(
      onHorizontalDragStart: (d) {
        if (d.globalPosition.dx < 64) setState(() => _detailDragging = true);
      },
      onHorizontalDragUpdate: (d) {
        if (_detailDragging) setState(() => _detailDragX = (_detailDragX + d.delta.dx).clamp(0.0, 260.0));
      },
      onHorizontalDragEnd: (d) {
        if (!_detailDragging) return;
        final v = d.primaryVelocity ?? 0;
        if (_detailDragX > 80 || v > 500) {
          HapticFeedback.lightImpact();
          setState(() {
            _openedLikes = false;
            _openedPlaylistId = null;
            _detailDragX = 0;
            _detailDragging = false;
          });
        } else {
          setState(() {
            _detailDragX = 0;
            _detailDragging = false;
          });
        }
      },
      child: AnimatedContainer(
        duration: _detailDragging ? Duration.zero : const Duration(milliseconds: 220),
        transform: Matrix4.translationValues(_detailDragX, 0, 0),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() {
                            _openedLikes = false;
                            _openedPlaylistId = null;
                          }),
                          icon: Icon(Icons.arrow_back_ios_new_rounded, color: fg, size: 20),
                        ),
                        const Spacer(),
                        if (!isLikes && pl != null)
                          IconButton(
                            onPressed: () => _renamePlaylistDialog(pl!),
                            icon: Icon(Icons.edit_outlined, color: muted, size: 20),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: isLikes && heroCover == null
                                ? Container(
                                    width: 84,
                                    height: 84,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(colors: [Color(0xFFFF4D6D), Color(0xFF7C3AED)]),
                                    ),
                                    child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 36),
                                  )
                                : NexoryCover(url: heroCover, width: 84, height: 84, borderRadius: BorderRadius.circular(18)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: store.headingStyle(21)),
                                const SizedBox(height: 4),
                                Text('${tracks.length} треков', style: TextStyle(color: muted, fontSize: 13)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: fg,
                                  foregroundColor: store.bgColor,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                ),
                                onPressed: tracks.isEmpty
                                    ? null
                                    : () => player.playQueue(tracks, startIndex: 0, contextLabel: title),
                                icon: SolarIcon('play-bold', size: 17, color: store.bgColor),
                                label: const Text('Слушать', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: fg,
                                  side: BorderSide(color: fg.withValues(alpha: 0.18)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                ),
                                onPressed: tracks.isEmpty
                                    ? null
                                    : () {
                                        final shuffled = List<Track>.from(tracks)..shuffle(math.Random());
                                        player.playQueue(shuffled, startIndex: 0, contextLabel: title);
                                      },
                                icon: SolarIcon('shuffle-linear', size: 17, color: fg),
                                label: const Text('Перемешать', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (tracks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyDuck(fg, muted, title: 'Пока пусто', sub: 'Добавляй треки из поиска или Моей волны'),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final tr = tracks[i];
                    final active = player.currentTrack?.key == tr.key;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                      leading: NexoryCover(url: tr.cover, width: 46, height: 46, borderRadius: BorderRadius.circular(11)),
                      title: Text(
                        tr.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: active ? const Color(0xFF1ED760) : fg,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: Text(tr.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12.5)),
                      trailing: IconButton(
                        icon: Icon(Icons.more_horiz_rounded, color: muted),
                        onPressed: () => showTrackContextMenu(context, tr),
                      ),
                      onTap: () => player.playQueue(tracks, startIndex: i, contextLabel: title),
                    );
                  },
                  childCount: tracks.length,
                ),
              ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 175)),
          ],
        ),
      ),
    );
  }

  Widget _buildImportTab(NexoryStore store, Color fg, Color muted, Color card) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 178),
      children: [
        Row(
          children: [
            Expanded(child: _modeBtn(0, 'По ссылке', fg, card)),
            const SizedBox(width: 8),
            Expanded(child: _modeBtn(1, 'Списком текста', fg, card)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: fg.withValues(alpha: 0.07)),
          ),
          child: _importMode == 0
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Импорт плейлиста по ссылке', style: store.headingStyle(16)),
                    const SizedBox(height: 6),
                    Text(
                      'Поддерживаются Яндекс Музыка, YouTube Music (без ключей!), Spotify, Deezer, SoundCloud и VK.',
                      style: TextStyle(color: muted, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _urlCtrl,
                      style: TextStyle(color: fg, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'https://music.youtube.com/playlist?list=... или Яндекс / Spotify',
                        hintStyle: TextStyle(color: muted, fontSize: 13),
                        filled: true,
                        fillColor: fg.withValues(alpha: 0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: fg,
                          foregroundColor: store.bgColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _importing ? null : _doImportUrl,
                        child: _importing
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: store.bgColor))
                            : const Text('Импортировать', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Импорт списком треков', style: store.headingStyle(16)),
                    const SizedBox(height: 6),
                    Text(
                      'Вставь треки построчно (Исполнитель - Название) — Nexory сам найдёт их и соберёт плейлист.',
                      style: TextStyle(color: muted, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _textNameCtrl,
                      style: TextStyle(color: fg, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Название плейлиста',
                        hintStyle: TextStyle(color: muted, fontSize: 13),
                        filled: true,
                        fillColor: fg.withValues(alpha: 0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _textListCtrl,
                      maxLines: 6,
                      style: TextStyle(color: fg, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Пошлая Молли - Нон стоп\nThe Weeknd - Blinding Lights\n...',
                        hintStyle: TextStyle(color: muted, fontSize: 13),
                        filled: true,
                        fillColor: fg.withValues(alpha: 0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: fg,
                          foregroundColor: store.bgColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _importing ? null : _doImportText,
                        child: _importing
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: store.bgColor))
                            : const Text('Найти и создать плейлист', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
        ),
        if (_importStatus != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (_importOk ? const Color(0xFF1ED760) : Colors.redAccent).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _importStatus!,
              style: TextStyle(color: _importOk ? const Color(0xFF4ADE80) : Colors.redAccent, fontSize: 13),
            ),
          ),
        ],
      ],
    );
  }

  Widget _modeBtn(int idx, String label, Color fg, Color card) {
    final active = _importMode == idx;
    final onFg = fg == Colors.white ? Colors.black : Colors.white;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _importMode = idx);
      },
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? fg : card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label, style: TextStyle(color: active ? onFg : fg, fontSize: 13, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _tabPill(int idx, String label, Color fg, Color card) {
    final active = _tab == idx;
    final onFg = fg == Colors.white ? Colors.black : Colors.white;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _tab = idx);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? fg : card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: fg.withValues(alpha: active ? 0.0 : 0.07)),
        ),
        child: Text(label, style: TextStyle(color: active ? onFg : fg, fontSize: 13, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildEmptyDuck(Color fg, Color muted, {String title = 'Медиатека пуста', String sub = 'Лайкай треки или импортируй плейлист по ссылке'}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 120, left: 28, right: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 112,
              height: 112,
              child: Lottie.asset('assets/dotify/duck.json', repeat: true, errorBuilder: (_, __, ___) => Icon(Icons.music_off_rounded, size: 54, color: muted)),
            ),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(sub, textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
