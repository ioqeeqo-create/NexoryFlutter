import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import 'solar_icon.dart';

class FloatingDock extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final track = player.currentTrack;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final isLight = store.isLight;

    final glassBg = isLight
        ? Colors.white.withValues(alpha: (store.glassOpacity * 0.92).clamp(0.45, 0.95))
        : const Color(0xFF141418).withValues(alpha: store.glassOpacity.clamp(0.35, 0.95));
    final borderCol = isLight ? Colors.black.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.10);
    final fg = isLight ? const Color(0xFF111111) : Colors.white;
    final muted = isLight ? const Color(0xFF666670) : Colors.white.withValues(alpha: 0.55);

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
                  height: 58,
                  decoration: BoxDecoration(
                    color: glassBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderCol),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _navBtn(0, currentTab == 0 ? 'home-2-bold' : 'home-2-linear', fg, muted),
                      _navBtn(1, 'tv-linear', fg, muted),
                      _navBtn(2, 'magnifer-linear', fg, muted),
                      _navBtn(3, 'settings-linear', fg, muted),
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

  Widget _navBtn(int idx, String icon, Color fg, Color muted) {
    final active = currentTab == idx;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTabChanged(idx);
      },
      child: SizedBox(
        width: 68,
        height: 58,
        child: Center(
          child: SolarIcon(icon, size: 24, color: active ? fg : muted),
        ),
      ),
    );
  }

  Widget _buildMiniPlayer(
    BuildContext context,
    NexoryStore store,
    NexoryPlayer player,
    dynamic track,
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
    final height = isMinimal ? 46.0 : 62.0;
    final total = player.duration.inMilliseconds;
    final progress = total > 0 ? (player.position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hMargin),
      child: GestureDetector(
        onTap: onOpenFullPlayer,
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
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: isMinimal ? 14 : 10),
                    child: Row(
                      children: [
                        if (!isMinimal) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: (track.cover != null && track.cover!.isNotEmpty)
                                ? Image.network(track.cover!, width: 42, height: 42, fit: BoxFit.cover)
                                : Container(
                                    width: 42,
                                    height: 42,
                                    color: Colors.white10,
                                    child: Image.asset('assets/images/nexory-icon.png'),
                                  ),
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
                                  fontSize: isMinimal ? 14 : 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (!isMinimal)
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: muted, fontSize: 12.5),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            onAddToPlaylist();
                          },
                          icon: Icon(Icons.add, color: fg, size: 22),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        ),
                        IconButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            player.togglePlay();
                          },
                          icon: SolarIcon(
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
                      valueColor: AlwaysStoppedAnimation<Color>(fg.withValues(alpha: 0.85)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
