import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import 'dotify_icons.dart';
import 'nexory_cover.dart';
import 'solar_icon.dart';

/// Authentic Dotify Mobile bottom dock + mini-player (frames 00:00, 00:05, 00:20, 00:30, 01:08, 01:40).
/// Clean icon-only tab bar with 4 selectable styles + floating Dotify mini-player with `+` and `Play/Pause`.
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

  void _runMiniGesture(String action, NexoryPlayer player, NexoryStore store, Track track) {
    switch (action) {
      case 'next':
        HapticFeedback.lightImpact();
        player.next();
        break;
      case 'prev':
        HapticFeedback.lightImpact();
        player.prev();
        break;
      case 'like':
        HapticFeedback.selectionClick();
        store.toggleLike(track);
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final track = player.currentTrack;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final isLight = store.isLight;

    final fg = store.textColor;
    final muted = isLight ? const Color(0xFF7B7E8A) : const Color(0xFF75757C);
    final blurSigma = store.effectiveBlur;
    final tabStyle = store.tabStyle; // 'standard' | 'rounded' | 'floating' | 'compact'

    final surfaceAlpha = isLight
        ? (0.86 + store.glassOpacity * 0.10).clamp(0.75, 0.96)
        : (0.76 + store.glassOpacity * 0.22).clamp(0.55, 0.95);
    final barBg = isLight
        ? Colors.white.withValues(alpha: surfaceAlpha)
        : const Color(0xFF0E0E11).withValues(alpha: surfaceAlpha);
    final borderCol = isLight
        ? Colors.black.withValues(alpha: 0.07)
        : Colors.white.withValues(alpha: 0.07);

    final isFloatingTab = tabStyle == 'floating' || tabStyle == 'compact';
    final isCompactTab = tabStyle == 'compact';
    final isRoundedTab = tabStyle == 'rounded';

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.45, 1.0],
            colors: [
              store.bgColor.withValues(alpha: 0.0),
              store.bgColor.withValues(alpha: 0.72),
              store.bgColor.withValues(alpha: 0.96),
            ],
          ),
        ),
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (track != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildMiniPlayer(context, store, player, track, fg, muted, blurSigma, isLight),
              ),
            if (isFloatingTab)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompactTab ? 48 : 16,
                  0,
                  isCompactTab ? 48 : 16,
                  bottomPad > 0 ? bottomPad + 4 : 14,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                    child: Container(
                      height: isCompactTab ? 52 : 58,
                      decoration: BoxDecoration(
                        color: barBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: borderCol),
                      ),
                      child: _buildTabRow(fg, muted, isCompactTab ? 22 : 24),
                    ),
                  ),
                ),
              )
            else
              ClipRRect(
                borderRadius: isRoundedTab
                    ? const BorderRadius.vertical(top: Radius.circular(22))
                    : BorderRadius.zero,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                  child: Container(
                    padding: EdgeInsets.only(bottom: bottomPad > 0 ? bottomPad : 8),
                    decoration: BoxDecoration(
                      color: barBg,
                      border: Border(top: BorderSide(color: borderCol, width: 0.6)),
                    ),
                    child: SizedBox(
                      height: 54,
                      child: _buildTabRow(fg, muted, 24),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabRow(Color fg, Color muted, double iconSize) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _navBtn(0, 'home-2-bold', 'home-2-linear', fg, muted, iconSize),
        _navBtn(1, 'folder-bold', 'folder-linear', fg, muted, iconSize),
        _navBtn(2, 'magnifer-bold', 'magnifer-linear', fg, muted, iconSize),
        _navBtn(3, 'settings-bold', 'settings-linear', fg, muted, iconSize),
      ],
    );
  }

  Widget _navBtn(int idx, String activeIcon, String idleIcon, Color fg, Color muted, double iconSize) {
    final active = widget.currentTab == idx;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTabChanged(idx);
        },
        child: Center(
          child: AnimatedScale(
            scale: active ? 1.04 : 1.0,
            duration: const Duration(milliseconds: 160),
            child: SolarIcon(
              active ? activeIcon : idleIcon,
              size: iconSize,
              color: active ? fg : muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniPlayer(
    BuildContext context,
    NexoryStore store,
    NexoryPlayer player,
    Track track,
    Color fg,
    Color muted,
    double blurSigma,
    bool isLight,
  ) {
    final style = store.miniPlayerStyle; // 'capsule' | 'standard' | 'minimal' | 'deck'
    final isCapsule = style == 'capsule';
    final isMinimal = style == 'minimal';
    final isDeck = style == 'deck';

    final hMargin = isCapsule ? 24.0 : 12.0;
    final radius = isCapsule
        ? 999.0
        : (store.miniCornerRadius == 'pill'
            ? 999.0
            : (store.miniCornerRadius == 'sharp' ? 6.0 : 16.0));
    final height = isMinimal ? 48.0 : 58.0;
    final coverRadius = store.miniCoverShape == 'circle'
        ? 999.0
        : (store.miniCoverShape == 'square' ? 4.0 : 10.0);

    final total = player.duration.inMilliseconds;
    final progress = total > 0 ? (player.position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;

    final baseBg = store.miniBgStyle == 'transparent'
        ? (isLight ? Colors.white.withValues(alpha: 0.55) : Colors.black.withValues(alpha: 0.42))
        : (isLight
            ? Colors.white.withValues(alpha: 0.92)
            : const Color(0xFF17171B).withValues(alpha: 0.88));
    final borderCol = isLight
        ? Colors.black.withValues(alpha: 0.07)
        : Colors.white.withValues(alpha: 0.08);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hMargin),
      child: GestureDetector(
        onTap: widget.onOpenFullPlayer,
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -220) {
            HapticFeedback.lightImpact();
            widget.onOpenFullPlayer();
          }
        },
        onHorizontalDragUpdate: (d) {
          setState(() => _swipeDx = (_swipeDx + d.delta.dx).clamp(-76.0, 76.0));
        },
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (_swipeDx < -34 || v < -340) {
            _runMiniGesture(store.gestureMiniLeft, player, store, track);
          } else if (_swipeDx > 34 || v > 340) {
            _runMiniGesture(store.gestureMiniRight, player, store, track);
          }
          setState(() => _swipeDx = 0);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (isDeck)
              Positioned(
                left: 12,
                right: 12,
                top: -5,
                height: height,
                child: Container(
                  decoration: BoxDecoration(
                    color: isLight
                        ? Colors.black.withValues(alpha: 0.06)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                ),
              ),
            AnimatedContainer(
              duration: _swipeDx == 0 ? const Duration(milliseconds: 180) : Duration.zero,
              transform: Matrix4.translationValues(_swipeDx * 0.35, 0, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: baseBg,
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(color: borderCol, width: 0.7),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isLight ? 0.08 : 0.45),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        if (store.miniBgStyle == 'cover' && (track.cover ?? '').isNotEmpty)
                          Positioned.fill(
                            child: Opacity(
                              opacity: 0.24,
                              child: ImageFiltered(
                                imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                                child: NexoryCover(url: track.cover, fit: BoxFit.cover),
                              ),
                            ),
                          ),
                        if (store.miniProgressStyle == 'fill')
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: progress,
                              child: Container(color: fg.withValues(alpha: 0.08)),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isMinimal ? 14 : 10),
                          child: Row(
                            children: [
                              if (!isMinimal) ...[
                                NexoryCover(
                                  url: track.cover,
                                  width: 40,
                                  height: 40,
                                  borderRadius: BorderRadius.circular(coverRadius),
                                ),
                                const SizedBox(width: 11),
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
                                        fontSize: 13.8,
                                        fontWeight: FontWeight.w600,
                                        height: 1.15,
                                      ),
                                    ),
                                    if (!isMinimal) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          if (store.showPlatformBadges) ...[
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
                                              margin: const EdgeInsets.only(right: 5),
                                              decoration: BoxDecoration(
                                                color: track.sourceColor.withValues(alpha: 0.22),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                track.sourceBadge,
                                                style: TextStyle(
                                                  color: track.sourceColor,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                          Expanded(
                                            child: Text(
                                              track.artist,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(color: muted, fontSize: 12),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  widget.onAddToPlaylist();
                                },
                                icon: Icon(DotifyIcons.add, size: 21, color: fg.withValues(alpha: 0.88)),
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
                                    : Icon(
                                        player.isPlaying ? DotifyIcons.pauseBold : DotifyIcons.playBold,
                                        size: 20,
                                        color: fg,
                                      ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                              ),
                            ],
                          ),
                        ),
                        if (store.miniProgressStyle == 'bottom_line')
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 2,
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: Colors.transparent,
                              valueColor: AlwaysStoppedAnimation<Color>(fg.withValues(alpha: 0.90)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
