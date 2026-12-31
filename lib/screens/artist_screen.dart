import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/solar_icon.dart';
import '../widgets/track_sheets.dart';

class ArtistScreen extends StatefulWidget {
  final String artistId;
  final String artistName;
  final String source;
  final String? initialAvatar;

  const ArtistScreen({
    super.key,
    required this.artistId,
    required this.artistName,
    required this.source,
    this.initialAvatar,
  });

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  ArtistDetail? _detail;
  bool _loading = true;
  bool _expandedTracks = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final info = await context.read<NexoryApi>().getArtistInfo(
            id: widget.artistId,
            name: widget.artistName,
            source: widget.source,
          );
      if (mounted) setState(() => _detail = info);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmtCount(int n) {
    if (n <= 0) return '';
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1).replaceAll('.0', '')} млн';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1).replaceAll('.0', '')} тыс.';
    return '$n';
  }

  String _srcLabel(String s) {
    switch (Track.normalizeSource(s)) {
      case 'spotify':
        return 'Spotify';
      case 'deezer':
        return 'Deezer';
      case 'soundcloud':
        return 'SoundCloud';
      case 'vk':
        return 'VK Музыка';
      default:
        return 'Яндекс Музыка';
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    final name = _detail?.name ?? widget.artistName;
    final avatar = _detail?.avatar ?? widget.initialAvatar;
    final src = _detail?.source ?? widget.source;
    final isSub = store.isSubscribedArtist(name, id: _detail?.id ?? widget.artistId, source: src);
    final popular = _detail?.popular ?? const <Track>[];
    final shownTracks = _expandedTracks ? popular : popular.take(6).toList();
    final albums = _detail?.albums ?? const <AlbumSummary>[];
    final related = _detail?.related ?? const <ArtistSummary>[];

    final statsParts = <String>[];
    if ((_detail?.listeners ?? 0) > 0) statsParts.add('${_fmtCount(_detail!.listeners)} слушателей');
    if ((_detail?.followers ?? 0) > 0) statsParts.add('${_fmtCount(_detail!.followers)} подписчиков');

    return Scaffold(
      backgroundColor: store.bgColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            backgroundColor: store.bgColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (avatar != null && avatar.isNotEmpty)
                    NexoryCover(url: avatar, fit: BoxFit.cover)
                  else
                    Container(color: card),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.48, 1.0],
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.black.withValues(alpha: 0.15),
                          store.bgColor,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                          ),
                          child: Text(
                            _srcLabel(src),
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: store.headingStyle(28, color: Colors.white),
                              ),
                            ),
                            if (_detail?.verified == true) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.verified_rounded, color: Color(0xFF38BDF8), size: 24),
                            ],
                          ],
                        ),
                        if (statsParts.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            statsParts.join(' · '),
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Action Row: Play / Queue / Subscribe
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: fg,
                          foregroundColor: store.bgColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        onPressed: popular.isEmpty
                            ? null
                            : () {
                                HapticFeedback.lightImpact();
                                player.playQueue(popular, startIndex: 0, contextLabel: name);
                              },
                        icon: SolarIcon('play-bold', size: 18, color: store.bgColor),
                        label: const Text('Слушать', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: fg,
                        backgroundColor: isSub ? fg.withValues(alpha: 0.14) : Colors.transparent,
                        side: BorderSide(color: fg.withValues(alpha: isSub ? 0.4 : 0.18)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        final summary = _detail?.toSummary() ??
                            ArtistSummary(id: widget.artistId, source: src, name: name, avatar: avatar);
                        final nowSub = store.toggleSubscribeArtist(summary);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(nowSub ? 'Подписка на $name' : 'Отписка от $name')),
                        );
                      },
                      child: Text(isSub ? 'В подписках ✓' : 'Подписаться', style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: card,
                      foregroundColor: fg,
                    ),
                    onPressed: popular.isEmpty
                        ? null
                        : () {
                            HapticFeedback.lightImpact();
                            player.addToQueue(popular);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Добавлено в очередь: ${popular.length} треков')),
                            );
                          },
                    icon: const Icon(Icons.playlist_add_rounded, size: 22),
                  ),
                ],
              ),
            ),
          ),

          if (_loading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (_error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center),
              ),
            )
          else ...[
            if ((_detail?.genres ?? []).isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _detail!.genres.map((g) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: fg.withValues(alpha: 0.08)),
                        ),
                        child: Text(g, style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600)),
                      );
                    }).toList(),
                  ),
                ),
              ),

            // Popular tracks
            if (popular.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
                  child: Row(
                    children: [
                      Text('Популярное', style: store.headingStyle(18)),
                      const Spacer(),
                      if (popular.length > 6)
                        TextButton(
                          onPressed: () => setState(() => _expandedTracks = !_expandedTracks),
                          child: Text(_expandedTracks ? 'Свернуть' : 'Все (${popular.length})', style: TextStyle(color: muted)),
                        ),
                    ],
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final tr = shownTracks[i];
                    final active = player.currentTrack?.key == tr.key;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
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
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: fg.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('E', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w800)),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        tr.album?.isNotEmpty == true ? tr.album! : tr.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 12.5),
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.more_horiz_rounded, color: muted),
                        onPressed: () => showTrackContextMenu(context, tr),
                      ),
                      onTap: () => player.playQueue(popular, startIndex: i, contextLabel: name),
                    );
                  },
                  childCount: shownTracks.length,
                ),
              ),
            ],

            // Albums carousel
            if (albums.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                  child: Text('Альбомы и синглы', style: store.headingStyle(18)),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 204,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    itemCount: albums.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final al = albums[i];
                      return GestureDetector(
                        onTap: () => openAlbumBySummary(context, al),
                        child: SizedBox(
                          width: 146,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NexoryCover(url: al.cover, width: 146, height: 146, borderRadius: BorderRadius.circular(18)),
                              const SizedBox(height: 8),
                              Text(al.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13.5)),
                              Text(al.year.isNotEmpty ? al.year : 'Релиз', maxLines: 1, style: TextStyle(color: muted, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],

            // Related artists (1:1 circular Dotify cards)
            if (related.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                  child: Text('Похожие исполнители', style: store.headingStyle(18)),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 158,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    itemCount: related.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final ra = related[i];
                      return GestureDetector(
                        onTap: () => openArtistPage(context, id: ra.id, name: ra.name, source: ra.source, avatar: ra.avatar),
                        child: SizedBox(
                          width: 108,
                          child: Column(
                            children: [
                              ClipOval(
                                child: NexoryCover(url: ra.avatar, width: 100, height: 100, borderRadius: BorderRadius.circular(999)),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ra.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],

          const SliverPadding(padding: EdgeInsets.only(bottom: 60)),
        ],
      ),
    );
  }
}
