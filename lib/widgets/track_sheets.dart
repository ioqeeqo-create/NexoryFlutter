import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../screens/artist_screen.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import 'nexory_cover.dart';
import 'solar_icon.dart';

void openArtistPage(BuildContext context, {String id = '', required String name, String source = '', String? avatar}) {
  if (name.trim().isEmpty || name.trim() == '—') return;
  Navigator.of(context).push(
    CupertinoPageRoute(
      builder: (_) => ArtistScreen(
        artistId: id,
        artistName: name,
        source: source,
        initialAvatar: avatar,
      ),
    ),
  );
}

void openPlaylistModalScreen(BuildContext context, PlaylistModel collection, {bool allowSaveToLibrary = true}) {
  Navigator.of(context).push(
    CupertinoPageRoute(
      builder: (_) => _CollectionDetailScreen(
        collection: collection,
        allowSaveToLibrary: allowSaveToLibrary,
      ),
    ),
  );
}

void showPickPlaylistSheet(BuildContext context, Track? track) {
  if (track == null) return;
  final store = context.read<NexoryStore>();
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF131418),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Добавить в плейлист', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (store.playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Сначала создай плейлист в Медиатеке', style: TextStyle(color: Colors.white54)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView(
                    shrinkWrap: true,
                    children: store.playlists.map((p) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: NexoryCover(
                          url: p.coverData.isNotEmpty
                              ? p.coverData
                              : (p.tracks.isNotEmpty ? p.tracks.first.cover : null),
                          width: 44,
                          height: 44,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        title: Text(p.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        subtitle: Text('${p.tracks.length} треков', style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
                        onTap: () {
                          store.addTrackToPlaylist(p.id, track);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Добавлено в «${p.name}»')),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

void showTrackContextMenu(BuildContext context, Track track) {
  HapticFeedback.mediumImpact();
  final store = context.read<NexoryStore>();
  final player = context.read<NexoryPlayer>();
  final liked = store.isLiked(track);

  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF131418),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  NexoryCover(url: track.cover, width: 48, height: 48, borderRadius: BorderRadius.circular(12)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: track.sourceColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      track.sourceBadge,
                      style: TextStyle(color: track.sourceColor, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: Colors.white10, height: 1),
              _menuTile(Icons.queue_play_next_rounded, 'Слушать следующим', () {
                Navigator.pop(ctx);
                player.playNext(track);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Добавлено следующим в очередь')));
              }),
              _menuTile(Icons.playlist_add_rounded, 'Добавить в очередь', () {
                Navigator.pop(ctx);
                player.addToQueue([track]);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Добавлено в очередь')));
              }),
              _menuTile(Icons.auto_awesome_rounded, 'Волна по треку (похожие)', () {
                Navigator.pop(ctx);
                player.startWaveByTrack(track);
              }),
              _menuTile(Icons.person_outline_rounded, 'Перейти к исполнителю', () {
                Navigator.pop(ctx);
                openArtistPage(
                  context,
                  id: track.artistId ?? '',
                  name: track.artist.split(',').first.trim(),
                  source: track.source,
                  avatar: track.cover,
                );
              }),
              _menuTile(
                Icons.explicit_rounded,
                'Найти без цензуры (SC / VK / DZ)',
                () async {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ищем оригинал без цензуры...')),
                  );
                  try {
                    final src = await player.findAndPlayUncensored(track);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Включён оригинал без цензуры ($src)')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                      );
                    }
                  }
                },
                color: const Color(0xFFFB7185),
              ),
              _menuTile(Icons.add_circle_outline_rounded, 'Добавить в плейлист', () {
                Navigator.pop(ctx);
                showPickPlaylistSheet(context, track);
              }),
              _menuTile(
                liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                liked ? 'Убрать из любимых' : 'В любимые',
                () {
                  Navigator.pop(ctx);
                  store.toggleLike(track);
                },
                color: liked ? const Color(0xFFFF4D6D) : Colors.white,
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _menuTile(IconData icon, String label, VoidCallback onTap, {Color color = Colors.white}) {
  return ListTile(
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: Icon(icon, color: color, size: 22),
    title: Text(label, style: TextStyle(color: color, fontSize: 14.5, fontWeight: FontWeight.w500)),
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
  );
}

void showQueueBottomSheet(BuildContext context) {
  HapticFeedback.mediumImpact();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF111216),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) {
          return Consumer<NexoryPlayer>(
            builder: (context, p, _) {
              return Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.queueContext,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${p.queue.length} треков · перетащи для смены порядка',
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white10, height: 1),
                  Expanded(
                    child: p.queue.isEmpty
                        ? const Center(
                            child: Text('Очередь пуста', style: TextStyle(color: Colors.white54)),
                          )
                        : ReorderableListView.builder(
                            scrollController: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                            itemCount: p.queue.length,
                            onReorder: p.reorderQueue,
                            itemBuilder: (_, i) {
                              final tr = p.queue[i];
                              final isCur = i == p.currentIndex;
                              return Dismissible(
                                key: ValueKey('${tr.key}_$i'),
                                direction: isCur ? DismissDirection.none : DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                ),
                                onDismissed: (_) => p.removeFromQueueAt(i),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isCur ? Colors.white.withValues(alpha: 0.09) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                                    leading: NexoryCover(
                                      url: tr.cover,
                                      width: 44,
                                      height: 44,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    title: Text(
                                      tr.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isCur ? const Color(0xFF1ED760) : Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    subtitle: Text(
                                      tr.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white54, fontSize: 12.5),
                                    ),
                                    trailing: const Icon(Icons.drag_handle_rounded, color: Colors.white30, size: 20),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      p.jumpToQueueIndex(i);
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

class _CollectionDetailScreen extends StatelessWidget {
  final PlaylistModel collection;
  final bool allowSaveToLibrary;

  const _CollectionDetailScreen({
    required this.collection,
    required this.allowSaveToLibrary,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final cover = collection.coverData.isNotEmpty
        ? collection.coverData
        : (collection.tracks.isNotEmpty ? collection.tracks.first.cover : null);

    return Scaffold(
      backgroundColor: store.bgColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: store.bgColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NexoryCover(url: cover, fit: BoxFit.cover),
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.25),
                            store.bgColor,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 42),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: NexoryCover(url: cover, width: 168, height: 168, borderRadius: BorderRadius.circular(22)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(collection.name, style: store.headingStyle(22)),
                  const SizedBox(height: 4),
                  Text('${collection.tracks.length} треков', style: TextStyle(color: muted, fontSize: 13.5)),
                  const SizedBox(height: 14),
                  Row(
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
                            onPressed: collection.tracks.isEmpty
                                ? null
                                : () => player.playQueue(collection.tracks, startIndex: 0, contextLabel: collection.name),
                            icon: SolarIcon('play-bold', size: 18, color: store.bgColor),
                            label: const Text('Слушать', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (allowSaveToLibrary)
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: fg,
                              side: BorderSide(color: fg.withValues(alpha: 0.2)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                            ),
                            onPressed: () {
                              store.addPlaylist(collection.name, tracks: collection.tracks, coverData: cover ?? '');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Сохранено в Медиатеку: «${collection.name}»')),
                              );
                            },
                            child: const Text('Сохранить'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) {
                final tr = collection.tracks[i];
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
                  onTap: () => player.playQueue(collection.tracks, startIndex: i, contextLabel: collection.name),
                );
              },
              childCount: collection.tracks.length,
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 48)),
        ],
      ),
    );
  }
}

Future<void> openAlbumBySummary(BuildContext context, AlbumSummary album) async {
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Загружаем альбом...'), duration: Duration(milliseconds: 900)));
  try {
    final pl = await context.read<NexoryApi>().getAlbumTracks(album.id, album.source);
    if (context.mounted) openPlaylistModalScreen(context, pl);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }
}

Future<void> openPlaylistBySummary(BuildContext context, PlaylistSummary summary) async {
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Загружаем плейлист...'), duration: Duration(milliseconds: 900)));
  try {
    final pl = await context.read<NexoryApi>().getPlaylistTracks(
          summary.id,
          summary.source,
          ownerUid: summary.ownerUid,
          kind: summary.kind,
        );
    if (context.mounted) openPlaylistModalScreen(context, pl);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }
}
