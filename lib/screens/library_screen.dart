import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/nexory_cover.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0: Все, 1: Плейлисты, 2: Импорт
  String _filter = 'all'; // 'all' | 'likes' | 'playlists'
  bool _newestFirst = true;
  String? _openedPlaylistId;
  bool _openedLikes = false;
  double _detailDragX = 0;
  bool _detailDragging = false;
  final _urlCtrl = TextEditingController();
  bool _importing = false;
  String? _importStatus;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _doImport() async {
    final link = _urlCtrl.text.trim();
    if (link.isEmpty) return;
    setState(() {
      _importing = true;
      _importStatus = null;
    });
    try {
      final pl = await context.read<NexoryApi>().importByLink(link);
      if (!mounted) return;
      context.read<NexoryStore>().addPlaylist(pl.name, tracks: pl.tracks);
      _urlCtrl.clear();
      setState(() {
        _importStatus = 'Импортировано: ${pl.name} (${pl.tracks.length} треков)';
        _tab = 1;
      });
    } catch (e) {
      setState(() => _importStatus = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _createPlaylistDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF15151A),
        title: const Text('Новый плейлист', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Название плейлиста', hintStyle: TextStyle(color: Colors.white38)),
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
            child: const Text('Создать', style: TextStyle(color: Colors.white)),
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

    final pls = _newestFirst ? store.playlists : store.playlists.reversed.toList();
    final showLikes = _filter == 'all' || _filter == 'likes';
    final showPls = _filter == 'all' || _filter == 'playlists';
    final hasAny = (showLikes && store.likes.isNotEmpty) || (showPls && pls.isNotEmpty);

    final inDetail = _openedLikes || _openedPlaylistId != null;
    return SafeArea(
      bottom: false,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final isDetail = child.key == const ValueKey('detail');
          final offset = isDetail
              ? Tween(begin: const Offset(0.18, 0), end: Offset.zero).animate(anim)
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Text('Медиатека', style: TextStyle(color: fg, fontSize: 28, fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(
                  onPressed: _createPlaylistDialog,
                  icon: Icon(Icons.add, color: fg, size: 26),
                ),
              ],
            ),
          ),

          // Large Dotify-style Tab Switchers
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _tabPill(0, 'Все', fg, card),
                const SizedBox(width: 8),
                _tabPill(1, 'Плейлисты', fg, card),
                const SizedBox(width: 8),
                _tabPill(2, 'Импорт', fg, card),
              ],
            ),
          ),
          const SizedBox(height: 10),

          if (_tab != 2)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _filterBtn(
                      'Фильтр: ${_filter == 'all' ? 'Все' : (_filter == 'likes' ? 'Любимые' : 'Плейлисты')}',
                      card,
                      fg,
                      () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _filter = _filter == 'all' ? 'likes' : (_filter == 'likes' ? 'playlists' : 'all');
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _filterBtn(
                      'Сорт: ${_newestFirst ? 'Новые' : 'Старые'}',
                      card,
                      fg,
                      () {
                        HapticFeedback.selectionClick();
                        setState(() => _newestFirst = !_newestFirst);
                      },
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),

          Expanded(
            child: _tab == 2
                ? _buildImportTab(fg, muted, card)
                : (!hasAny
                    ? _buildEmptyDuck(fg, muted)
                    : _buildPlaylistGrid(store, pls, showLikes, showPls, fg, muted, card)),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildPlaylistGrid(
    NexoryStore store,
    List<dynamic> pls,
    bool showLikes,
    bool showPls,
    Color fg,
    Color muted,
    Color card,
  ) {
    final items = <Widget>[];
    if (showLikes && store.likes.isNotEmpty) {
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
    if (showPls) {
      for (final p in pls) {
        final covers = (p.tracks as List)
            .map((t) => t.cover as String?)
            .whereType<String>()
            .toSet()
            .take(4)
            .toList();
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
              backgroundColor: const Color(0xFF15151A),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              builder: (ctx) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
    }

    return GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 170),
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
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: card,
                child: covers.length >= 4
                    ? GridView.count(
                        crossAxisCount: 2,
                        physics: const NeverScrollableScrollPhysics(),
                        children: covers
                            .take(4)
                            .map((c) => NexoryCover(url: c, fit: BoxFit.cover))
                            .toList(),
                      )
                    : (covers.isNotEmpty
                        ? NexoryCover(url: covers.first, fit: BoxFit.cover)
                        : Center(
                            child: Icon(
                              isLikes ? Icons.favorite : Icons.music_note_rounded,
                              color: fg.withValues(alpha: 0.4),
                              size: 42,
                            ),
                          )),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaylistDetail(
    NexoryStore store,
    NexoryPlayer player,
    Color fg,
    Color muted,
    Color card,
  ) {
    final pl = _openedLikes
        ? null
        : store.playlists.where((p) => p.id == _openedPlaylistId).firstOrNull;
    final title = _openedLikes ? 'Любимые треки' : (pl?.name ?? 'Плейлист');
    final tracks = _openedLikes ? store.likes : (pl?.tracks ?? const []);
    final cover = tracks.isNotEmpty ? tracks.first.cover : null;

    return GestureDetector(
      onHorizontalDragStart: (_) => setState(() => _detailDragging = true),
      onHorizontalDragUpdate: (d) {
        if (d.delta.dx > 0 || _detailDragX > 0) {
          setState(() => _detailDragX = (_detailDragX + d.delta.dx).clamp(0.0, 360.0));
        }
      },
      onHorizontalDragEnd: (d) {
        final vel = d.primaryVelocity ?? 0;
        if (_detailDragX > 95 || vel > 480) {
          HapticFeedback.lightImpact();
          setState(() {
            _detailDragging = false;
            _detailDragX = 0;
            _openedLikes = false;
            _openedPlaylistId = null;
          });
        } else {
          setState(() {
            _detailDragging = false;
            _detailDragX = 0;
          });
        }
      },
      child: AnimatedContainer(
        duration: _detailDragging ? Duration.zero : const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_detailDragX, 0, 0),
        child: Column(
          children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _openedLikes = false;
                  _openedPlaylistId = null;
                }),
                icon: Icon(Icons.arrow_back_ios_new, color: fg, size: 20),
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 170),
            children: [
              Row(
                children: [
                  NexoryCover(
                    url: cover,
                    width: 84,
                    height: 84,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 19, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('${tracks.length} треков', style: TextStyle(color: muted, fontSize: 13.5)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: fg,
                                foregroundColor: fg == Colors.white ? Colors.black : Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                              ),
                              onPressed: tracks.isEmpty ? null : () => player.playQueue(tracks, startIndex: 0),
                              child: const Text('Слушать', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: card,
                                foregroundColor: fg,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              ),
                              onPressed: tracks.isEmpty
                                  ? null
                                  : () {
                                      final shuffled = [...tracks]..shuffle();
                                      player.playQueue(shuffled, startIndex: 0);
                                    },
                              child: const Text('Перемешать'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (tracks.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: Center(child: Text('В плейлисте пока нет треков', style: TextStyle(color: muted))),
                )
              else
                ...List.generate(tracks.length, (i) {
                  final tr = tracks[i];
                  final active = player.currentTrack?.key == tr.key;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    leading: NexoryCover(
                      url: tr.cover,
                      width: 48,
                      height: 48,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    title: Text(
                      tr.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: active ? const Color(0xFFFF4D6D) : fg, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      tr.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    onTap: () => player.playQueue(tracks, startIndex: i),
                  );
                }),
            ],
          ),
        ),
      ],
    ),
    ),
    );
  }

  Widget _tabPill(int idx, String label, Color fg, Color card) {
    final active = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _tab = idx);
        },
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? fg : card,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterBtn(String text, Color card, Color fg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Widget _buildEmptyDuck(Color fg, Color muted) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 130,
              height: 130,
              child: Lottie.asset('assets/dotify/duck.json'),
            ),
            const SizedBox(height: 12),
            Text('Пока пусто', style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Лайкни трек или импортируй плейлист', style: TextStyle(color: muted, fontSize: 13.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildImportTab(Color fg, Color muted, Color card) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 170),
      children: [
        // Radial Orbit around figure.png
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 156,
                height: 156,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: fg.withValues(alpha: 0.12)),
                ),
              ),
              Image.asset('assets/dotify/figure.png', width: 92, height: 92),
              _orbitBadge(-math.pi / 2, 'assets/images/source-yandex-music.png'),
              _orbitBadge(math.pi / 6, 'assets/images/source-vk.png'),
              _orbitBadge(5 * math.pi / 6, 'assets/images/source-soundcloud.png'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _urlCtrl,
          style: TextStyle(color: fg),
          decoration: InputDecoration(
            hintText: 'Ссылка на плейлист Яндекс / VK',
            hintStyle: TextStyle(color: muted),
            filled: true,
            fillColor: card,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: fg,
              foregroundColor: fg == Colors.white ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _importing ? null : _doImport,
            child: _importing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Импортировать плейлист', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
        if (_importStatus != null) ...[
          const SizedBox(height: 12),
          Text(_importStatus!, style: TextStyle(color: muted, fontSize: 13.5), textAlign: TextAlign.center),
        ],
      ],
    );
  }

  Widget _orbitBadge(double angle, String asset) {
    const r = 78.0;
    return Transform.translate(
      offset: Offset(r * math.cos(angle), r * math.sin(angle)),
      child: Container(
        width: 38,
        height: 38,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xFF18181E),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: ClipOval(child: Image.asset(asset, fit: BoxFit.cover)),
      ),
    );
  }
}
