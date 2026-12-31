import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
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

  @override
  void initState() {
    super.initState();
    _loadFeed();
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

  ({String l1, String l2}) _greetingLines() {
    final h = DateTime.now().hour;
    if (h >= 0 && h < 6) return (l1: 'Тихие песни', l2: 'для ночи');
    if (h < 12) return (l1: 'Утренний ритм', l2: 'для старта');
    if (h < 18) return (l1: 'Твой саундтрек', l2: 'на день');
    return (l1: 'Вечерние треки', l2: 'после дел');
  }

  WaveMoodOption _currentMood(String id) {
    return kWaveMoods.firstWhere((m) => m.id == id, orElse: () => kWaveMoods.first);
  }

  void _openWaveSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121318),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Consumer<NexoryStore>(
          builder: (context, store, _) {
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
                    Text('Настройка Моей волны', style: store.headingStyle(19, color: Colors.white)),
                    const SizedBox(height: 14),
                    const Text('Настроение', style: TextStyle(color: Colors.white60, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kWaveMoods.map((m) {
                        final active = store.waveMood == m.id;
                        return ChoiceChip(
                          avatar: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: m.tint, shape: BoxShape.circle),
                          ),
                          label: Text(m.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1D1F27),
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
                    const Text('Характер', style: TextStyle(color: Colors.white60, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: kWaveDiversities.map((d) {
                        final active = store.waveDiversity == d.id;
                        return ChoiceChip(
                          label: Text(d.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1D1F27),
                          labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.waveDiversity = d.id);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text('Язык треков', style: TextStyle(color: Colors.white60, fontSize: 12.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: kWaveLanguages.map((l) {
                        final active = store.waveLanguage == l.id;
                        return ChoiceChip(
                          label: Text(l.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1D1F27),
                          labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            store.update(() => store.waveLanguage = l.id);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          context.read<NexoryPlayer>().startMyWave(resetSession: true);
                        },
                        child: const Text('Обновить волну', style: TextStyle(fontWeight: FontWeight.w700)),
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

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;
    final mood = _currentMood(store.waveMood);
    final greet = _greetingLines();

    final recentGrid = store.recent.take(6).toList();
    final forYouCards = _forYou.isNotEmpty
        ? _forYou
        : (store.likes.isNotEmpty ? store.likes.take(12).toList() : const <Track>[]);

    final waveSubtitle = [
      mood.label,
      if (store.waveLanguage == 'russian') 'Русские',
      if (store.waveLanguage == 'not-russian') 'Зарубежные',
      if (store.waveDiversity == 'discover') 'Новое',
      if (store.waveDiversity == 'favorite') 'Знакомое',
    ].join(' · ');

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _loadFeed,
        color: fg,
        backgroundColor: card,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 178),
          children: [
            // Top bar: Nexory icon + Search quick action
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset('assets/images/nexory-icon.png', width: 32, height: 32),
                ),
                const SizedBox(width: 10),
                Text('Nexory', style: store.headingStyle(17)),
                const Spacer(),
                GestureDetector(
                  onTap: _openWaveSheet,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: fg.withValues(alpha: 0.08)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: mood.tint, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 7),
                        Text(mood.label, style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: widget.onOpenSearch,
                  icon: SolarIcon('magnifer-linear', size: 22, color: fg),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Desktop-DNA Hero Greeting in Unbounded ExtraBold + Wave Action Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _openWaveSheet,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(greet.l1, style: store.headingStyle(26, height: 1.06)),
                        Text(greet.l2, style: store.headingStyle(26, color: muted, height: 1.12)),
                        const SizedBox(height: 6),
                        Text(
                          '$waveSubtitle ›',
                          style: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (player.isWaveMode && player.currentTrack != null) {
                      player.togglePlay();
                    } else {
                      player.startMyWave(resetSession: false);
                    }
                  },
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: fg,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: mood.tint.withValues(alpha: 0.32),
                          blurRadius: 22,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: player.isLoading && player.isWaveMode
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: store.bgColor),
                            )
                          : SolarIcon(
                              (player.isPlaying && player.isWaveMode) ? 'pause-bold' : 'play-bold',
                              size: 24,
                              color: store.bgColor,
                            ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // Halftone 2D Dot-Matrix Wave Centerpiece with Mood Glow
            Center(
              child: WaveDotMatrix(
                size: 268,
                isPlaying: player.isPlaying && player.isWaveMode,
                dotColor: store.isLight ? const Color(0xFF101114) : Colors.white,
                glowColor: mood.tint,
                onTap: () => player.startMyWave(resetSession: false),
                onLongPress: _openWaveSheet,
              ),
            ),

            if (player.errorMessage != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.28)),
                ),
                child: Text(player.errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
              ),
            ],

            // Compact 2-column "Недавние" Grid (like Apple Music / Spotify / Desktop)
            if (recentGrid.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Недавние', style: store.headingStyle(18)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recentGrid.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.85,
                ),
                itemBuilder: (ctx, i) {
                  final tr = recentGrid[i];
                  final active = player.currentTrack?.key == tr.key;
                  return GestureDetector(
                    onTap: () => player.playQueue(store.recent, startIndex: i, contextLabel: 'Недавние'),
                    onLongPress: () => showTrackContextMenu(context, tr),
                    child: Container(
                      padding: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: active ? fg.withValues(alpha: 0.12) : card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: fg.withValues(alpha: active ? 0.22 : 0.06)),
                      ),
                      child: Row(
                        children: [
                          NexoryCover(
                            url: tr.cover,
                            width: 54,
                            height: double.infinity,
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(13)),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tr.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: muted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],

            // "Для вас" Horizontal Halftone Carousel
            if (forYouCards.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Text('Для вас', style: store.headingStyle(18)),
                  const Spacer(),
                  if (_loadingFeed)
                    SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: muted)),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 204,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: forYouCards.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (ctx, i) {
                    final tr = forYouCards[i];
                    return GestureDetector(
                      onTap: () => player.playQueue(forYouCards, startIndex: i, contextLabel: 'Для вас'),
                      onLongPress: () => showTrackContextMenu(context, tr),
                      child: SizedBox(
                        width: 150,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HalftoneCover(url: tr.cover, size: 150, radius: 18),
                            const SizedBox(height: 8),
                            Text(
                              tr.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              tr.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            // "Чарты" Ranked List
            if (_charts.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text('Чарты', style: store.headingStyle(18)),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: fg.withValues(alpha: 0.06)),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _charts.take(8).length; i++) ...[
                      if (i > 0) Divider(color: fg.withValues(alpha: 0.05), height: 1, indent: 68),
                      _chartRow(context, _charts[i], i, player, fg, muted),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chartRow(BuildContext context, Track tr, int idx, NexoryPlayer player, Color fg, Color muted) {
    final active = player.currentTrack?.key == tr.key;
    final rank = tr.chartRank ?? (idx + 1);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$rank',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'MedeoMono',
                color: rank <= 3 ? const Color(0xFFFACC15) : muted,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          NexoryCover(url: tr.cover, width: 44, height: 44, borderRadius: BorderRadius.circular(10)),
        ],
      ),
      title: Text(
        tr.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: active ? const Color(0xFF1ED760) : fg,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        tr.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: muted, fontSize: 12),
      ),
      trailing: IconButton(
        icon: Icon(Icons.more_horiz_rounded, color: muted, size: 20),
        onPressed: () => showTrackContextMenu(context, tr),
      ),
      onTap: () => player.playQueue(_charts, startIndex: idx, contextLabel: 'Чарты'),
    );
  }
}
