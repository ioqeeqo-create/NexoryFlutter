import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/track.dart';
import 'screens/full_player_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'services/nexory_api.dart';
import 'services/nexory_player.dart';
import 'services/nexory_store.dart';
import 'widgets/floating_dock.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = NexoryStore();
  await store.init();
  final api = NexoryApi(store);
  final player = NexoryPlayer(store: store, api: api);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        Provider.value(value: api),
        ChangeNotifierProvider.value(value: player),
      ],
      child: const NexoryApp(),
    ),
  );
}

class NexoryApp extends StatelessWidget {
  const NexoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    return MaterialApp(
      title: 'Nexory',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: store.isLight ? Brightness.light : Brightness.dark,
        scaffoldBackgroundColor: store.bgColor,
        fontFamily: store.fontFamily,
      ),
      builder: (ctx, child) {
        final mq = MediaQuery.of(ctx);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(store.fontScale)),
          child: child ?? const SizedBox(),
        );
      },
      home: const NexoryShell(),
    );
  }
}

class NexoryShell extends StatefulWidget {
  const NexoryShell({super.key});

  @override
  State<NexoryShell> createState() => _NexoryShellState();
}

class _NexoryShellState extends State<NexoryShell> {
  int _tab = 0;

  void _openFullPlayer() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => FullPlayerScreen(
          onAddToPlaylist: () => _pickPlaylistDialog(context.read<NexoryPlayer>().currentTrack),
        ),
        transitionsBuilder: (_, anim, __, child) {
          return SlideTransition(
            position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            ),
            child: child,
          );
        },
      ),
    );
  }

  void _pickPlaylistDialog(Track? track) {
    if (track == null) return;
    final store = context.read<NexoryStore>();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141418),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Добавить в плейлист', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (store.playlists.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Сначала создай плейлист в Медиатеке', style: TextStyle(color: Colors.white60)),
                  )
                else
                  ...store.playlists.map((p) => ListTile(
                        title: Text(p.name, style: const TextStyle(color: Colors.white)),
                        subtitle: Text('${p.tracks.length} треков', style: const TextStyle(color: Colors.white54)),
                        onTap: () {
                          store.addTrackToPlaylist(p.id, track);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Добавлено в «${p.name}»')),
                          );
                        },
                      )),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    return Scaffold(
      backgroundColor: store.bgColor,
      body: Stack(
        children: [
          IndexedStack(
            index: _tab,
            children: [
              HomeScreen(onOpenSearch: () => setState(() => _tab = 2)),
              const LibraryScreen(),
              SearchScreen(onAddTrackToPlaylist: _pickPlaylistDialog),
              const SettingsScreen(),
            ],
          ),
          FloatingDock(
            currentTab: _tab,
            onTabChanged: (i) => setState(() => _tab = i),
            onOpenFullPlayer: _openFullPlayer,
            onAddToPlaylist: () => _pickPlaylistDialog(context.read<NexoryPlayer>().currentTrack),
          ),
        ],
      ),
    );
  }
}
