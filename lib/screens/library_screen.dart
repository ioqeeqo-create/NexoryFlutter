import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0: Все, 1: Плейлисты, 2: Импорт
  String _filter = 'all'; // 'all' | 'likes' | 'playlists'
  bool _newestFirst = true;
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

    return SafeArea(
      bottom: false,
      child: Column(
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
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 170),
                        children: [
                          if (showLikes && store.likes.isNotEmpty)
                            _playlistTile(
                              title: 'Любимые треки',
                              subtitle: '${store.likes.length} треков',
                              cover: store.likes.first.cover,
                              fg: fg,
                              muted: muted,
                              card: card,
                              onTap: () => player.playQueue(store.likes, startIndex: 0),
                            ),
                          if (showPls)
                            ...pls.map((p) => _playlistTile(
                                  title: p.name,
                                  subtitle: '${p.tracks.length} треков',
                                  cover: p.tracks.isNotEmpty ? p.tracks.first.cover : null,
                                  fg: fg,
                                  muted: muted,
                                  card: card,
                                  onTap: () {
                                    if (p.tracks.isNotEmpty) {
                                      player.playQueue(p.tracks, startIndex: 0);
                                    }
                                  },
                                  onDelete: () => store.deletePlaylist(p.id),
                                )),
                        ],
                      )),
          ),
        ],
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

  Widget _playlistTile({
    required String title,
    required String subtitle,
    String? cover,
    required Color fg,
    required Color muted,
    required Color card,
    required VoidCallback onTap,
    VoidCallback? onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: (cover != null && cover.isNotEmpty)
                    ? Image.network(cover, width: 52, height: 52, fit: BoxFit.cover)
                    : Container(
                        width: 52,
                        height: 52,
                        color: Colors.white10,
                        child: Image.asset('assets/images/nexory-icon.png'),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
                    Text(subtitle, style: TextStyle(color: muted, fontSize: 13)),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, color: muted, size: 20),
                ),
            ],
          ),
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
