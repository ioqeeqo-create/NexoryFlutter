import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/dotify_icons.dart';
import '../widgets/nexory_cover.dart';
import '../widgets/seekbar_widget.dart';
import '../widgets/track_sheets.dart';

/// Authentic Dotify Mobile Full Player (frames 02:01 – 02:20):
/// - Large full-bleed artwork from y=0 dissolving seamlessly into animated blurred cover bg
/// - Top frosted pill ("🎵 Плейлист  N"), chevron down, three dots
/// - Centered bold title + artist with mini circular avatar (tap -> ArtistScreen)
/// - 44-bar waveform seekbar with transient "Далее: ..." pill between timestamps
/// - Single wide frosted transport pill (Repeat, Prev, Play/Pause, Next, Shuffle)
/// - Bottom-left glass pill (+, ♡, ↓) & bottom-right glass pill (T lyrics, 🎚️ Speed/EQ sheet)
/// - Progressive-blur Karaoke mode with compact top pill & "Зажмите текст для настроек"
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

  bool _showLyrics = false;
  double _dragY = 0;
  bool _isDragging = false;
  double _coverSwipeX = 0;

  int _tapCount = 0;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _vinylCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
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

  void _handleCoverTap(NexoryStore store, NexoryPlayer player, Track track) {
    _tapCount++;
    _tapTimer?.cancel();
    _tapTimer = Timer(const Duration(milliseconds: 280), () {
      final count = _tapCount;
      _tapCount = 0;
      if (count == 2) {
        _runCoverAction(store.coverDoubleTap, store, player, track);
      } else if (count >= 3) {
        _runCoverAction(store.coverTripleTap, store, player, track);
      }
    });
  }

  void _runCoverAction(String action, NexoryStore store, NexoryPlayer player, Track track) {
    switch (action) {
      case 'like':
        HapticFeedback.lightImpact();
        store.toggleLike(track);
        break;
      case 'play_pause':
        HapticFeedback.lightImpact();
        player.togglePlay();
        break;
      case 'next':
        HapticFeedback.lightImpact();
        player.next();
        break;
      case 'prev':
        HapticFeedback.lightImpact();
        player.prev();
        break;
      case 'lyrics':
        HapticFeedback.selectionClick();
        setState(() => _showLyrics = !_showLyrics);
        break;
      default:
        break;
    }
  }

  /// Authentic Dotify Mobile Speed + 6-Band Equalizer Sheet (frames 02:06, 02:08)
  void _openAudioFxSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    const eqFreqs = ['60', '150', '400', '1k', '2.4k', '15k'];
    const eqPresets = <String, (String, List<double>)>{
      'neutral': ('Нейтральный', [0, 0, 0, 0, 0, 0]),
      'bass': ('Басы', [7, 7, 5, 3, 1, 0]),
      'treble': ('Высокие', [0, 1, 2, 4, 6, 7]),
      'vocal': ('Вокал', [-2, 0, 4, 6, 4, 1]),
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E0E11),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) {
        return Consumer2<NexoryStore, NexoryPlayer>(
          builder: (ctx, store, player, _) {
            final spd = store.playbackSpeed;
            final isSlow = (spd - 0.85).abs() < 0.04;
            final isDefault = (spd - 1.0).abs() < 0.04;
            final isSpeed = (spd - 1.20).abs() < 0.04;
            final isCustom = !isSlow && !isDefault && !isSpeed;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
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
                    const Text('Скорость', style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _speedPill('Slow...', isSlow, DotifyIcons.moon, () => player.setPlaybackSpeed(0.85)),
                        const SizedBox(width: 8),
                        _speedPill('Default', isDefault, null, () => player.setPlaybackSpeed(1.0)),
                        const SizedBox(width: 8),
                        _speedPill('Speed', isSpeed, DotifyIcons.bolt, () => player.setPlaybackSpeed(1.20)),
                        const SizedBox(width: 8),
                        _speedPill(
                          isCustom ? '${spd.toStringAsFixed(2)}x' : 'Своя',
                          isCustom,
                          DotifyIcons.slidersH,
                          () => player.setPlaybackSpeed(spd >= 1.45 ? 0.75 : (spd + 0.1).clamp(0.6, 1.6)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Text('Эквалайзер', style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            store.update(() {
                              store.eqPreset = 'neutral';
                              store.eqBands = [0, 0, 0, 0, 0, 0];
                            });
                          },
                          child: const Icon(DotifyIcons.refresh, color: Colors.white54, size: 19),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: eqPresets.entries.map((e) {
                          final active = store.eqPreset == e.key;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                store.update(() {
                                  store.eqPreset = e.key;
                                  store.eqBands = List<double>.from(e.value.$2);
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 15),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active ? Colors.white : const Color(0xFF1A1A1F),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  e.value.$1,
                                  style: TextStyle(
                                    color: active ? Colors.black : Colors.white70,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // 6 Vertical Capsule EQ Sliders (EXACT match to frame 02:08!)
                    SizedBox(
                      height: 154,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (idx) {
                          final db = store.eqBands[idx];
                          final norm = ((db + 12.0) / 24.0).clamp(0.0, 1.0);
                          final labelDb = db > 0 ? '+${db.round()}' : '${db.round()}';
                          return Expanded(
                            child: Column(
                              children: [
                                Text(
                                  labelDb,
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (_, c) {
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onVerticalDragUpdate: (d) {
                                          final y = d.localPosition.dy.clamp(0.0, c.maxHeight);
                                          final ratio = 1.0 - (y / c.maxHeight);
                                          final nextDb = ((ratio * 24.0) - 12.0).roundToDouble().clamp(-12.0, 12.0);
                                          store.update(() {
                                            store.eqPreset = 'custom';
                                            final next = List<double>.from(store.eqBands);
                                            next[idx] = nextDb;
                                            store.eqBands = next;
                                          });
                                        },
                                        onTapDown: (d) {
                                          final y = d.localPosition.dy.clamp(0.0, c.maxHeight);
                                          final ratio = 1.0 - (y / c.maxHeight);
                                          final nextDb = ((ratio * 24.0) - 12.0).roundToDouble().clamp(-12.0, 12.0);
                                          HapticFeedback.selectionClick();
                                          store.update(() {
                                            store.eqPreset = 'custom';
                                            final next = List<double>.from(store.eqBands);
                                            next[idx] = nextDb;
                                            store.eqBands = next;
                                          });
                                        },
                                        child: Center(
                                          child: Container(
                                            width: 34,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1A1A1F),
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            alignment: Alignment.bottomCenter,
                                            child: FractionallySizedBox(
                                              heightFactor: norm.clamp(0.08, 1.0),
                                              widthFactor: 1.0,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFD8D8DE),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(eqFreqs[idx], style: const TextStyle(color: Colors.white54, fontSize: 11)),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Пространство (Обычный / 8D / 16D) + Реверб (matches vid_a 00:12!)
                    const Text('Пространство', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _speedPill('Обычный', store.eqPreset != '8d' && store.eqPreset != '16d', null, () => store.update(() => store.eqPreset = 'neutral')),
                        const SizedBox(width: 8),
                        _speedPill('8D', store.eqPreset == '8d', null, () => store.update(() => store.eqPreset = '8d')),
                        const SizedBox(width: 8),
                        _speedPill('16D', store.eqPreset == '16d', null, () => store.update(() => store.eqPreset = '16d')),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Quick Sleep Timer & Uncensored Mode row
                    Row(
                      children: [
                        Expanded(
                          child: _miniFxToggle(
                            icon: DotifyIcons.verifiedBold,
                            label: store.uncensoredFallback ? 'Без цензуры: Вкл' : 'Без цензуры',
                            active: store.uncensoredFallback,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              store.update(() => store.uncensoredFallback = !store.uncensoredFallback);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _miniFxToggle(
                            icon: DotifyIcons.moon,
                            label: player.sleepMode == 'off' ? 'Таймер сна' : 'Сон: ${player.sleepLabel}',
                            active: player.sleepMode != 'off',
                            onTap: () {
                              Navigator.pop(ctx);
                              _openSleepSheet(context);
                            },
                          ),
                        ),
                      ],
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

  Widget _speedPill(String label, bool active, IconData? icon, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: active ? Colors.white : const Color(0xFF1A1A1F),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: active ? Colors.black : Colors.white70),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? Colors.black : Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniFxToggle({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? Colors.white : const Color(0xFF1A1A1F),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: active ? Colors.black : Colors.white70),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.black : Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSleepSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111114),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => Consumer<NexoryPlayer>(
        builder: (ctx, p, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)))),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text('Таймер сна', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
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
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mins in [10, 15, 30, 45, 60])
                      ChoiceChip(
                        label: Text('$mins мин'),
                        selected: false,
                        backgroundColor: const Color(0xFF1D1D22),
                        side: BorderSide.none,
                        labelStyle: const TextStyle(color: Colors.white),
                        onSelected: (_) {
                          p.setSleepTimerMinutes(mins);
                          Navigator.pop(ctx);
                        },
                      ),
                    ChoiceChip(
                      label: const Text('После трека'),
                      selected: p.sleepMode == 'end_of_track',
                      selectedColor: Colors.white,
                      backgroundColor: const Color(0xFF1D1D22),
                      side: BorderSide.none,
                      labelStyle: TextStyle(color: p.sleepMode == 'end_of_track' ? Colors.black : Colors.white),
                      onSelected: (_) {
                        p.setSleepEndOfTrack();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<NexoryPlayer>();
    final store = context.watch<NexoryStore>();
    final track = player.currentTrack;

    if (track == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть', style: TextStyle(color: Colors.white)),
          ),
        ),
      );
    }

    final liked = store.isLiked(track);
    final size = MediaQuery.of(context).size;
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final isLarge = store.fpDisplayMode == 'large' && !_showLyrics;
    final dismissScale = (1.0 - (_dragY / 1600.0)).clamp(0.92, 1.0);

    return GestureDetector(
      onVerticalDragStart: (_) => setState(() => _isDragging = true),
      onVerticalDragUpdate: (d) {
        if (d.delta.dy > 0 || _dragY > 0) {
          setState(() => _dragY = (_dragY + d.delta.dy).clamp(0.0, size.height));
        }
      },
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (_dragY > 120 || v > 520) {
          Navigator.of(context).pop();
        } else {
          setState(() {
            _dragY = 0;
            _isDragging = false;
          });
        }
      },
      child: AnimatedContainer(
        duration: _isDragging ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()
          ..translate(0.0, _dragY)
          ..scale(dismissScale),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_dragY > 4 ? 28 : 0),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Background layer (animated / blur / blob / dim / standard)
                _buildBackground(track, store.fpBgMode),

                // 2. Full-bleed top artwork for "Большой" style (frames 02:01, 02:16, 02:20!)
                if (isLarge)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: size.height * 0.56,
                    child: GestureDetector(
                      onTap: () => _handleCoverTap(store, player, track),
                      onHorizontalDragUpdate: (d) => setState(() => _coverSwipeX = (_coverSwipeX + d.delta.dx).clamp(-90.0, 90.0)),
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (_coverSwipeX < -42 || v < -360) {
                          _runCoverAction(store.gesturePlayerLeft, store, player, track);
                        } else if (_coverSwipeX > 42 || v > 360) {
                          _runCoverAction(store.gesturePlayerRight, store, player, track);
                        }
                        setState(() => _coverSwipeX = 0);
                      },
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 360),
                        child: ShaderMask(
                          key: ValueKey(track.key),
                          shaderCallback: (rect) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.0, 0.55, 0.85, 1.0],
                            colors: [Colors.white, Colors.white, Color(0x88FFFFFF), Colors.transparent],
                          ).createShader(rect),
                          blendMode: BlendMode.dstIn,
                          child: Transform.translate(
                            offset: Offset(_coverSwipeX * 0.3, 0),
                            child: NexoryCover(
                              url: track.cover,
                              width: size.width,
                              height: size.height * 0.56,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // 3. Foreground UI
                Padding(
                  padding: EdgeInsets.fromLTRB(20, topPad + 8, 20, bottomPad > 0 ? bottomPad + 10 : 18),
                  child: Column(
                    children: [
                      // Top bar (chevron down | Queue pill OR compact lyrics pill | three dots)
                      _buildTopBar(context, player, track),

                      if (_showLyrics)
                        Expanded(child: _buildKaraokeView(player))
                      else if (isLarge)
                        const Spacer()
                      else
                        Expanded(
                          child: Center(
                            child: GestureDetector(
                              onTap: () => _handleCoverTap(store, player, track),
                              onHorizontalDragUpdate: (d) => setState(() => _coverSwipeX = (_coverSwipeX + d.delta.dx).clamp(-90.0, 90.0)),
                              onHorizontalDragEnd: (d) {
                                final v = d.primaryVelocity ?? 0;
                                if (_coverSwipeX < -42 || v < -360) {
                                  _runCoverAction(store.gesturePlayerLeft, store, player, track);
                                } else if (_coverSwipeX > 42 || v > 360) {
                                  _runCoverAction(store.gesturePlayerRight, store, player, track);
                                }
                                setState(() => _coverSwipeX = 0);
                              },
                              child: Transform.translate(
                                offset: Offset(_coverSwipeX * 0.35, 0),
                                child: store.fpDisplayMode == 'vinyl'
                                    ? _buildVinylCover(track, player.isPlaying)
                                    : Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(24),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.45),
                                              blurRadius: 34,
                                              offset: const Offset(0, 14),
                                            ),
                                          ],
                                        ),
                                        child: NexoryCover(
                                          url: track.cover,
                                          width: math.min(size.width - 56, 320),
                                          height: math.min(size.width - 56, 320),
                                          borderRadius: BorderRadius.circular(24),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),

                      // Track title + artist with mini circular avatar (hidden in karaoke mode because it's in top pill!)
                      if (!_showLyrics) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: store.fpTitleAlign == 'left' ? Alignment.centerLeft : Alignment.center,
                          child: Column(
                            crossAxisAlignment:
                                store.fpTitleAlign == 'left' ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                            children: [
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: store.fpTitleAlign == 'left' ? TextAlign.left : TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 5),
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  openArtistPage(
                                    context,
                                    name: track.artist.split(',').first.trim(),
                                    id: track.artistId ?? '',
                                    source: track.source,
                                    avatar: track.cover,
                                  );
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    NexoryCover(
                                      url: track.cover,
                                      width: 18,
                                      height: 18,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        track.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (player.activeUncensoredBadge != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      player.activeUncensoredBadge!,
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],

                      // Waveform Seekbar + timestamps + transient "Далее: ..." pill (frames 02:01, 02:18, 02:20!)
                      SeekbarWidget(
                        position: player.position,
                        duration: player.duration,
                        style: store.seekbarStyle,
                        isPlaying: player.isPlaying,
                        onSeek: player.seek,
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 24,
                        child: Row(
                          children: [
                            Text(
                              _fmt(player.position),
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.70), fontSize: 12),
                            ),
                            Expanded(
                              child: Center(
                                child: _showLyrics
                                    ? Text(
                                        'Зажмите текст для настроек',
                                        style: TextStyle(color: Colors.white.withValues(alpha: 0.48), fontSize: 11.5),
                                      )
                                    : AnimatedOpacity(
                                        opacity: player.nextTrack != null ? 1.0 : 0.0,
                                        duration: const Duration(milliseconds: 280),
                                        child: player.nextTrack == null
                                            ? const SizedBox.shrink()
                                            : Container(
                                                padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withValues(alpha: 0.13),
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    NexoryCover(
                                                      url: player.nextTrack!.cover,
                                                      width: 17,
                                                      height: 17,
                                                      borderRadius: BorderRadius.circular(999),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Flexible(
                                                      child: Text(
                                                        'Далее: ${player.nextTrack!.title}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w500),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                      ),
                              ),
                            ),
                            Text(
                              _fmt(player.duration),
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.70), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Wide frosted glass transport pill (EXACT match to 02:01, 02:18!)
                      _buildTransportPill(player),

                      if (!_showLyrics) ...[
                        const SizedBox(height: 18),
                        // Bottom corner frosted glass pills: Left (+, ♡, ↓) | Right (T, 🎚️) — EXACT match to 02:01!
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _glassPillGroup(
                              children: [
                                _pillIconBtn(
                                  icon: Icon(DotifyIcons.add, size: 20, color: Colors.white.withValues(alpha: 0.90)),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    widget.onAddToPlaylist();
                                  },
                                ),
                                _pillIconBtn(
                                  icon: Icon(
                                    liked ? DotifyIcons.heartBold : DotifyIcons.heart,
                                    size: 20,
                                    color: liked ? const Color(0xFFFF4D6D) : Colors.white.withValues(alpha: 0.90),
                                  ),
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    store.toggleLike(track);
                                  },
                                ),
                                _pillIconBtn(
                                  icon: Icon(
                                    DotifyIcons.download,
                                    size: 20,
                                    color: Colors.white.withValues(alpha: 0.90),
                                  ),
                                  onTap: () async {
                                    HapticFeedback.lightImpact();
                                    final messenger = ScaffoldMessenger.of(context);
                                    try {
                                      final badge = await player.findAndPlayUncensored(track);
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text('Найдена версия без цензуры ($badge)'),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    } catch (e) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(e.toString().replaceFirst('Exception: ', '')),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                            _glassPillGroup(
                              children: [
                                _pillIconBtn(
                                  icon: const Text(
                                    'T',
                                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _showLyrics = !_showLyrics);
                                  },
                                ),
                                _pillIconBtn(
                                  icon: Icon(
                                    DotifyIcons.slidersH,
                                    size: 20,
                                    color: Colors.white.withValues(alpha: 0.90),
                                  ),
                                  onTap: () => _openAudioFxSheet(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, NexoryPlayer player, Track track) {
    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: const SizedBox(
            width: 38,
            height: 38,
            child: Center(child: Icon(DotifyIcons.chevronDown, color: Colors.white, size: 22)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: _showLyrics
                // Compact top track pill during Karaoke mode (frames 02:05, 02:13!)
                ? GestureDetector(
                    onTap: () => setState(() => _showLyrics = false),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NexoryCover(url: track.cover, width: 32, height: 32, borderRadius: BorderRadius.circular(8)),
                              const SizedBox(width: 9),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      track.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                // Frosted Queue/Context pill ("🎵 Плейлист  N") — EXACT match to frames 02:01, 02:18!
                : GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      showQueueBottomSheet(context);
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(DotifyIcons.waveform, color: Colors.white70, size: 14),
                              const SizedBox(width: 6),
                              NexoryCover(
                                url: track.cover,
                                width: 20,
                                height: 20,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  player.queueContext,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${player.queue.length}',
                                  style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showTrackContextMenu(context, track),
          child: const SizedBox(
            width: 38,
            height: 38,
            child: Center(child: Icon(DotifyIcons.moreDotsBold, color: Colors.white, size: 19)),
          ),
        ),
      ],
    );
  }

  Widget _buildTransportPill(NexoryPlayer player) {
    final loopOn = player.loopMode != LoopMode.off;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  player.toggleRepeat();
                },
                icon: Icon(
                  player.loopMode == LoopMode.one ? DotifyIcons.repeatOne : DotifyIcons.repeat,
                  size: 21,
                  color: loopOn ? Colors.white : Colors.white.withValues(alpha: 0.48),
                ),
              ),
              IconButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  player.prev();
                },
                icon: const Icon(DotifyIcons.skipPrevBold, size: 23, color: Colors.white),
              ),
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  player.togglePlay();
                },
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: Center(
                    child: player.isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                          )
                        : Icon(
                            player.isPlaying ? DotifyIcons.pauseBold : DotifyIcons.playBold,
                            size: 30,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  player.next();
                },
                icon: const Icon(DotifyIcons.skipNextBold, size: 23, color: Colors.white),
              ),
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  player.toggleShuffle();
                },
                icon: Icon(
                  DotifyIcons.shuffle,
                  size: 21,
                  color: player.shuffle ? Colors.white : Colors.white.withValues(alpha: 0.48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glassPillGroup({required List<Widget> children}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.6),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }

  Widget _pillIconBtn({required Widget icon, required VoidCallback onTap}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(width: 42, height: 42, child: Center(child: icon)),
    );
  }

  Widget _buildVinylCover(Track track, bool playing) {
    return AnimatedBuilder(
      animation: _vinylCtrl,
      builder: (_, child) {
        final angle = playing ? _vinylCtrl.value * math.pi * 2 : 0.0;
        return Transform.rotate(angle: angle, child: child);
      },
      child: Container(
        width: 286,
        height: 286,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF0E0E10),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.55), blurRadius: 34)],
        ),
        padding: const EdgeInsets.all(22),
        child: Stack(
          alignment: Alignment.center,
          children: [
            NexoryCover(url: track.cover, width: 242, height: 242, borderRadius: BorderRadius.circular(999)),
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackground(Track track, String mode) {
    final hasCover = (track.cover ?? '').isNotEmpty;
    if (mode == 'standard' || mode == 'dim') {
      return RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasCover)
              Opacity(
                opacity: mode == 'dim' ? 0.28 : 0.16,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
                  child: NexoryCover(url: track.cover, fit: BoxFit.cover),
                ),
              ),
            Container(color: Colors.black.withValues(alpha: 0.62)),
          ],
        ),
      );
    }

    if (mode == 'blur') {
      return RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasCover)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: NexoryCover(url: track.cover, fit: BoxFit.cover),
              ),
            Container(color: Colors.black.withValues(alpha: 0.44)),
          ],
        ),
      );
    }

    // Cached pre-blurred GPU texture: rasterized ONCE per cover inside RepaintBoundary,
    // then animated at 120 FPS via pure Transform (zero per-frame GPU re-blurring!)
    final blurredCover = hasCover
        ? RepaintBoundary(
            key: ValueKey('bg_${track.key}_$mode'),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: mode == 'blob' ? 48 : 38, sigmaY: mode == 'blob' ? 48 : 38),
              child: NexoryCover(url: track.cover, fit: BoxFit.cover),
            ),
          )
        : const SizedBox.shrink();

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasCover)
          AnimatedBuilder(
            animation: _bgCtrl,
            child: blurredCover,
            builder: (_, child) {
              final a = _bgCtrl.value * math.pi * 2;
              final dx = math.sin(a) * 22;
              final dy = math.cos(a * 0.8) * 18;
              final scale = 1.22 + 0.06 * math.sin(a * 1.4);
              return Transform.translate(
                offset: Offset(dx, dy),
                child: Transform.scale(scale: scale, child: child),
              );
            },
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x2E000000),
                Color(0x7A000000),
                Color(0xB8000000),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Smooth 120fps Synced Karaoke (interpolated playback clock + zero per-line GPU blur bottleneck!)
  Widget _buildKaraokeView(NexoryPlayer player) {
    final lyr = player.lyrics;
    if (lyr.synced.isEmpty && lyr.plain.trim().isEmpty) {
      return Center(
        child: Text(
          'Текст для этого трека не найден',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 16),
        ),
      );
    }

    if (lyr.synced.isNotEmpty) {
      return _SmoothKaraokeList(
        lines: lyr.synced,
        basePosition: player.position,
        duration: player.duration,
        isPlaying: player.isPlaying,
        speed: player.store.playbackSpeed,
        fontFamily: context.read<NexoryStore>().fontFamily,
        scrollController: _lyricsScroll,
        onSeek: player.seek,
        onLongPress: () => _openAudioFxSheet(context),
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 4),
      child: Text(
        lyr.plain,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.88),
          fontSize: 19,
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
      ),
    );
  }
}

/// Dedicated 120fps Karaoke widget:
/// - Interpolates playback position smoothly at display refresh rate between 200ms just_audio ticks
/// - Zero stacked ImageFiltered GPU blur saveLayers per line -> butter-smooth 120fps scroll & highlight
class _SmoothKaraokeList extends StatefulWidget {
  final List<LyricLine> lines;
  final Duration basePosition;
  final Duration duration;
  final bool isPlaying;
  final double speed;
  final String fontFamily;
  final ScrollController scrollController;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onLongPress;

  const _SmoothKaraokeList({
    required this.lines,
    required this.basePosition,
    required this.duration,
    required this.isPlaying,
    required this.speed,
    required this.fontFamily,
    required this.scrollController,
    required this.onSeek,
    required this.onLongPress,
  });

  @override
  State<_SmoothKaraokeList> createState() => _SmoothKaraokeListState();
}

class _SmoothKaraokeListState extends State<_SmoothKaraokeList> with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  DateTime _anchorTime = DateTime.now();
  int _anchorMs = 0;
  int _lastActiveIdx = -1;

  @override
  void initState() {
    super.initState();
    _anchorMs = widget.basePosition.inMilliseconds;
    _anchorTime = DateTime.now();
    _ticker = AnimationController(vsync: this, duration: const Duration(days: 1));
    if (widget.isPlaying) _ticker.repeat();
  }

  @override
  void didUpdateWidget(covariant _SmoothKaraokeList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.basePosition != oldWidget.basePosition) {
      _anchorMs = widget.basePosition.inMilliseconds;
      _anchorTime = DateTime.now();
    }
    if (widget.isPlaying && !_ticker.isAnimating) {
      _anchorTime = DateTime.now();
      _ticker.repeat();
    } else if (!widget.isPlaying && _ticker.isAnimating) {
      _anchorMs = (_currentPosSec() * 1000).round();
      _ticker.stop();
    }
  }

  double _currentPosSec() {
    if (!widget.isPlaying) return _anchorMs / 1000.0;
    final dt = DateTime.now().difference(_anchorTime).inMilliseconds;
    return (_anchorMs + dt * widget.speed) / 1000.0;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: widget.onLongPress,
      child: RepaintBoundary(
        child: ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.10, 0.88, 1.0],
            colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: AnimatedBuilder(
            animation: _ticker,
            builder: (_, __) {
              final posSec = _currentPosSec();
              int activeIdx = 0;
              for (int i = 0; i < widget.lines.length; i++) {
                if (widget.lines[i].timeSec <= posSec + 0.12) activeIdx = i;
              }
              if (activeIdx != _lastActiveIdx) {
                _lastActiveIdx = activeIdx;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (widget.scrollController.hasClients) {
                    final target = (activeIdx * 66.0 - 150.0)
                        .clamp(0.0, widget.scrollController.position.maxScrollExtent);
                    widget.scrollController.animateTo(
                      target,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                    );
                  }
                });
              }

              return ListView.builder(
                controller: widget.scrollController,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 92, horizontal: 4),
                itemCount: widget.lines.length,
                itemBuilder: (_, i) {
                  final line = widget.lines[i];
                  final dist = (i - activeIdx).abs();
                  final isActive = i == activeIdx;

                  if (isActive) {
                    final nextSec = (i + 1 < widget.lines.length)
                        ? widget.lines[i + 1].timeSec
                        : (widget.duration.inMilliseconds / 1000.0).clamp(line.timeSec + 3.0, line.timeSec + 8.0);
                    final spanDur = (nextSec - line.timeSec).clamp(0.6, 12.0);
                    final lineProgress = ((posSec - line.timeSec) / spanDur).clamp(0.0, 1.0);
                    final words = line.text.split(' ');
                    final exactWordPos = lineProgress * words.length;

                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onSeek(Duration(milliseconds: (line.timeSec * 1000).round()));
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              for (int w = 0; w < words.length; w++)
                                TextSpan(
                                  text: w == words.length - 1 ? words[w] : '${words[w]} ',
                                  style: TextStyle(
                                    fontFamily: widget.fontFamily,
                                    color: Colors.white.withValues(
                                      alpha: (0.40 + ((exactWordPos - w + 0.5).clamp(0.0, 1.0) * 0.60)),
                                    ),
                                    fontSize: 24.0,
                                    fontWeight: FontWeight.w700,
                                    height: 1.24,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  // Fast, crisp depth hierarchy without expensive GPU blur layers per line
                  final opacity = (0.38 - dist * 0.065).clamp(0.14, 0.38);
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onSeek(Duration(milliseconds: (line.timeSec * 1000).round()));
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        line.text,
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: Colors.white.withValues(alpha: opacity),
                          fontSize: 21.0,
                          fontWeight: FontWeight.w600,
                          height: 1.24,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
