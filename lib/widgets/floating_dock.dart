import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import 'nexory_cover.dart';
import 'solar_icon.dart';

class FloatingDock extends StatefulWidget {
  final int currentTab;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onOpenFullPlayer;
  final VoidCallback onAddToPlaylist;

  const FloatingDock({
    super.key,
    required this.currentTab,
    required this.onTabChanged,
    required this.onOpenFullPlayer,
    required this.onAddToPlaylist,
  });

  @override
  State<FloatingDock> createState() => _FloatingDockState();
}

class _FloatingDockState extends State<FloatingDock> {
  double _swipeDx = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final track = player.currentTrack;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final isLight = store.isLight;

    final glassBg = isLight
        ? Colors.white.withValues(alpha: (store.glassOpacity * 0.94).clamp(0.55, 0.96))
        : const Color(0xFF131419).withValues(alpha: store.glassOpacity.clamp(0.45, 0.95));
    final borderCol = isLight ? Colors.black.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.11);
    final fg = isLight ? const Color(0xFF101114) : Colors.white;
    final muted = isLight ? const Color(0xFF666875) : Colors.white.withValues(alpha: 0.50);

    return Positioned(
      left: 0,
      right: 0,
      bottom: bottomPad > 0 ? bottomPad + 4 : 14,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (track != null) _buildMiniPlayer(context, store, player, track, glassBg, borderCol, fg, muted),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: store.glassBlur, sigmaY: store.glassBlur),
                child: Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: glassBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderCol),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isLight ? 0.08 : 0.42),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _navBtn(0, 'home-2-bold', 'home-2-linear', 'Главная', fg, muted),
                      _navBtn(1, 'folder-bold', 'folder-linear', 'Медиатека', fg, muted),
                      _navBtn(2, 'magnifer-bold', 'magnifer-linear', 'Поиск', fg, muted),
                      _navBtn(3, 'settings-bold', 'settings-linear', 'Настройки', fg, muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navBtn(int idx, String activeIcon, String idleIcon, String label, Color fg, Color muted) {
    final active = widget.currentTab == idx;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTabChanged(idx);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 44,
        padding: EdgeInsets.symmetric(horizontal: active ? 16 : 14),
        decoration: BoxDecoration(
          color: active ? fg.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SolarIcon(active ? activeIcon : idleIcon, size: 22, color: active ? fg : muted),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: active
                  ? Padding(
                      padding: const EdgeInsets.only(left: 7),
                      child: Text(
                        label,
                        style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniPlayer(
    BuildContext context,
    NexoryStore store,
    NexoryPlayer player,
    Track track,
    Color glassBg,
    Color borderCol,
    Color fg,
    Color muted,
  ) {
    final style = store.miniPlayerStyle;
    final isStandard = style == 'standard';
    final isMinimal = style == 'minimal';
    final hMargin = isStandard ? 0.0 : 14.0;
    final radius = isStandard ? 0.0 : 22.0;
    final height = isMinimal ? 48.0 : 64.0;
    final total = player.duration.inMilliseconds;
    final progress = total > 0 ? (player.position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
    final liked = store.isLiked(track);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hMargin),
      child: GestureDetector(
        onTap: widget.onOpenFullPlayer,
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -240) {
            HapticFeedback.lightImpact();
            widget.onOpenFullPlayer();
          }
        },
        onHorizontalDragUpdate: (d) {
          setState(() => _swipeDx = (_swipeDx + d.delta.dx).clamp(-70.0, 70.0));
        },
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (_swipeDx < -36 || v < -360) {
            HapticFeedback.lightImpact();
            player.next();
          } else if (_swipeDx > 36 || v > 360) {
            HapticFeedback.lightImpact();
            player.prev();
          }
          setState(() => _swipeDx = 0);
        },
        child: AnimatedContainer(
          duration: _swipeDx == 0 ? const Duration(milliseconds: 180) : Duration.zero,
          transform: Matrix4.translationValues(_swipeDx * 0.35, 0, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: store.glassBlur, sigmaY: store.glassBlur),
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: glassBg,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: borderCol),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: store.isLight ? 0.08 : 0.40),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Subtle animated progress tint wash behind mini-player (Desktop-style!)
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: Container(color: fg.withValues(alpha: 0.055)),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: isMinimal ? 14 : 10),
                      child: Row(
                        children: [
                          if (!isMinimal) ...[
                            NexoryCover(
                              url: track.cover,
                              width: 44,
                              height: 44,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: fg,
                                    fontSize: isMinimal ? 13.5 : 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (!isMinimal)
                                  Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: muted, fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              store.toggleLike(track);
                            },
                            icon: SolarIcon(
                              liked ? 'heart-bold' : 'heart-linear',
                              size: 20,
                              color: liked ? const Color(0xFFFF4D6D) : muted,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          ),
                          IconButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              player.togglePlay();
                            },
                            icon: player.isLoading
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                                  )
                                : SolarIcon(
                                    player.isPlaying ? 'pause-bold' : 'play-bold',
                                    size: 20,
                                    color: fg,
                                  ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 38, minHeight: 36),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 2,
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(fg.withValues(alpha: 0.88)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
