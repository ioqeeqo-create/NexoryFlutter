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

/// Authentic Dotify Mobile bottom dock + mini-player:
/// - True iOS obsidian Liquid Glass tab bar (real BackdropFilter refraction, crisp specular rim, no muddy grey scrim)
/// - Full-sized Capsule mini-player (66px tall, 12px side margin, 48x48 cover, deep cover-tinted glass & crisp progress edge)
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
    final muted = isLight ? const Color(0xFF7B7E8A) : Colors.white.withValues(alpha: 0.48);
    final blurSigma = store.glassEnabled && store.glassType != 'none'
        ? store.effectiveBlur.clamp(16.0, 36.0)
        : 0.0;
    final tabStyle = store.tabStyle; // 'standard' | 'rounded' | 'floating' | 'compact'

    // Authentic deep translucent iOS glass tint (not milky grey!)
    final glassAlpha = isLight
        ? (0.76 + store.glassOpacity * 0.16).clamp(0.68, 0.92)
        : (0.68 + store.glassOpacity * 0.22).clamp(0.56, 0.88);
    final barBg = isLight
        ? Colors.white.withValues(alpha: glassAlpha)
        : const Color(0xFF0A0A0D).withValues(alpha: glassAlpha);
    final rimCol = isLight
        ? Colors.black.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.11);

    final isFloatingTab = tabStyle == 'floating' || tabStyle == 'compact';
    final isCompactTab = tabStyle == 'compact';
    final isRoundedTab = tabStyle == 'rounded';

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (track != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildMiniPlayer(context, store, player, track, fg, muted, blurSigma, isLight),
            ),
          if (isFloatingTab)
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompactTab ? 44 : 12,
                0,
                isCompactTab ? 44 : 12,
                bottomPad > 0 ? bottomPad + 4 : 14,
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isLight ? 0.10 : 0.55),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                    child: Container(
                      height: isCompactTab ? 54 : 62,
                      decoration: BoxDecoration(
                        color: barBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: rimCol, width: 0.7),
                        gradient: isLight
                            ? null
                            : LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.06),
                                  Colors.white.withValues(alpha: 0.01),
                                ],
                              ),
                      ),
                      child: _buildTabRow(fg, muted, isCompactTab ? 22 : 24),
                    ),
                  ),
                ),
              ),
            )
          else
            ClipRRect(
              borderRadius: isRoundedTab
                  ? const BorderRadius.vertical(top: Radius.circular(24))
                  : BorderRadius.zero,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: Container(
                  padding: EdgeInsets.only(bottom: bottomPad > 0 ? bottomPad : 8),
                  decoration: BoxDecoration(
                    color: barBg,
                    border: Border(top: BorderSide(color: rimCol, width: 0.6)),
                  ),
                  child: SizedBox(
                    height: 56,
                    child: _buildTabRow(fg, muted, 24),
                  ),
                ),
              ),
            ),
        ],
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

    // Full-presence Dotify Capsule matching the floating tab bar width (12px margin, 66px tall, 48x48 cover!)
    const hMargin = 12.0;
    final radius = isCapsule
        ? 999.0
        : (store.miniCornerRadius == 'pill'
            ? 999.0
            : (store.miniCornerRadius == 'sharp' ? 6.0 : 18.0));
    final height = isMinimal ? 50.0 : (isCapsule ? 66.0 : 60.0);
    final coverSize = isCapsule ? 48.0 : 42.0;
    final coverRadius = store.miniCoverShape == 'circle' || isCapsule
        ? 999.0
        : (store.miniCoverShape == 'square' ? 4.0 : 11.0);

    final total = player.duration.inMilliseconds;
    final progress = total > 0 ? (player.position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;

    final baseBg = store.miniBgStyle == 'transparent'
        ? (isLight ? Colors.white.withValues(alpha: 0.58) : Colors.black.withValues(alpha: 0.48))
        : (isLight
            ? Colors.white.withValues(alpha: 0.88)
            : const Color(0xFF121115).withValues(alpha: 0.82));
    final borderCol = isLight
        ? Colors.black.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.10);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: hMargin),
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
                left: 14,
                right: 14,
                top: -5,
                height: height,
                child: Container(
                  decoration: BoxDecoration(
                    color: isLight
                        ? Colors.black.withValues(alpha: 0.06)
                        : Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                ),
              ),
            AnimatedContainer(
              duration: _swipeDx == 0 ? const Duration(milliseconds: 180) : Duration.zero,
              transform: Matrix4.translationValues(_swipeDx * 0.35, 0, 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isLight ? 0.10 : 0.52),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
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
                    ),
                    child: Stack(
                      children: [
                        if (store.miniBgStyle == 'cover' && (track.cover ?? '').isNotEmpty)
                          Positioned.fill(
                            child: Opacity(
                              opacity: 0.36,
                              child: ImageFiltered(
                                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                                child: NexoryCover(url: track.cover, fit: BoxFit.cover),
                              ),
                            ),
                          ),
                        if (store.miniBgStyle == 'cover')
                          Positioned.fill(
                            child: Container(color: Colors.black.withValues(alpha: 0.42)),
                          ),
                        if (store.miniProgressStyle == 'fill')
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: progress,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: fg.withValues(alpha: 0.085),
                                  border: Border(
                                    right: BorderSide(color: fg.withValues(alpha: 0.12), width: 1),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: isMinimal ? 16 : (isCapsule ? 10 : 10)),
                          child: Row(
                            children: [
                              if (!isMinimal) ...[
                                NexoryCover(
                                  url: track.cover,
                                  width: coverSize,
                                  height: coverSize,
                                  borderRadius: BorderRadius.circular(coverRadius),
                                ),
                                const SizedBox(width: 12),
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
                                        fontSize: isCapsule ? 14.8 : 14.0,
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
                                              style: TextStyle(color: muted, fontSize: 12.5),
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
                                icon: Icon(DotifyIcons.add, size: 22, color: fg.withValues(alpha: 0.88)),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                              ),
                              IconButton(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  player.togglePlay();
                                },
                                icon: player.isLoading
                                    ? SizedBox(
                                        width: 19,
                                        height: 19,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                                      )
                                    : Icon(
                                        player.isPlaying ? DotifyIcons.pauseBold : DotifyIcons.playBold,
                                        size: 22,
                                        color: fg,
                                      ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 40, minHeight: 38),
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
