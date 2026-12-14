import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/halftone_cover.dart';
import '../widgets/solar_icon.dart';
import '../widgets/wave_dot_matrix.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenSearch;
  const HomeScreen({super.key, required this.onOpenSearch});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Track> _discoverTracks = [];

  @override
  void initState() {
    super.initState();
    _loadDiscover();
  }

  Future<void> _loadDiscover() async {
    final api = context.read<NexoryApi>();
    final store = context.read<NexoryStore>();
    var items = await api.soundCloudDiscover(limit: 12);
    if (items.isEmpty && store.yandexToken.trim().isNotEmpty) {
      try {
        items = await api.waveFetch(resetSession: false);
      } catch (_) {}
    }
    if (mounted) setState(() => _discoverTracks = items);
  }

  String _moodLabel(String id) {
    return kWaveMoods.firstWhere((m) => m.id == id, orElse: () => kWaveMoods.first).label;
  }

  void _openWaveSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF131317),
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
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Настройка Моей волны',
                      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 14),
                    const Text('Характер', style: TextStyle(color: Colors.white60, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kWaveDiversities.map((d) {
                        final active = store.waveDiversity == d.id;
                        return ChoiceChip(
                          label: Text(d.label),
                          selected: active,
                          selectedColor: Colors.white,
                          backgroundColor: const Color(0xFF1E1E24),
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
                    const SizedBox(height: 16),
                    const Text('Настроение', style: TextStyle(color: Colors.white60, fontSize: 13)),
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
                          backgroundColor: const Color(0xFF1E1E24),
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
                        child: const Text('Применить и обновить волну', style: TextStyle(fontWeight: FontWeight.w700)),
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

    final cards = _discoverTracks.isNotEmpty
        ? _discoverTracks
        : (store.recent.isNotEmpty ? store.recent : store.likes);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 170),
        children: [
          // Top bar: Logo left + Search icon right
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/images/nexory-icon.png', width: 32, height: 32),
              ),
              const SizedBox(width: 10),
              Text(
                'Nexory',
                style: TextStyle(color: fg, fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: widget.onOpenSearch,
                icon: SolarIcon('magnifer-linear', size: 22, color: fg),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2D Dot-Matrix Wave Centerpiece
          Center(
            child: WaveDotMatrix(
              isPlaying: player.isPlaying && player.isWaveMode,
              dotColor: store.isLight ? const Color(0xFF111111) : Colors.white,
              onTap: () => player.startMyWave(resetSession: false),
              onLongPress: _openWaveSheet,
            ),
          ),
          const SizedBox(height: 10),

          // Wave Title + Big White Play Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _openWaveSheet,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Моя волна',
                        style: TextStyle(
                          color: fg,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _moodLabel(store.waveMood),
                        style: TextStyle(
                          fontFamily: 'MedeoPixel',
                          color: muted,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
                    color: store.isLight ? const Color(0xFF111111) : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: player.isLoading && player.isWaveMode
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: store.isLight ? Colors.white : Colors.black,
                            ),
                          )
                        : SolarIcon(
                            (player.isPlaying && player.isWaveMode) ? 'pause-bold' : 'play-bold',
                            size: 24,
                            color: store.isLight ? Colors.white : Colors.black,
                          ),
                  ),
                ),
              ),
            ],
          ),

          if (player.errorMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                player.errorMessage!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Horizontal Halftone Discovery Cards
          if (cards.isNotEmpty)
            SizedBox(
              height: 204,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cards.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (ctx, i) {
                  final tr = cards[i];
                  return GestureDetector(
                    onTap: () => player.playQueue(cards, startIndex: i),
                    child: SizedBox(
                      width: 154,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HalftoneCover(url: tr.cover, size: 154, radius: 16),
                          const SizedBox(height: 8),
                          Text(
                            tr.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            tr.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
