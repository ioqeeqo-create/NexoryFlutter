import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/seekbar_widget.dart';
import '../widgets/solar_icon.dart';
import '../widgets/track_sheets.dart';

class FullPlayerScreen extends StatefulWidget {
  final VoidCallback onAddToPlaylist;
  const FullPlayerScreen({super.key, required this.onAddToPlaylist});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> with TickerProviderStateMixin {
  late final AnimationController _vinylCtrl;
  late final AnimationController _bgCtrl;
  final ScrollController _lyricsScroll = ScrollController();
  int _lastLyricIdx = -1;
  bool _showLyrics = false;
  double _dragY = 0;
  bool _isDragging = false;
  double _coverSwipeX = 0;

  @override
  void initState() {
    super.initState();
    _vinylCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  }

  @override
  void dispose() {
    _lyricsScroll.dispose();
    _vinylCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _openSleepSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121318),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) {
        return Consumer<NexoryPlayer>(
          builder: (ctx, p, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                    Row(
                      children: [
                        const Text('Таймер сна и скорость', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        if (p.sleepMode != 'off')
                          TextButton(
                            onPressed: () {
                              p.cancelSleepTimer();
                              Navigator.pop(ctx);
                            },
                            child: const Text('Выключить', style: TextStyle(color: Color(0xFFF87171))),
                          ),
                      ],
                    ),
                    Text(
                      p.sleepMode == 'off'
                          ? 'Плавное затухание громкости за 10 секунд до паузы'
                          : 'Активен: ${p.sleepLabel}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final mins in [10, 15, 30, 45, 60])
                          ChoiceChip(
                            label: Text('$mins мин'),
                            selected: false,
                            backgroundColor: const Color(0xFF1E1F26),
                            labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              p.setSleepTimerMinutes(mins);
                              Navigator.pop(ctx);
                            },
                          ),
                        ChoiceChip(
                          label: const Text('После трека'),
                          selected: p.sleepMode == 'end_of_track',
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1E1F26),
                          labelStyle: TextStyle(
                            color: p.sleepMode == 'end_of_track' ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            p.setSleepEndOfTrack();
                            Navigator.pop(ctx);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Скорость воспроизведения', style: TextStyle(color: Colors.white60, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [0.8, 0.9, 1.0, 1.15, 1.25, 1.5].map((spd) {
                        final active = (p.store.playbackSpeed - spd).abs() < 0.03;
                        return ChoiceChip(
                          label: Text('${spd}x'),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1E1F26),
                          labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            p.setPlaybackSpeed(spd);
                          },
                        );
                      }).toList(),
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

  void _openPlayerOptions(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121318),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) {
        return Consumer<NexoryStore>(
          builder: (ctx, store, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                    const Text('Стиль плеера', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: const [
                        ('large', 'Большой'),
                        ('standard', 'Стандартный'),
                        ('vinyl', 'Пластинка'),
                      ].map((e) {
                        final active = store.fpDisplayMode == e.$1;
                        return ChoiceChip(
                          label: Text(e.$2),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1E1F26),
                          labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.fpDisplayMode = e.$1);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text('Фон плеера', style: TextStyle(color: Colors.white60, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: const [
                        ('animated', 'Живой'),
                        ('blur', 'Размытие'),
                        ('blob', 'Пятно'),
                        ('dim', 'Тёмный'),
                      ].map((e) {
                        final active = store.fpBgMode == e.$1;
                        return ChoiceChip(
                          label: Text(e.$2),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1E1F26),
                          labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.fpBgMode = e.$1);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text('Полоса перемотки', style: TextStyle(color: Colors.white60, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: const [
                        ('wave', 'Волновой'),
                        ('live', 'Живая волна'),
                        ('classic', 'Классический'),
                        ('thin', 'Тонкий'),
                        ('smooth', 'Плавный'),
                        ('wavy', 'Волнистый'),
                        ('shimmer', 'Переливы'),
                      ].map((e) {
                        final active = store.seekbarStyle == e.$1;
                        return ChoiceChip(
                          label: Text(e.$2),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1E1F26),
                          labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.seekbarStyle = e.$1);
                          },
                        );
                      }).toList(),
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

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final track = player.currentTrack;
    final next = player.nextTrack;
    final h = MediaQuery.of(context).size.height;
    final liked = store.isLiked(track);

    if (player.isPlaying) {
      if (!_vinylCtrl.isAnimating) _vinylCtrl.repeat();
    } else {
      _vinylCtrl.stop();
    }

    final dragProgress = (_dragY / 320).clamp(0.0, 1.0);
    return GestureDetector(
      onVerticalDragStart: (_) => setState(() => _isDragging = true),
      onVerticalDragUpdate: (d) {
        if (d.delta.dy > 0 || _dragY > 0) {
          setState(() => _dragY = (_dragY + d.delta.dy).clamp(0.0, 420.0));
        }
      },
      onVerticalDragEnd: (d) {
        final vel = d.primaryVelocity ?? 0;
        if (_dragY > 110 || vel > 550) {
          HapticFeedback.lightImpact();
          Navigator.pop(context);
        } else {
          setState(() {
            _isDragging = false;
            _dragY = 0;
          });
        }
      },
      child: AnimatedContainer(
        duration: _isDragging ? Duration.zero : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _dragY, 0)..scale(1.0 - dragProgress * 0.05),
        transformAlignment: Alignment.topCenter,
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(_dragY > 2 ? 32 : 0)),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              fit: StackFit.expand,
              children: [
                _buildBackground(track, store.fpBgMode),

                if (store.fpDisplayMode == 'large' && !_showLyrics)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: h * 0.58,
                    child: GestureDetector(
                      onHorizontalDragUpdate: (d) => setState(() => _coverSwipeX = (_coverSwipeX + d.delta.dx).clamp(-100.0, 100.0)),
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (_coverSwipeX < -44 || v < -420) {
                          HapticFeedback.lightImpact();
                          player.next();
                        } else if (_coverSwipeX > 44 || v > 420) {
                          HapticFeedback.lightImpact();
                          player.prev();
                        }
                        setState(() => _coverSwipeX = 0);
                      },
                      child: AnimatedContainer(
                        duration: _coverSwipeX == 0 ? const Duration(milliseconds: 200) : Duration.zero,
                        transform: Matrix4.translationValues(_coverSwipeX * 0.45, 0, 0),
                        child: ShaderMask(
                          shaderCallback: (rect) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white, Colors.white, Colors.transparent],
                            stops: [0.0, 0.38, 0.95],
                          ).createShader(rect),
                          blendMode: BlendMode.dstIn,
                          child: _coverImage(track?.cover, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),

                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                    child: Column(
                      children: [
                        // Top Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const SolarIcon('alt-arrow-down-linear', size: 24, color: Colors.white),
                            ),
                            GestureDetector(
                              onTap: () => showQueueBottomSheet(context),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                                decoration: BoxDecoration(
                                  color: const Color(0x8C14141A),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ClipOval(
                                      child: SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: _coverImage(track?.cover, fit: BoxFit.cover),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 165),
                                      child: Text(
                                        player.activeUncensoredBadge != null
                                            ? 'Без цензуры · ${player.activeUncensoredBadge}'
                                            : player.queueContext,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () => _openSleepSheet(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: (player.sleepMode != 'off' || (store.playbackSpeed - 1.0).abs() > 0.03)
                                          ? const Color(0x448B5CF6)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.bedtime_rounded,
                                          color: player.sleepMode != 'off' ? const Color(0xFFC4B5FD) : Colors.white70,
                                          size: 20,
                                        ),
                                        if (player.sleepLabel.isNotEmpty) ...[
                                          const SizedBox(width: 4),
                                          Text(
                                            player.sleepLabel,
                                            style: const TextStyle(
                                              fontFamily: 'MedeoMono',
                                              color: Color(0xFFC4B5FD),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    if (track != null) showTrackContextMenu(context, track);
                                  },
                                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 23),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Center Area: Lyrics OR Cover (with horizontal track swipe!)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _showLyrics
                                ? ShaderMask(
                                    shaderCallback: (rect) => const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
                                      stops: [0.0, 0.08, 0.88, 1.0],
                                    ).createShader(rect),
                                    blendMode: BlendMode.dstIn,
                                    child: _buildLyricsView(player),
                                  )
                                : GestureDetector(
                                    onHorizontalDragUpdate: (d) =>
                                        setState(() => _coverSwipeX = (_coverSwipeX + d.delta.dx).clamp(-100.0, 100.0)),
                                    onHorizontalDragEnd: (d) {
                                      final v = d.primaryVelocity ?? 0;
                                      if (_coverSwipeX < -44 || v < -420) {
                                        HapticFeedback.lightImpact();
                                        player.next();
                                      } else if (_coverSwipeX > 44 || v > 420) {
                                        HapticFeedback.lightImpact();
                                        player.prev();
                                      }
                                      setState(() => _coverSwipeX = 0);
                                    },
                                    child: AnimatedContainer(
                                      duration: _coverSwipeX == 0 ? const Duration(milliseconds: 200) : Duration.zero,
                                      transform: Matrix4.translationValues(_coverSwipeX * 0.45, 0, 0),
                                      child: _buildCenterCover(store.fpDisplayMode, track),
                                    ),
                                  ),
                          ),
                        ),

                        // Track Title & Clickable Artist
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      track?.title ?? 'Нет трека',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: store.headingStyle(22, color: Colors.white),
                                    ),
                                  ),
                                  if (track != null)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: track.sourceColor.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        track.sourceBadge,
                                        style: TextStyle(color: track.sourceColor, fontSize: 10.5, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              GestureDetector(
                                onTap: () {
                                  if (track == null) return;
                                  HapticFeedback.selectionClick();
                                  openArtistPage(
                                    context,
                                    id: track.artistId ?? '',
                                    name: track.artist.split(',').first.trim(),
                                    source: track.source,
                                    avatar: track.cover,
                                  );
                                },
                                child: Row(
                                  children: [
                                    ClipOval(
                                      child: SizedBox(
                                        width: 19,
                                        height: 19,
                                        child: _coverImage(track?.cover, fit: BoxFit.cover),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${track?.artist ?? '—'} ›',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14.5, fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Seekbar
                        SeekbarWidget(
                          position: player.position,
                          duration: player.duration,
                          style: store.seekbarStyle,
                          isPlaying: player.isPlaying,
                          onSeek: player.seek,
                        ),

                        // Timecodes + Next track capsule (tap opens Queue!)
                        Row(
                          children: [
                            Text(
                              _fmt(player.position),
                              style: const TextStyle(fontFamily: 'MedeoMono', color: Color(0xA6FFFFFF), fontSize: 12),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Center(
                                child: GestureDetector(
                                  onTap: () => showQueueBottomSheet(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.11),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      next != null ? 'Далее: ${next.title}' : 'Открыть очередь',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 11.5),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _fmt(player.duration),
                              style: const TextStyle(fontFamily: 'MedeoMono', color: Color(0xA6FFFFFF), fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Main Controls Glass Capsule
                        ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                            child: Container(
                              height: 70,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      player.toggleRepeat();
                                    },
                                    icon: SolarIcon(
                                      'repeat-linear',
                                      size: 22,
                                      color: player.loopMode == LoopMode.off ? Colors.white54 : Colors.white,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      player.prev();
                                    },
                                    icon: const SolarIcon('skip-previous-bold', size: 26, color: Colors.white),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      player.togglePlay();
                                    },
                                    icon: player.isLoading
                                        ? const SizedBox(
                                            width: 28,
                                            height: 28,
                                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                          )
                                        : SolarIcon(
                                            player.isPlaying ? 'pause-bold' : 'play-bold',
                                            size: 32,
                                            color: Colors.white,
                                          ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      player.next();
                                    },
                                    icon: const SolarIcon('skip-next-bold', size: 26, color: Colors.white),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      player.toggleShuffle();
                                    },
                                    icon: SolarIcon(
                                      'shuffle-linear',
                                      size: 22,
                                      color: player.shuffle ? Colors.white : Colors.white54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Bottom Action Pills: (+ / Heart / Wave) and (T / Queue / Style)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _glassPill(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    widget.onAddToPlaylist();
                                  },
                                  icon: const Icon(Icons.add, color: Colors.white, size: 22),
                                ),
                                IconButton(
                                  onPressed: () {
                                    if (track == null) return;
                                    HapticFeedback.mediumImpact();
                                    store.toggleLike(track);
                                  },
                                  icon: SolarIcon(
                                    liked ? 'heart-bold' : 'heart-linear',
                                    size: 21,
                                    color: liked ? const Color(0xFFFF4D6D) : Colors.white,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    if (track == null) return;
                                    HapticFeedback.lightImpact();
                                    player.startWaveByTrack(track);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Запускаем волну похожих треков...')),
                                    );
                                  },
                                  icon: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                                ),
                              ],
                            ),
                            _glassPill(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _showLyrics = !_showLyrics);
                                  },
                                  icon: Text(
                                    'T',
                                    style: TextStyle(
                                      color: _showLyrics ? Colors.white : Colors.white70,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => showQueueBottomSheet(context),
                                  icon: const Icon(Icons.queue_music_rounded, color: Colors.white, size: 22),
                                ),
                                IconButton(
                                  onPressed: () => _openPlayerOptions(context),
                                  icon: const SolarIcon('tuning-2-linear', size: 20, color: Colors.white),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassPill({required List<Widget> children}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }

  Widget _buildBackground(Track? track, String bgMode) {
    if (bgMode == 'dim') return Container(color: const Color(0xFF070709));
    final isAnimated = bgMode == 'animated' || bgMode == 'blob';
    return AnimatedBuilder(
      animation: _bgCtrl,
      builder: (_, __) {
        final a = _bgCtrl.value * math.pi * 2;
        final dx = isAnimated ? math.sin(a) * 26.0 : 0.0;
        final dy = isAnimated ? math.cos(a * 0.8) * 22.0 : 0.0;
        final sc = isAnimated ? 1.56 + 0.08 * math.sin(a) : 1.52;
        return Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(dx, dy),
              child: Transform.scale(
                scale: sc,
                alignment: Alignment.topCenter,
                child: NexoryCover(url: track?.cover, fit: BoxFit.cover),
              ),
            ),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 56, sigmaY: 56),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: bgMode == 'blob'
                        ? [Colors.black.withValues(alpha: 0.16), Colors.black.withValues(alpha: 0.50)]
                        : [Colors.black.withValues(alpha: 0.22), Colors.black.withValues(alpha: 0.62)],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCenterCover(String mode, Track? track) {
    if (mode == 'large') return const SizedBox.expand();
    if (mode == 'vinyl') {
      return Center(
        child: RotationTransition(
          turns: _vinylCtrl,
          child: Container(
            width: 256,
            height: 256,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF0B0B10), width: 16),
              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 34)],
            ),
            child: ClipOval(child: _coverImage(track?.cover, fit: BoxFit.cover)),
          ),
        ),
      );
    }
    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 36, offset: const Offset(0, 14))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: 282,
            height: 282,
            child: _coverImage(track?.cover, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }

  Widget _buildLyricsView(NexoryPlayer player) {
    final store = context.read<NexoryStore>();
    final lyr = player.lyrics;
    if (!lyr.ok) {
      return const Center(
        child: Text('Текст не найден', style: TextStyle(color: Colors.white60, fontSize: 16)),
      );
    }
    if (lyr.synced.isNotEmpty) {
      final activeIdx = player.currentLyricIndex();
      if (activeIdx != _lastLyricIdx && activeIdx >= 0) {
        _lastLyricIdx = activeIdx;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_lyricsScroll.hasClients) return;
          final max = _lyricsScroll.position.maxScrollExtent;
          final target = (activeIdx * 54.0 - 110.0).clamp(0.0, max);
          _lyricsScroll.animateTo(
            target,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
          );
        });
      }
      return ListView.builder(
        controller: _lyricsScroll,
        padding: const EdgeInsets.symmetric(vertical: 48),
        itemCount: lyr.synced.length,
        itemBuilder: (ctx, i) {
          final line = lyr.synced[i];
          final active = i == activeIdx;
          final passed = activeIdx >= 0 && i < activeIdx;
          final dist = activeIdx < 0 ? 1 : (i - activeIdx).abs();
          final blurSigma = active ? 0.0 : (dist == 1 ? 0.8 : (dist == 2 ? 1.8 : 2.8));
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              player.seek(Duration(milliseconds: (line.timeSec * 1000).round()));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: AnimatedScale(
                scale: active ? 1.03 : 0.94,
                alignment: Alignment.centerLeft,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: active ? 1.0 : (passed ? 0.40 : (dist == 1 ? 0.48 : 0.25)),
                  duration: const Duration(milliseconds: 300),
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                    child: Text(
                      line.text,
                      style: TextStyle(
                        fontFamily: store.fontFamily,
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.30,
                        shadows: active ? const [Shadow(color: Color(0x55FFFFFF), blurRadius: 16)] : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(lyr.plain, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.55)),
    );
  }

  Widget _coverImage(String? url, {BoxFit fit = BoxFit.cover}) {
    return NexoryCover(url: url, fit: fit);
  }
}
