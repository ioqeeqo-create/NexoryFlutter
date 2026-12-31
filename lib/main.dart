import 'dart:io' show Platform;
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/full_player_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'services/nexory_api.dart';
import 'services/nexory_audio_handler.dart';
import 'services/nexory_player.dart';
import 'services/nexory_store.dart';
import 'widgets/floating_dock.dart';
import 'widgets/track_sheets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));
  final store = NexoryStore();
  await store.init();
  final api = NexoryApi(store);

  // Register iOS MPNowPlayingInfoCenter + MPRemoteCommandCenter (Dynamic Island,
  // Lock Screen, Control Center, AirPods controls, background audio keep-alive).
  // Guarded to iOS so fresh CI-generated AndroidManifest (FlutterActivity) never crashes.
  NexoryAudioHandler? audioHandler;
  if (!kIsWeb && Platform.isIOS) {
    try {
      audioHandler = await AudioService.init<NexoryAudioHandler>(
        builder: () => NexoryAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.nexory.audio',
          androidNotificationChannelName: 'Nexory',
          androidNotificationOngoing: true,
        ),
      );
    } catch (_) {
      audioHandler = null;
    }
  }

  final player = NexoryPlayer(store: store, api: api, audioHandler: audioHandler);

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
          onAddToPlaylist: () => showPickPlaylistSheet(context, context.read<NexoryPlayer>().currentTrack),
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
              SearchScreen(onAddTrackToPlaylist: (tr) => showPickPlaylistSheet(context, tr)),
              const SettingsScreen(),
            ],
          ),
          FloatingDock(
            currentTab: _tab,
            onTabChanged: (i) => setState(() => _tab = i),
            onOpenFullPlayer: _openFullPlayer,
            onAddToPlaylist: () => showPickPlaylistSheet(context, context.read<NexoryPlayer>().currentTrack),
          ),
        ],
      ),
    );
  }
}
