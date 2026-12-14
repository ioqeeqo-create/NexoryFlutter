import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/track.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/solar_icon.dart';

class SearchScreen extends StatefulWidget {
  final ValueChanged<Track> onAddTrackToPlaylist;
  const SearchScreen({super.key, required this.onAddTrackToPlaylist});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _source = 'yandex';
  List<Track> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _doSearch() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<NexoryApi>().search(q, _source);
      if (mounted) setState(() => _results = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final player = context.watch<NexoryPlayer>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Поиск', style: TextStyle(color: fg, fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                TextField(
                  controller: _ctrl,
                  style: TextStyle(color: fg),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _doSearch(),
                  decoration: InputDecoration(
                    hintText: 'Трек, артист или альбом...',
                    hintStyle: TextStyle(color: muted),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SolarIcon('magnifer-linear', size: 20, color: muted),
                    ),
                    suffixIcon: _ctrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _ctrl.clear();
                              setState(() => _results = []);
                            },
                            icon: Icon(Icons.close, color: muted),
                          )
                        : null,
                    filled: true,
                    fillColor: card,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _sourceChip('yandex', 'Яндекс', 'assets/images/source-yandex-music.png', fg, card),
                    const SizedBox(width: 8),
                    _sourceChip('vk', 'VK', 'assets/images/source-vk.png', fg, card),
                    const SizedBox(width: 8),
                    _sourceChip('soundcloud', 'SoundCloud', 'assets/images/source-soundcloud.png', fg, card),
                  ],
                ),
              ],
            ),
          ),

          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 170),
                itemCount: _results.length,
                itemBuilder: (ctx, i) {
                  final tr = _results[i];
                  final active = player.currentTrack?.key == tr.key;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: (tr.cover != null && tr.cover!.isNotEmpty)
                          ? Image.network(tr.cover!, width: 48, height: 48, fit: BoxFit.cover)
                          : Container(width: 48, height: 48, color: card, child: Image.asset('assets/images/nexory-icon.png')),
                    ),
                    title: Text(
                      tr.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? const Color(0xFFFF4D6D) : fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      tr.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.add, color: muted),
                      onPressed: () => widget.onAddTrackToPlaylist(tr),
                    ),
                    onTap: () => player.playQueue(_results, startIndex: i),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _sourceChip(String id, String label, String asset, Color fg, Color card) {
    final active = _source == id;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _source = id);
          if (_ctrl.text.trim().isNotEmpty) _doSearch();
        },
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: active ? fg : card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipOval(child: Image.asset(asset, width: 16, height: 16)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg,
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
}
