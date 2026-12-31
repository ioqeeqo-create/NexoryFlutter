import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/dotify_icons.dart';
import '../widgets/halftone_cover.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/solar_icon.dart';
import '../widgets/track_sheets.dart';
import '../widgets/wave_dot_matrix.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenSearch;
  const HomeScreen({super.key, required this.onOpenSearch});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Track> _forYou = [];
  List<Track> _charts = [];
  bool _loadingFeed = false;
  int _recentPage = 0;
  final PageController _recentPager = PageController(viewportFraction: 0.94);

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  @override
  void dispose() {
    _recentPager.dispose();
    super.dispose();
  }

  Future<void> _loadFeed() async {
    if (_loadingFeed) return;
    setState(() => _loadingFeed = true);
    final api = context.read<NexoryApi>();
    try {
      final results = await Future.wait([
        api.fetchForYou().catchError((_) => <Track>[]),
        api.fetchCharts().catchError((_) => <Track>[]),
      ]);
      if (mounted) {
        setState(() {
          _forYou = results[0];
          _charts = results[1];
        });
      }
    } finally {
      if (mounted) setState(() => _loadingFeed = false);
    }
  }

  String _waveHeadline(String moodId) {
    switch (moodId) {
      case 'energetic':
        return 'Заряд энергии\nиз ваших жанров';
      case 'calm':
        return 'Спокойные треки\nдля отдыха';
      case 'happy':
        return 'Светлое из\nваших жанров';
      case 'sad':
        return 'Лиричное под\nнастроение';
      case 'focus':
        return 'Ритм для\nфокуса и дел';
      default:
        final h = DateTime.now().hour;
        if (h >= 0 && h < 6) return 'Тихие песни\nдля ночи';
        if (h < 12) return 'Доброе утро,\nзвуки для вас';
        if (h < 18) return 'Светлое из\nваших жанров';
        return 'Добрый вечер,\nзвуки для вас';
    }
  }

  WaveMoodOption _currentMood(String id) {
    return kWaveMoods.firstWhere((m) => m.id == id, orElse: () => kWaveMoods.first);
  }

  String _fmtMs(int? ms) {
    final sec = (ms ?? 0) ~/ 1000;
    if (sec <= 0) return '';
    final m = sec ~/ 60;
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _openWaveSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111114),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Consumer<NexoryStore>(
          builder: (context, store, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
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
                    const SizedBox(height: 16),
                    Text('Мой вкус', style: store.headingStyle(20, color: Colors.white)),
                    const SizedBox(height: 14),
                    const Text('Настроение', style: TextStyle(color: Colors.white54, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kWaveMoods.map((m) {
                        final active = store.waveMood == m.id;
                        return ChoiceChip(
                          label: Text(m.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1B1B1F),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          labelStyle: TextStyle(
                            color: active ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.waveMood = m.id);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text('Характер', style: TextStyle(color: Colors.white54, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: kWaveDiversities.map((d) {
                        final active = store.waveDiversity == d.id;
                        return ChoiceChip(
                          label: Text(d.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1B1B1F),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          labelStyle: TextStyle(
                            color: active ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.waveDiversity = d.id);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text('Язык треков', style: TextStyle(color: Colors.white54, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: kWaveLanguages.map((l) {
                        final active = store.waveLanguage == l.id;
                        return ChoiceChip(
                          label: Text(l.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1B1B1F),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          labelStyle: TextStyle(
                            color: active ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.waveLanguage = l.id);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          context.read<NexoryPlayer>().startMyWave(resetSession: true);
                        },
                        child: const Text('Обновить волну', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openAllRecent(BuildContext context, List<Track> recent) {
    if (recent.isEmpty) return;
    openPlaylistModalScreen(
      context,
      PlaylistModel(id: 'recent_all', name: 'Недавнее', tracks: recent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;
    final mood = _currentMood(store.waveMood);

    final forYouPool = _forYou.isNotEmpty
        ? _forYou
        : (store.likes.isNotEmpty ? store.likes : _charts);
    final recentList = store.recent.take(20).toList();
    final recentPages = <List<Track>>[];
    for (int i = 0; i < recentList.length; i += 4) {
      recentPages.add(recentList.sublist(i, (i + 4).clamp(0, recentList.length)));
    }

    final releases = _charts.take(12).toList();
    final niche = _charts.length > 8
        ? _charts.skip(8).take(12).toList()
        : (forYouPool.length > 6 ? forYouPool.skip(6).take(10).toList() : forYouPool);

    final anchorTrack = store.recent.isNotEmpty
        ? store.recent.first
        : (forYouPool.isNotEmpty ? forYouPool.first : null);

    // Unique artists from feed for "Похоже на ..." circular cards
    final seenArtists = <String>{};
    final similarArtists = <Track>[];
    for (final t in [...forYouPool, ..._charts]) {
      final a = t.artist.split(',').first.trim();
      if (a.isNotEmpty && seenArtists.add(a.toLowerCase())) {
        similarArtists.add(t);
      }
      if (similarArtists.length >= 6) break;
    }

    final mixSubtitleForYou = forYouPool.isNotEmpty
        ? '${forYouPool.take(2).map((t) => t.artist.split(',').first).join(', ')} и ещё ${forYouPool.length}'
        : 'Подборка под ваш вкус';
    final mixSubtitleDiscover = _charts.isNotEmpty
        ? '${_charts.take(2).map((t) => t.artist.split(',').first).join(', ')} и ещё ${_charts.length}'
        : 'Новые треки и открытия';
    final mixSubtitleByTrack = anchorTrack != null
        ? '${anchorTrack.title}, ${anchorTrack.artist}'
        : 'Волна по последнему треку';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _loadFeed,
        color: fg,
        backgroundColor: card,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 6, 0, 175),
          children: [
            // Minimal top-left Dotify-style brand emblem ONLY (frames 00:05, 00:11)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset('assets/images/nexory-icon.png', width: 32, height: 32),
                  ),
                ],
              ),
            ),

            // Giant dense 52x52 pure-white organic dot-matrix orb (matches Screenshot #2!)
            Center(
              child: WaveDotMatrix(
                isPlaying: player.isPlaying && player.isWaveMode,
                dotColor: fg,
                size: 334,
                onTap: () => player.startMyWave(),
                onLongPress: _openWaveSheet,
              ),
            ),

            // Wave Headline + "Мой вкус" on left, ♡ (Play/Pause) 💔 on right (only flanking when playing!)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _openWaveSheet,
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _waveHeadline(store.waveMood),
                            style: store.waveTitleStyle(29, height: 1.05),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            store.waveMood == 'default' ? 'Мой вкус' : 'Мой вкус · ${mood.label}',
                            style: TextStyle(color: muted, fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: (player.isPlaying && player.isWaveMode && player.currentTrack != null)
                        ? GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              store.toggleLike(player.currentTrack!);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              child: Icon(
                                store.isLiked(player.currentTrack) ? DotifyIcons.heartBold : DotifyIcons.heart,
                                size: 21,
                                color: store.isLiked(player.currentTrack) ? const Color(0xFFFF4D6D) : fg.withValues(alpha: 0.78),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      if (player.isWaveMode && player.currentTrack != null) {
                        player.togglePlay();
                      } else {
                        player.startMyWave();
                      }
                    },
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: fg,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: player.isLoading && player.isWaveMode
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: store.isLight ? Colors.white : Colors.black,
                                ),
                              )
                            : Icon(
                                (player.isPlaying && player.isWaveMode) ? DotifyIcons.pauseBold : DotifyIcons.playBold,
                                size: 24,
                                color: store.isLight ? Colors.white : Colors.black,
                              ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: (player.isPlaying && player.isWaveMode && player.currentTrack != null)
                        ? GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              player.next();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              child: SolarIcon(
                                'heart-broken-linear',
                                size: 21,
                                color: fg.withValues(alpha: 0.78),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),

            // Halftone LED Dot-Matrix Mix Cards Row ("Для вас", "Открытия", "Вкус по треку") — vid_a 00:00-00:01
            const SizedBox(height: 20),
            SizedBox(
              height: 204,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _mixCard(
                    title: 'Для вас',
                    subtitle: mixSubtitleForYou,
                    primaryCover: forYouPool.isNotEmpty ? (forYouPool.first.cover ?? '') : '',
                    secondaryCover: forYouPool.length > 1 ? (forYouPool[1].cover ?? '') : '',
                    fg: fg,
                    muted: muted,
                    card: card,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (forYouPool.isNotEmpty) {
                        player.playQueue(forYouPool, contextLabel: 'Для вас');
                      } else {
                        player.startMyWave();
                      }
                    },
                  ),
                  const SizedBox(width: 14),
                  _mixCard(
                    title: 'Открытия',
                    subtitle: mixSubtitleDiscover,
                    primaryCover: _charts.isNotEmpty ? (_charts.first.cover ?? '') : '',
                    secondaryCover: _charts.length > 1 ? (_charts[1].cover ?? '') : '',
                    fg: fg,
                    muted: muted,
                    card: card,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (_charts.isNotEmpty) {
                        player.playQueue(_charts, contextLabel: 'Открытия');
                      } else {
                        store.update(() => store.waveDiversity = 'discover');
                        player.startMyWave(resetSession: true);
                      }
                    },
                  ),
                  const SizedBox(width: 14),
                  _mixCard(
                    title: 'Вкус по треку',
                    subtitle: mixSubtitleByTrack,
                    primaryCover: anchorTrack?.cover ?? '',
                    secondaryCover: store.recent.length > 1 ? (store.recent[1].cover ?? '') : '',
                    layered: true,
                    fg: fg,
                    muted: muted,
                    card: card,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (anchorTrack != null) {
                        player.startWaveByTrack(anchorTrack);
                      } else {
                        player.startMyWave();
                      }
                    },
                  ),
                ],
              ),
            ),

            // "Недавнее >" with pagination dots & 4-row paged track columns (frames 00:08, 00:10, 00:15)
            if (recentPages.isNotEmpty) ...[
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _openAllRecent(context, recentList),
                      child: Row(
                        children: [
                          Text('Недавнее', style: store.headingStyle(21)),
                          const SizedBox(width: 4),
                          Icon(DotifyIcons.chevronRight, size: 19, color: muted),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (recentPages.length > 1)
                      Row(
                        children: List.generate(recentPages.length, (i) {
                          final active = i == _recentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(left: 4),
                            width: active ? 14 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: active ? fg : fg.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: (recentPages.first.length * 60.0).clamp(64.0, 244.0),
                child: PageView.builder(
                  controller: _recentPager,
                  itemCount: recentPages.length,
                  onPageChanged: (i) => setState(() => _recentPage = i),
                  itemBuilder: (_, pageIdx) {
                    final pageTracks = recentPages[pageIdx];
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Column(
                        children: pageTracks.map((tr) {
                          final globalIdx = recentList.indexOf(tr);
                          return _compactRecentRow(context, tr, recentList, globalIdx, fg, muted, store);
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
            ],

            // "Релизы" horizontal square cards (frames 00:10, 00:16)
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Релизы', style: store.headingStyle(21)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 198,
              child: releases.isEmpty
                  ? _loadingSquares(card)
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: releases.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final tr = releases[i];
                        return _squareTrackCard(
                          context,
                          tr,
                          fg,
                          muted,
                          card,
                          onTap: () => player.playQueue(releases, startIndex: i, contextLabel: 'Релизы'),
                        );
                      },
                    ),
            ),

            // "Похоже на [avatar] [Artist]" mixing square tracks & circular artist cards (frames 00:16, 00:18)
            if (similarArtists.isNotEmpty) ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text('Похоже на', style: store.headingStyle(21)),
                    const SizedBox(width: 8),
                    if (anchorTrack != null && (anchorTrack.cover ?? '').isNotEmpty) ...[
                      NexoryCover(
                        url: anchorTrack.cover,
                        width: 24,
                        height: 24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        anchorTrack?.artist.split(',').first ?? similarArtists.first.artist.split(',').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: store.headingStyle(21, color: muted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 198,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: similarArtists.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final tr = similarArtists[i];
                    final isArtistCard = i % 2 == 1;
                    if (isArtistCard) {
                      final artistName = tr.artist.split(',').first.trim();
                      return GestureDetector(
                        onTap: () => openArtistPage(
                          context,
                          name: artistName,
                          id: tr.artistId ?? '',
                          source: tr.source,
                          avatar: tr.cover,
                        ),
                        child: SizedBox(
                          width: 144,
                          child: Column(
                            children: [
                              NexoryCover(
                                url: tr.cover,
                                width: 144,
                                height: 144,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                artistName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Артист',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return _squareTrackCard(
                      context,
                      tr,
                      fg,
                      muted,
                      card,
                      onTap: () => player.playQueue(similarArtists, startIndex: i, contextLabel: 'Похожее'),
                    );
                  },
                ),
              ),
            ],

            // "Нишевое" horizontal square cards (frame 00:18)
            if (niche.isNotEmpty) ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Нишевое', style: store.headingStyle(21)),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 198,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: niche.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final tr = niche[i];
                    return _squareTrackCard(
                      context,
                      tr,
                      fg,
                      muted,
                      card,
                      onTap: () => player.playQueue(niche, startIndex: i, contextLabel: 'Нишевое'),
                    );
                  },
                ),
              ),
            ],

            // "Чарты / Треки" ranked list (exact match to vid_a 00:02–00:04!)
            if (_charts.isNotEmpty) ...[
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Чарты', style: store.headingStyle(21)),
                    const SizedBox(height: 2),
                    Text('Треки', style: TextStyle(color: muted, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: List.generate(_charts.take(10).length, (i) {
                    final tr = _charts[i];
                    final rank = tr.chartRank ?? (i + 1);
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        player.playQueue(_charts, startIndex: i, contextLabel: 'Чарты');
                      },
                      onLongPress: () => showTrackContextMenu(context, tr),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '$rank',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            NexoryCover(
                              url: tr.cover,
                              width: 46,
                              height: 46,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w600),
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
                            IconButton(
                              onPressed: () => showTrackContextMenu(context, tr),
                              icon: Icon(DotifyIcons.moreDotsBold, size: 16, color: muted),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 36),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _mixCard({
    required String title,
    required String subtitle,
    required String primaryCover,
    required String secondaryCover,
    required Color fg,
    required Color muted,
    required Color card,
    required VoidCallback onTap,
    bool layered = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: layered ? 212 : 192,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 138,
              width: layered ? 212 : 192,
              child: Stack(
                children: [
                  if (layered && secondaryCover.isNotEmpty)
                    Positioned(
                      right: 0,
                      top: 8,
                      bottom: 8,
                      width: 118,
                      child: Opacity(
                        opacity: 0.42,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: NexoryCover(url: secondaryCover, width: 118, height: 122),
                        ),
                      ),
                    ),
                  HalftoneCover(
                    url: primaryCover,
                    width: 192,
                    height: 138,
                    radius: 16,
                    halftone: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: muted, fontSize: 11.5, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }

  Widget _compactRecentRow(
    BuildContext context,
    Track tr,
    List<Track> list,
    int index,
    Color fg,
    Color muted,
    NexoryStore store,
  ) {
    final player = context.read<NexoryPlayer>();
    final dur = _fmtMs(tr.durationMs);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        player.playQueue(list, startIndex: index, contextLabel: 'Недавнее');
      },
      onLongPress: () => showTrackContextMenu(context, tr),
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            NexoryCover(
              url: tr.cover,
              width: 46,
              height: 46,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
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
                        child: Text(
                          tr.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                      ),
                    ],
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
              icon: Icon(DotifyIcons.moreDotsBold, size: 16, color: muted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 36),
            ),
          ],
        ),
      ),
    );
  }

  Widget _squareTrackCard(
    BuildContext context,
    Track tr,
    Color fg,
    Color muted,
    Color card, {
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      onLongPress: () => showTrackContextMenu(context, tr),
      child: SizedBox(
        width: 144,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NexoryCover(
              url: tr.cover,
              width: 144,
              height: 144,
              borderRadius: BorderRadius.circular(16),
            ),
            const SizedBox(height: 8),
            Text(
              tr.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 13.8, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                if (tr.explicit)
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('E', style: TextStyle(color: muted, fontSize: 9, fontWeight: FontWeight.w700)),
                  ),
                Expanded(
                  child: Text(
                    tr.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingSquares(Color card) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 144,
            height: 144,
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16)),
          ),
          const SizedBox(height: 8),
          Container(
            width: 96,
            height: 12,
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(6)),
          ),
        ],
      ),
    );
  }
}
