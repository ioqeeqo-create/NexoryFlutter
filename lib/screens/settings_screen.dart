import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';
import '../widgets/dotify_icons.dart';
import '../widgets/nexory_cover.dart';

/// Authentic Dotify Mobile Settings Root (frames 00:40 – 01:58):
/// Grouped matte dark cards with native iOS CupertinoPageRoute sub-pages,
/// centered title pill headers, wireframe visual previews, all 11 Dotify themes,
/// glass sliders, player/mini-player/gesture visual editors, and independent 5-platform services.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget page) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    final connectedCount = [
      store.yandexToken.isNotEmpty,
      store.hasSpotify,
      true, // Deezer zero-config
      true, // SoundCloud zero-config
      store.vkToken.isNotEmpty,
    ].where((x) => x).length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 175),
        children: [
          // Clean local status header (no Dotify cloud account bloat!)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset('assets/images/nexory-icon.png', width: 48, height: 48),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nexory Mobile', style: store.headingStyle(17)),
                      const SizedBox(height: 3),
                      Text(
                        'Локальный режим · $connectedCount/5 площадок активны',
                        style: TextStyle(color: muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _sectionHeader('Приложение', muted),
          _groupCard(card, [
            _navRow(
              icon: Icon(DotifyIcons.settings, size: 21, color: fg),
              title: 'Основные',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _GeneralSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.volume, size: 21, color: fg),
              title: 'Аудио',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _AudioSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.database, size: 21, color: fg),
              title: 'Кэш',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _CacheSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.proxyRoute, size: 21, color: fg),
              title: 'Прокси',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _ProxySettingsPage()),
            ),
          ], fg),

          const SizedBox(height: 22),
          _sectionHeader('Интерфейс', muted),
          _groupCard(card, [
            _navRow(
              icon: Icon(DotifyIcons.appearance, size: 21, color: fg),
              title: 'Вид',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _AppearanceSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.playerGrid, size: 21, color: fg),
              title: 'Плеер',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _PlayerSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.miniPlayer, size: 21, color: fg),
              title: 'Мини плеер',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _MiniPlayerSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.cursor, size: 21, color: fg),
              title: 'Жесты',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _GesturesSettingsPage()),
            ),
            _navRow(
              icon: Icon(DotifyIcons.slidersH, size: 21, color: fg),
              title: 'Кастомизация',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _CustomizationSettingsPage()),
            ),
          ], fg),

          const SizedBox(height: 22),
          _sectionHeader('Сервисы и площадки', muted),
          _groupCard(card, [
            _navRow(
              icon: Image.asset('assets/images/source-yandex-music.png', width: 22, height: 22),
              title: 'Яндекс Музыка',
              trailingText: store.yandexToken.isNotEmpty ? (store.yandexUser.isNotEmpty ? store.yandexUser : 'Подкл.') : 'Не подключено',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _ServicesSettingsPage(initialFocus: 'yandex')),
            ),
            _navRow(
              icon: SvgPicture.asset('assets/images/source-spotify.svg', width: 22, height: 22),
              title: 'Spotify',
              trailingText: store.hasSpotify ? 'Подкл.' : 'Ключ API',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _ServicesSettingsPage(initialFocus: 'spotify')),
            ),
            _navRow(
              icon: SvgPicture.asset('assets/images/source-deezer.svg', width: 22, height: 22),
              title: 'Deezer',
              trailingText: store.deezerArl.isNotEmpty ? 'ARL' : 'Авто',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _ServicesSettingsPage(initialFocus: 'deezer')),
            ),
            _navRow(
              icon: Image.asset('assets/images/source-soundcloud.png', width: 22, height: 22),
              title: 'SoundCloud',
              trailingText: store.scClientId.isNotEmpty ? 'Свой CID' : 'Авто',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _ServicesSettingsPage(initialFocus: 'soundcloud')),
            ),
            _navRow(
              icon: Image.asset('assets/images/source-vk.png', width: 22, height: 22),
              title: 'VK Музыка',
              trailingText: store.vkToken.isNotEmpty ? 'Подкл.' : 'Токен',
              fg: fg,
              muted: muted,
              onTap: () => _push(context, const _ServicesSettingsPage(initialFocus: 'vk')),
            ),
          ], fg),
        ],
      ),
    );
  }
}

// ============================================================================
// Shared Dotify Settings Scaffold & UI Primitives
// ============================================================================

Widget _sectionHeader(String title, Color muted) => Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Text(title, style: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w500)),
    );

Widget _groupCard(Color card, List<Widget> children, Color fg) {
  final spaced = <Widget>[];
  for (int i = 0; i < children.length; i++) {
    spaced.add(children[i]);
    if (i < children.length - 1) {
      spaced.add(Divider(height: 1, thickness: 0.5, indent: 50, color: fg.withValues(alpha: 0.06)));
    }
  }
  return Container(
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
    clipBehavior: Clip.antiAlias,
    child: Column(children: spaced),
  );
}

Widget _navRow({
  required Widget icon,
  required String title,
  String? subtitle,
  String? trailingText,
  required Color fg,
  required Color muted,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(width: 24, height: 24, child: Center(child: icon)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w500)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle, style: TextStyle(color: muted, fontSize: 12)),
                  ),
              ],
            ),
          ),
          if (trailingText != null) ...[
            Text(trailingText, style: TextStyle(color: muted, fontSize: 13)),
            const SizedBox(width: 6),
          ],
          Icon(DotifyIcons.chevronRight, color: muted, size: 17),
        ],
      ),
    ),
  );
}

/// Authentic Dotify Sub-page Scaffold with `<` circular back button + centered title pill (00:41, 00:56, 01:03, 01:33)
class _DotifySubPage extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DotifySubPage({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final card = store.cardColor;

    return Scaffold(
      backgroundColor: store.bgColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: card, shape: BoxShape.circle),
                      child: Icon(DotifyIcons.chevronLeft, color: fg, size: 20),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(999)),
                      child: Text(title, style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _dotifySwitchRow({
  required String title,
  String? subtitle,
  Widget? leading,
  required bool value,
  required Color fg,
  required Color muted,
  required ValueChanged<bool> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    child: Row(
      children: [
        if (leading != null) ...[
          SizedBox(width: 24, height: 24, child: Center(child: leading)),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500)),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(subtitle, style: TextStyle(color: muted, fontSize: 12)),
                ),
            ],
          ),
        ),
        CupertinoSwitch(
          value: value,
          activeTrackColor: Colors.white,
          thumbColor: value ? Colors.black : Colors.white,
          inactiveTrackColor: Colors.white24,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            onChanged(v);
          },
        ),
      ],
    ),
  );
}

// ============================================================================
// 1. Основные (frames 00:41 – 00:53)
// ============================================================================

class _GeneralSettingsPage extends StatelessWidget {
  const _GeneralSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    const platformNames = {
      'auto': 'Авто',
      'yandex': 'Yandex',
      'spotify': 'Spotify',
      'deezer': 'Deezer',
      'soundcloud': 'SoundCloud',
      'vk': 'VK',
    };

    return _DotifySubPage(
      title: 'Основные',
      children: [
        _sectionHeader('Основные', muted),
        _groupCard(card, [
          _navRow(
            icon: Icon(DotifyIcons.layers, size: 20, color: fg),
            title: 'Платформа',
            subtitle: 'Откуда «Мой вкус» и рекомендации',
            trailingText: platformNames[store.defaultPlatform] ?? 'Авто',
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: platformNames.entries.map((e) => (e.key, e.value)).toList(),
              current: store.defaultPlatform,
              onPick: (v) => store.update(() => store.defaultPlatform = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.playlistAdd, size: 20, color: fg),
            title: 'Куда добавлять треки',
            subtitle: 'Куда встаёт трек, добавленный в плейлист',
            trailingText: store.addTrackPosition == 'end' ? 'В конец' : 'В начало',
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('start', 'В начало'), ('end', 'В конец')],
              current: store.addTrackPosition,
              onPick: (v) => store.update(() => store.addTrackPosition = v),
            ),
          ),
        ], fg),

        // Restore on launch with live animated preview (frames 00:46 – 00:53!)
        const SizedBox(height: 22),
        _sectionHeader('Восстановление при запуске', muted),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              // Animated skeleton preview showing queue & mini-player state!
              Container(
                height: 112,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Queue lines
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: (store.restoreOnLaunch == 'queue' || store.restoreOnLaunch == 'track_queue') ? 1.0 : 0.22,
                      child: Column(
                        children: [
                          Container(height: 8, decoration: BoxDecoration(color: fg.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(4))),
                          const SizedBox(height: 6),
                          Container(height: 8, width: 220, decoration: BoxDecoration(color: fg.withValues(alpha: 0.30), borderRadius: BorderRadius.circular(4))),
                        ],
                      ),
                    ),
                    // Mini-player bar
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: (store.restoreOnLaunch == 'track' || store.restoreOnLaunch == 'track_queue') ? 1.0 : 0.22,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: fg.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Container(width: 22, height: 22, decoration: BoxDecoration(color: fg.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(6))),
                            const SizedBox(width: 10),
                            Expanded(child: Container(height: 7, decoration: BoxDecoration(color: fg.withValues(alpha: 0.30), borderRadius: BorderRadius.circular(4)))),
                            const SizedBox(width: 16),
                            Icon(DotifyIcons.playBold, size: 15, color: fg),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [
                    ('none', 'Ничего'),
                    ('track', 'Трек'),
                    ('queue', 'Очередь'),
                    ('track_queue', 'Трек и очередь'),
                  ].map((item) {
                    final active = store.restoreOnLaunch == item.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          store.update(() => store.restoreOnLaunch = item.$1);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active ? fg : fg.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.$2,
                            style: TextStyle(
                              color: active ? (store.isLight ? Colors.white : Colors.black) : muted,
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
            ],
          ),
        ),

        const SizedBox(height: 22),
        _sectionHeader('Плеер', muted),
        _groupCard(card, [
          _dotifySwitchRow(
            title: 'Продолжать очередь',
            subtitle: 'Когда очередь закончится, дальше играет подборка по ней',
            value: store.continueQueue,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.continueQueue = v),
          ),
        ], fg),
      ],
    );
  }
}

// ============================================================================
// 2. Аудио (frames 00:56 – 00:58)
// ============================================================================

class _AudioSettingsPage extends StatelessWidget {
  const _AudioSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    const qualities = [
      ('medium', 'Среднее', '256 kbps'),
      ('high', 'Высокое', '320 kbps'),
      ('lossless', 'Максимальное', 'от 1411 кбит/с (FLAC)'),
    ];

    return _DotifySubPage(
      title: 'Аудио',
      children: [
        _sectionHeader('Качество звука', muted),
        _groupCard(
          card,
          qualities.map((q) {
            final active = store.audioQuality == q.$1;
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                store.update(() => store.audioQuality = q.$1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(DotifyIcons.waveform, size: 21, color: active ? fg : muted),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(q.$2, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500)),
                          Text(q.$3, style: TextStyle(color: muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    if (active) Icon(DotifyIcons.check, color: fg, size: 19),
                  ],
                ),
              ),
            );
          }).toList(),
          fg,
        ),
        const SizedBox(height: 22),
        _sectionHeader('Бесшовное воспроизведение', muted),
        _groupCard(card, [
          _dotifySwitchRow(
            leading: Icon(DotifyIcons.infinity, size: 20, color: fg),
            title: 'Бесшовное воспроизведение',
            subtitle: 'Без пауз между треками',
            value: store.gaplessPlayback,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.gaplessPlayback = v),
          ),
          _dotifySwitchRow(
            leading: Icon(DotifyIcons.crossfade, size: 20, color: fg),
            title: 'Кроссфейд',
            subtitle: 'Трек тает в следующий',
            value: store.crossfadeEnabled,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.crossfadeEnabled = v),
          ),
        ], fg),
        const SizedBox(height: 22),
        _sectionHeader('Нормализация и цензура', muted),
        _groupCard(card, [
          _dotifySwitchRow(
            leading: Icon(DotifyIcons.eqVertical, size: 20, color: fg),
            title: 'Нормализация громкости',
            subtitle: 'Одинаковая громкость треков',
            value: store.loudnessNorm,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.loudnessNorm = v),
          ),
          _dotifySwitchRow(
            leading: Icon(DotifyIcons.verifiedBold, size: 20, color: fg),
            title: 'Режим без цензуры',
            subtitle: 'Авто-поиск оригинала на других площадках, если трек зацензурен или недоступен',
            value: store.uncensoredFallback,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.uncensoredFallback = v),
          ),
          _dotifySwitchRow(
            leading: Icon(DotifyIcons.headphones, size: 20, color: fg),
            title: 'Музыка после закрытия',
            subtitle: 'Играет дальше, когда смахиваете приложение',
            value: store.playAfterClose,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.playAfterClose = v),
          ),
        ], fg),
      ],
    );
  }
}

// ============================================================================
// 3. Вид — Appearance (frames 01:03 – 01:30!)
// ============================================================================

class _AppearanceSettingsPage extends StatelessWidget {
  const _AppearanceSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    const fontNames = {
      'MedeoSans': 'Medeo Sans',
      'RobotoFlex': 'Roboto Flex',
      'Inter': 'Inter',
      'MinecraftRus': 'Minecraft',
      'Unbounded': 'Unbounded',
    };
    const tabStyleNames = {
      'standard': ('Стандартный', 'Панель во всю нижнюю кромку'),
      'rounded': ('Закруглённый', 'Та же панель со скруглёнными верхними углами'),
      'floating': ('Плавающий', 'Панель парит над кромкой'),
      'compact': ('Компактный', 'Меньшая и узкая панель над кромкой'),
    };
    const glassNames = {
      'balance': 'Баланс',
      'ultra': 'Ультра',
      'none': 'Без блюра',
    };

    return _DotifySubPage(
      title: 'Вид',
      children: [
        // 1. Режим темы — 3 wireframe cards (Системная / Тёмная / Светлая) — frame 01:03
        _sectionHeader('Режим темы', muted),
        Row(
          children: [
            _themeModeCard(
              label: 'Системная',
              active: store.themeMode == 'system',
              topLeftBg: Colors.white,
              bottomRightBg: const Color(0xFF1D1D22),
              fg: fg,
              muted: muted,
              onTap: () => store.update(() => store.themeMode = 'system'),
            ),
            const SizedBox(width: 10),
            _themeModeCard(
              label: 'Тёмная',
              active: store.themeMode == 'dark',
              topLeftBg: const Color(0xFF1C1C20),
              bottomRightBg: const Color(0xFF1C1C20),
              fg: fg,
              muted: muted,
              onTap: () => store.update(() => store.themeMode = 'dark'),
            ),
            const SizedBox(width: 10),
            _themeModeCard(
              label: 'Светлая',
              active: store.themeMode == 'light',
              topLeftBg: const Color(0xFFE5E6EB),
              bottomRightBg: const Color(0xFFE5E6EB),
              fg: fg,
              muted: muted,
              onTap: () => store.update(() => store.themeMode = 'light'),
            ),
          ],
        ),

        // 2. Тема — 11 Dotify themes in 4-column swatch grid (frames 01:03 – 01:06!)
        const SizedBox(height: 22),
        _sectionHeader('Тема', muted),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 12,
            childAspectRatio: 0.96,
          ),
          itemCount: kDotifyThemes.length,
          itemBuilder: (_, i) {
            final t = kDotifyThemes[i];
            final active = store.themePreset == t.id;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                store.update(() => store.themePreset = t.id);
              },
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: t.bgDark,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? fg : fg.withValues(alpha: 0.12),
                          width: active ? 2.0 : 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 6,
                            width: 32,
                            decoration: BoxDecoration(color: t.swatchTop, borderRadius: BorderRadius.circular(3)),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            height: 6,
                            width: 44,
                            decoration: BoxDecoration(color: t.swatchMid, borderRadius: BorderRadius.circular(3)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    t.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? fg : muted,
                      fontSize: 10.8,
                      height: 1.15,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // 3. Стиль вкладок / Показывать площадки / Шрифт / Размер шрифта (frames 01:08 – 01:10)
        const SizedBox(height: 22),
        _groupCard(card, [
          _navRow(
            icon: Icon(DotifyIcons.miniPlayer, size: 20, color: fg),
            title: 'Стиль вкладок',
            subtitle: tabStyleNames[store.tabStyle]?.$1 ?? 'Стандартный',
            fg: fg,
            muted: muted,
            onTap: () => _openTabStyleSheet(context, store, tabStyleNames),
          ),
          _dotifySwitchRow(
            title: 'Показывать площадки',
            subtitle: 'Отображает площадки трека в плеере и карточке',
            value: store.showPlatformBadges,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.showPlatformBadges = v),
          ),
          _navRow(
            icon: Icon(DotifyIcons.edit, size: 20, color: fg),
            title: 'Шрифт',
            subtitle: 'Шрифт всего приложения',
            trailingText: fontNames[store.fontFamily] ?? store.fontFamily,
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: fontNames.entries.map((e) => (e.key, e.value)).toList(),
              current: store.fontFamily,
              onPick: (v) => store.update(() => store.fontFamily = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Размер шрифта', style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500)),
                    const Spacer(),
                    Text('${(14 * store.fontScale).round()}px', style: TextStyle(color: muted, fontSize: 13)),
                  ],
                ),
                Slider(
                  value: store.fontScale,
                  min: 0.85,
                  max: 1.22,
                  activeColor: fg,
                  inactiveColor: fg.withValues(alpha: 0.16),
                  onChanged: (v) => store.update(() => store.fontScale = v),
                ),
              ],
            ),
          ),
        ], fg),

        // 4. Прозрачность + Тип стекла + 4 Sliders (frames 01:26 – 01:30!)
        const SizedBox(height: 18),
        _groupCard(card, [
          _dotifySwitchRow(
            title: 'Прозрачность',
            subtitle: store.glassEnabled ? 'Включено (${(store.glassOpacity * 100).round()}%)' : 'Выключено',
            value: store.glassEnabled,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.glassEnabled = v),
          ),
          _navRow(
            icon: Icon(DotifyIcons.layers, size: 20, color: fg),
            title: 'Тип стекла',
            subtitle: 'Насколько стекло нагружает телефон',
            trailingText: glassNames[store.glassType] ?? 'Баланс',
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('balance', 'Баланс'), ('ultra', 'Ультра'), ('none', 'Без блюра')],
              current: store.glassType,
              onPick: (v) => store.update(() => store.glassType = v),
            ),
          ),
          _sliderTile(
            label: 'Уровень прозрачности',
            valueLabel: '${(store.glassOpacity * 100).round()}%',
            value: store.glassOpacity,
            min: 0.05,
            max: 0.90,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.glassOpacity = v),
          ),
          _sliderTile(
            label: 'Размытие стекла',
            valueLabel: '${store.glassBlur.round()}px',
            value: store.glassBlur,
            min: 0,
            max: 40,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.glassBlur = v),
          ),
          _sliderTile(
            label: 'Размытие фона',
            valueLabel: '${store.bgBlur.round()}px',
            value: store.bgBlur,
            min: 0,
            max: 40,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.bgBlur = v),
          ),
          _sliderTile(
            label: 'Затемнение фона',
            valueLabel: '${(store.bgDim * 100).round()}%',
            value: store.bgDim,
            min: 0.0,
            max: 0.85,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.bgDim = v),
          ),
        ], fg),
      ],
    );
  }

  Widget _themeModeCard({
    required String label,
    required bool active,
    required Color topLeftBg,
    required Color bottomRightBg,
    required Color fg,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(
          children: [
            Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [topLeftBg, bottomRightBg],
                  stops: const [0.49, 0.51],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: active ? fg : fg.withValues(alpha: 0.14),
                  width: active ? 2 : 0.8,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 28, height: 4, decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 5),
                    Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(2))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(color: active ? fg : muted, fontSize: 12.5, fontWeight: active ? FontWeight.w600 : FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }

  void _openTabStyleSheet(
    BuildContext context,
    NexoryStore store,
    Map<String, (String, String)> tabStyleNames,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111114),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99))),
              const SizedBox(height: 14),
              for (final e in tabStyleNames.entries)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    store.update(() => store.tabStyle = e.key);
                    Navigator.pop(ctx);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 32,
                          alignment: Alignment.bottomCenter,
                          padding: EdgeInsets.all(e.key == 'floating' || e.key == 'compact' ? 4 : 0),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D1D22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Container(
                            height: 10,
                            width: e.key == 'compact' ? 28 : double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white30,
                              borderRadius: e.key == 'floating' || e.key == 'compact'
                                  ? BorderRadius.circular(99)
                                  : (e.key == 'rounded'
                                      ? const BorderRadius.vertical(top: Radius.circular(6))
                                      : BorderRadius.zero),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.value.$1, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                              Text(e.value.$2, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            ],
                          ),
                        ),
                        if (store.tabStyle == e.key) const Icon(DotifyIcons.check, color: Colors.white, size: 19),
                      ],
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

Widget _sliderTile({
  required String label,
  required String valueLabel,
  required double value,
  required double min,
  required double max,
  required Color fg,
  required Color muted,
  required ValueChanged<double> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
    child: Column(
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(color: fg, fontSize: 14.5)),
            const Spacer(),
            Text(valueLabel, style: TextStyle(color: muted, fontSize: 13)),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: fg,
          inactiveColor: fg.withValues(alpha: 0.16),
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

// ============================================================================
// 4. Плеер (frames 01:33 – 01:36)
// ============================================================================

class _PlayerSettingsPage extends StatelessWidget {
  const _PlayerSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final liveCover = context.watch<NexoryPlayer>().currentTrack?.cover;
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    const styles = [
      ('standard', 'Стандартный'),
      ('vinyl', 'Пластинка'),
      ('large', 'Большой'),
    ];
    const bgs = [
      ('standard', 'Стандартный'),
      ('blob', 'Пятно'),
      ('blur', 'Размытие'),
      ('dim', 'Затемнение'),
      ('animated', 'Анимированный'),
    ];
    const seekbars = [
      ('wave', 'Волновой'),
      ('live', 'Живая волна'),
      ('classic', 'Классический'),
      ('thin', 'Тонкий'),
      ('smooth', 'Плавный'),
      ('wavy', 'Волнистый'),
      ('shimmer', 'Переливы'),
    ];

    return _DotifySubPage(
      title: 'Плеер',
      children: [
        _sectionHeader('Стиль плеера', muted),
        _groupCard(
          card,
          styles.map((s) {
            final active = store.fpDisplayMode == s.$1;
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                store.update(() => store.fpDisplayMode = s.$1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    _playerMiniThumb(s.$1, liveCover),
                    const SizedBox(width: 14),
                    Expanded(child: Text(s.$2, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500))),
                    if (active) Icon(DotifyIcons.check, color: fg, size: 19),
                  ],
                ),
              ),
            );
          }).toList(),
          fg,
        ),

        const SizedBox(height: 22),
        _sectionHeader('Фон плеера', muted),
        _groupCard(
          card,
          bgs.map((b) {
            final active = store.fpBgMode == b.$1;
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                store.update(() => store.fpBgMode = b.$1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    _bgMiniThumb(b.$1, liveCover),
                    const SizedBox(width: 14),
                    Expanded(child: Text(b.$2, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500))),
                    if (active) Icon(DotifyIcons.check, color: fg, size: 19),
                  ],
                ),
              ),
            );
          }).toList(),
          fg,
        ),

        const SizedBox(height: 22),
        _groupCard(card, [
          _navRow(
            icon: Icon(DotifyIcons.listMenu, size: 20, color: fg),
            title: 'Заголовок',
            subtitle: 'Где стоит название трека',
            trailingText: store.fpTitleAlign == 'left' ? 'Слева' : 'По центру',
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('left', 'Слева'), ('center', 'По центру')],
              current: store.fpTitleAlign,
              onPick: (v) => store.update(() => store.fpTitleAlign = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.waveform, size: 20, color: fg),
            title: 'Ползунок',
            subtitle: 'Вид полосы перемотки',
            trailingText: seekbars.firstWhere((e) => e.$1 == store.seekbarStyle, orElse: () => seekbars.first).$2,
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: seekbars,
              current: store.seekbarStyle,
              onPick: (v) => store.update(() => store.seekbarStyle = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.playBold, size: 18, color: fg),
            title: 'Кнопка воспроизведения',
            subtitle: 'Форма кнопки воспроизведения',
            trailingText: store.fpPlayBtnShape == 'circle'
                ? 'Круг'
                : (store.fpPlayBtnShape == 'minimal' ? 'Чистый' : 'Пилюля'),
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('pill', 'Пилюля'), ('circle', 'Круг'), ('minimal', 'Чистый')],
              current: store.fpPlayBtnShape,
              onPick: (v) => store.update(() => store.fpPlayBtnShape = v),
            ),
          ),
        ], fg),
      ],
    );
  }

  Widget _playerMiniThumb(String mode, String? liveCover) {
    Widget art({double? w, double? h, BoxFit fit = BoxFit.cover}) {
      if ((liveCover ?? '').isNotEmpty) {
        return NexoryCover(url: liveCover, width: w, height: h, fit: fit);
      }
      return Image.asset('assets/dotify/preview-cover.webp', width: w, height: h, fit: fit);
    }

    return Container(
      width: 42,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFF18181C),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: mode == 'large'
          ? Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 32,
                  child: art(),
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 0.72, 1.0],
                      colors: [Colors.transparent, Color(0xCC141418), Color(0xFF141418)],
                    ),
                  ),
                ),
              ],
            )
          : Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(mode == 'vinyl' ? 99 : 5),
                child: art(w: 26, h: 26),
              ),
            ),
    );
  }

  Widget _bgMiniThumb(String bg, String? liveCover) {
    Widget base = (liveCover ?? '').isNotEmpty
        ? NexoryCover(url: liveCover, width: 42, height: 52, fit: BoxFit.cover)
        : Image.asset('assets/dotify/preview-cover.webp', width: 42, height: 52, fit: BoxFit.cover);

    return Container(
      width: 42,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFF16161A),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: bg == 'standard' ? 0.25 : (bg == 'dim' ? 0.40 : 0.85),
            child: base,
          ),
          Container(
            color: Colors.black.withValues(alpha: bg == 'animated' ? 0.25 : 0.45),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 5. Мини плеер (frames 01:40 – 01:41)
// ============================================================================

class _MiniPlayerSettingsPage extends StatelessWidget {
  const _MiniPlayerSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final liveTrack = context.watch<NexoryPlayer>().currentTrack;
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    const styles = [
      ('capsule', 'Капсула'),
      ('standard', 'Стандартный'),
      ('minimal', 'Минимализм'),
      ('deck', 'Колода'),
    ];

    return _DotifySubPage(
      title: 'Мини плеер',
      children: [
        // Live mini-player preview with real cover art (frame 01:40)
        Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(store.miniPlayerStyle == 'capsule' ? 999 : 16),
          ),
          child: Row(
            children: [
              if (store.miniPlayerStyle != 'minimal') ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(
                    store.miniCoverShape == 'circle' ? 99 : (store.miniCoverShape == 'square' ? 4 : 9),
                  ),
                  child: (liveTrack?.cover ?? '').isNotEmpty
                      ? NexoryCover(url: liveTrack!.cover, width: 38, height: 38)
                      : Image.asset('assets/dotify/preview-cover.webp', width: 38, height: 38, fit: BoxFit.cover),
                ),
                const SizedBox(width: 11),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      liveTrack?.title ?? 'Название трека',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      liveTrack?.artist ?? 'Исполнитель',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Icon(DotifyIcons.add, color: fg.withValues(alpha: 0.85), size: 19),
              const SizedBox(width: 12),
              Icon(DotifyIcons.playBold, color: fg, size: 19),
            ],
          ),
        ),

        const SizedBox(height: 22),
        _sectionHeader('Стиль', muted),
        _groupCard(
          card,
          styles.map((s) {
            final active = store.miniPlayerStyle == s.$1;
            final isCap = s.$1 == 'capsule';
            final isMin = s.$1 == 'minimal';
            final isDeck = s.$1 == 'deck';
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                store.update(() {
                  store.miniPlayerStyle = s.$1;
                  if (s.$1 == 'capsule') {
                    store.miniBgStyle = 'cover';
                    store.miniCoverShape = 'circle';
                    store.miniCornerRadius = 'pill';
                    store.miniProgressStyle = 'fill';
                  } else if (s.$1 == 'standard') {
                    store.miniBgStyle = 'standard';
                    store.miniCoverShape = 'rounded';
                    store.miniCornerRadius = 'rounded';
                    store.miniProgressStyle = 'bottom_line';
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: fg.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(isCap ? 99 : 8),
                        border: isDeck ? Border(top: BorderSide(color: fg.withValues(alpha: 0.25), width: 2)) : null,
                      ),
                      child: Row(
                        children: [
                          if (!isMin)
                            Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: fg.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(isCap ? 99 : 3),
                              ),
                            ),
                          const Spacer(),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(color: fg.withValues(alpha: 0.65), shape: BoxShape.circle),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(s.$2, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500))),
                    if (active) Icon(DotifyIcons.check, color: fg, size: 19),
                  ],
                ),
              ),
            );
          }).toList(),
          fg,
        ),

        const SizedBox(height: 20),
        _groupCard(card, [
          _navRow(
            icon: Icon(DotifyIcons.palette, size: 20, color: fg),
            title: 'Фон',
            subtitle: 'Фон мини-плеера',
            trailingText: store.miniBgStyle == 'cover' ? 'Обложка' : (store.miniBgStyle == 'transparent' ? 'Прозрачный' : 'Стандартный'),
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('standard', 'Стандартный'), ('cover', 'Обложка'), ('transparent', 'Прозрачный')],
              current: store.miniBgStyle,
              onPick: (v) => store.update(() => store.miniBgStyle = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.image, size: 20, color: fg),
            title: 'Форма обложки',
            subtitle: 'Форма обложки в нём',
            trailingText: store.miniCoverShape == 'circle' ? 'Круглая' : (store.miniCoverShape == 'square' ? 'Квадратная' : 'Закруглённая'),
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('rounded', 'Закруглённая'), ('circle', 'Круглая'), ('square', 'Квадратная')],
              current: store.miniCoverShape,
              onPick: (v) => store.update(() => store.miniCoverShape = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.appearance, size: 20, color: fg),
            title: 'Скругление границ',
            subtitle: 'Форма его краёв',
            trailingText: store.miniCornerRadius == 'pill' ? 'Капсула' : (store.miniCornerRadius == 'sharp' ? 'Острые' : 'Закруглённое'),
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('rounded', 'Закруглённое'), ('pill', 'Капсула'), ('sharp', 'Острые')],
              current: store.miniCornerRadius,
              onPick: (v) => store.update(() => store.miniCornerRadius = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.slidersH, size: 20, color: fg),
            title: 'Индикатор прогресса',
            subtitle: 'Где виден прогресс',
            trailingText: store.miniProgressStyle == 'fill' ? 'Заливка' : (store.miniProgressStyle == 'none' ? 'Скрыт' : 'Линия внизу'),
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: const [('bottom_line', 'Линия внизу'), ('fill', 'Заливка'), ('none', 'Скрыт')],
              current: store.miniProgressStyle,
              onPick: (v) => store.update(() => store.miniProgressStyle = v),
            ),
          ),
        ], fg),
      ],
    );
  }
}

// ============================================================================
// 6. Жесты (frames 01:45 – 01:50!)
// ============================================================================

class _GesturesSettingsPage extends StatefulWidget {
  const _GesturesSettingsPage();

  @override
  State<_GesturesSettingsPage> createState() => _GesturesSettingsPageState();
}

class _GesturesSettingsPageState extends State<_GesturesSettingsPage> {
  final Map<String, bool> _rightSelected = {};

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    const tapActions = {
      'off': 'Отключено',
      'like': 'Лайк',
      'play_pause': 'Пауза / Плей',
      'next': 'Следующий',
      'prev': 'Предыдущий',
      'lyrics': 'Текст песни',
    };

    return _DotifySubPage(
      title: 'Жесты',
      children: [
        _gestureCard(
          keyId: 'track',
          title: 'Треки',
          leftVal: store.gestureTrackLeft,
          rightVal: store.gestureTrackRight,
          options: const [('off', 'Отключено'), ('like', 'Лайк'), ('queue', 'В очередь'), ('play_next', 'Следующим')],
          onChanged: (isRight, val) => store.update(() {
            if (isRight) {
              store.gestureTrackRight = val;
            } else {
              store.gestureTrackLeft = val;
            }
          }),
          fg: fg,
          muted: muted,
          card: card,
        ),
        const SizedBox(height: 16),
        _gestureCard(
          keyId: 'queue',
          title: 'Очередь',
          leftVal: store.gestureQueueLeft,
          rightVal: store.gestureQueueRight,
          options: const [('off', 'Отключено'), ('remove', 'Удалить'), ('like', 'Лайк'), ('play_next', 'В начало')],
          onChanged: (isRight, val) => store.update(() {
            if (isRight) {
              store.gestureQueueRight = val;
            } else {
              store.gestureQueueLeft = val;
            }
          }),
          fg: fg,
          muted: muted,
          card: card,
        ),
        const SizedBox(height: 16),
        _gestureCard(
          keyId: 'mini',
          title: 'Мини плеер',
          leftVal: store.gestureMiniLeft,
          rightVal: store.gestureMiniRight,
          options: const [('off', 'Отключено'), ('next', 'Следующий'), ('prev', 'Предыдущий'), ('like', 'Лайк')],
          onChanged: (isRight, val) => store.update(() {
            if (isRight) {
              store.gestureMiniRight = val;
            } else {
              store.gestureMiniLeft = val;
            }
          }),
          fg: fg,
          muted: muted,
          card: card,
        ),
        const SizedBox(height: 16),
        _gestureCard(
          keyId: 'player',
          title: 'Плеер',
          leftVal: store.gesturePlayerLeft,
          rightVal: store.gesturePlayerRight,
          options: const [('off', 'Отключено'), ('next', 'Следующий'), ('prev', 'Предыдущий'), ('like', 'Лайк')],
          onChanged: (isRight, val) => store.update(() {
            if (isRight) {
              store.gesturePlayerRight = val;
            } else {
              store.gesturePlayerLeft = val;
            }
          }),
          fg: fg,
          muted: muted,
          card: card,
        ),
        const SizedBox(height: 22),
        _sectionHeader('Тапы по обложке', muted),
        _groupCard(card, [
          _navRow(
            icon: Icon(DotifyIcons.cursor, size: 20, color: fg),
            title: 'Двойной тап',
            subtitle: tapActions[store.coverDoubleTap] ?? 'Лайк',
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: tapActions.entries.map((e) => (e.key, e.value)).toList(),
              current: store.coverDoubleTap,
              onPick: (v) => store.update(() => store.coverDoubleTap = v),
            ),
          ),
          _navRow(
            icon: Icon(DotifyIcons.cursor, size: 20, color: fg),
            title: 'Тройной тап',
            subtitle: tapActions[store.coverTripleTap] ?? 'Следующий',
            fg: fg,
            muted: muted,
            onTap: () => _showSimplePicker(
              context,
              items: tapActions.entries.map((e) => (e.key, e.value)).toList(),
              current: store.coverTripleTap,
              onPick: (v) => store.update(() => store.coverTripleTap = v),
            ),
          ),
        ], fg),
      ],
    );
  }

  Widget _gestureCard({
    required String keyId,
    required String title,
    required String leftVal,
    required String rightVal,
    required List<(String, String)> options,
    required void Function(bool isRight, String val) onChanged,
    required Color fg,
    required Color muted,
    required Color card,
  }) {
    final isRight = _rightSelected[keyId] ?? false;
    final activeVal = isRight ? rightVal : leftVal;
    final activeLabel = options.firstWhere((e) => e.$1 == activeVal, orElse: () => options.first).$2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(title, muted),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              // Segmented Свайп влево / Свайп вправо
              Container(
                height: 38,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _segBtn('Свайп влево', !isRight, fg, muted, () => setState(() => _rightSelected[keyId] = false)),
                    _segBtn('Свайп вправо', isRight, fg, muted, () => setState(() => _rightSelected[keyId] = true)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Visual action preview
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: isRight ? MainAxisAlignment.start : MainAxisAlignment.end,
                  children: [
                    if (!isRight) ...[
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(width: 96, height: 8, decoration: BoxDecoration(color: fg.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(4))),
                            const SizedBox(height: 5),
                            Container(width: 60, height: 6, decoration: BoxDecoration(color: fg.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(3))),
                          ],
                        ),
                      ),
                    ],
                    Text(activeLabel, style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    if (isRight) ...[
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(width: 96, height: 8, decoration: BoxDecoration(color: fg.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(4))),
                            const SizedBox(height: 5),
                            Container(width: 60, height: 6, decoration: BoxDecoration(color: fg.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(3))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: options.map((opt) {
                    final sel = activeVal == opt.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onChanged(isRight, opt.$1);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: sel ? fg : fg.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            opt.$2,
                            style: TextStyle(
                              color: sel ? (context.read<NexoryStore>().isLight ? Colors.white : Colors.black) : muted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _segBtn(String label, bool active, Color fg, Color muted, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? fg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? (context.read<NexoryStore>().isLight ? Colors.white : Colors.black) : muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 7. Кастомизация + Пресеты (frame 01:53!)
// ============================================================================

class _CustomizationSettingsPage extends StatelessWidget {
  const _CustomizationSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    return _DotifySubPage(
      title: 'Кастомизация',
      children: [
        _sectionHeader('Активно', muted),
        _groupCard(card, [
          _navRow(
            icon: Icon(DotifyIcons.phone, size: 20, color: fg),
            title: 'Фон приложения',
            subtitle: store.themeDef.name,
            fg: fg,
            muted: muted,
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const _AppearanceSettingsPage())),
          ),
          _navRow(
            icon: Icon(DotifyIcons.playerGrid, size: 20, color: fg),
            title: 'Фон плеера',
            subtitle: store.fpBgMode,
            fg: fg,
            muted: muted,
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const _PlayerSettingsPage())),
          ),
          _navRow(
            icon: Icon(DotifyIcons.image, size: 20, color: fg),
            title: 'Обложка',
            subtitle: store.fpDisplayMode,
            fg: fg,
            muted: muted,
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const _PlayerSettingsPage())),
          ),
          _navRow(
            icon: Icon(DotifyIcons.slidersH, size: 20, color: fg),
            title: 'Ползунок',
            subtitle: store.seekbarStyle,
            fg: fg,
            muted: muted,
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const _PlayerSettingsPage())),
          ),
        ], fg),
        const SizedBox(height: 22),
        Row(
          children: [
            _sectionHeader('Пресеты', muted),
            const Spacer(),
            TextButton.icon(
              onPressed: () {
                final ctrl = TextEditingController();
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: const Color(0xFF141418),
                    title: const Text('Сохранить пресет', style: TextStyle(color: Colors.white)),
                    content: TextField(
                      controller: ctrl,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(hintText: 'Название пресета', hintStyle: TextStyle(color: Colors.white38)),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
                      TextButton(
                        onPressed: () {
                          store.saveCurrentAsPreset(ctrl.text);
                          Navigator.pop(ctx);
                        },
                        child: const Text('Сохранить', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
              },
              icon: Icon(DotifyIcons.add, size: 17, color: fg),
              label: Text('Создать', style: TextStyle(color: fg, fontSize: 13)),
            ),
          ],
        ),
        if (store.savedPresets.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                Icon(DotifyIcons.box, size: 32, color: muted),
                const SizedBox(height: 10),
                Text('Нет сохранённых пресетов', style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Создайте пресет чтобы сохранить текущие настройки',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 12.5),
                ),
              ],
            ),
          )
        else
          _groupCard(
            card,
            store.savedPresets.map((p) {
              return ListTile(
                title: Text((p['name'] ?? 'Пресет').toString(), style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                subtitle: Text('${p['themePreset']} · ${p['fontFamily']}', style: TextStyle(color: muted, fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(DotifyIcons.trash, color: Color(0xFFF87171), size: 19),
                  onPressed: () => store.deletePreset((p['id'] ?? '').toString()),
                ),
                onTap: () {
                  HapticFeedback.lightImpact();
                  store.applyPreset(p);
                },
              );
            }).toList(),
            fg,
          ),
      ],
    );
  }
}

// ============================================================================
// 8. Кэш & Прокси
// ============================================================================

class _CacheSettingsPage extends StatelessWidget {
  const _CacheSettingsPage();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    return _DotifySubPage(
      title: 'Кэш и хранилище',
      children: [
        _groupCard(card, [
          ListTile(
            title: Text('История прослушивания', style: TextStyle(color: fg)),
            subtitle: Text('${store.recent.length} треков', style: TextStyle(color: muted, fontSize: 12.5)),
            trailing: TextButton(
              onPressed: () => store.update(() => store.recent = []),
              child: const Text('Очистить', style: TextStyle(color: Color(0xFFF87171))),
            ),
          ),
          ListTile(
            title: Text('История поиска', style: TextStyle(color: fg)),
            subtitle: Text('${store.searchHistory.length} запросов', style: TextStyle(color: muted, fontSize: 12.5)),
            trailing: TextButton(
              onPressed: () => store.clearSearchHistory(),
              child: const Text('Очистить', style: TextStyle(color: Color(0xFFF87171))),
            ),
          ),
          ListTile(
            title: Text('Переопределения «Без цензуры»', style: TextStyle(color: fg)),
            subtitle: Text('${store.uncensoredOverrides.length} сохранённых замен', style: TextStyle(color: muted, fontSize: 12.5)),
            trailing: TextButton(
              onPressed: () => store.update(() => store.uncensoredOverrides = {}),
              child: const Text('Сбросить', style: TextStyle(color: Color(0xFFF87171))),
            ),
          ),
        ], fg),
      ],
    );
  }
}

class _ProxySettingsPage extends StatefulWidget {
  const _ProxySettingsPage();

  @override
  State<_ProxySettingsPage> createState() => _ProxySettingsPageState();
}

class _ProxySettingsPageState extends State<_ProxySettingsPage> {
  late final TextEditingController _proxyCtrl;

  @override
  void initState() {
    super.initState();
    _proxyCtrl = TextEditingController(text: context.read<NexoryStore>().proxyUrl);
  }

  @override
  void dispose() {
    _proxyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    return _DotifySubPage(
      title: 'Прокси',
      children: [
        _groupCard(card, [
          _dotifySwitchRow(
            title: 'Использовать прокси',
            subtitle: 'HTTP / SOCKS5 для запросов площадок',
            value: store.proxyEnabled,
            fg: fg,
            muted: muted,
            onChanged: (v) => store.update(() => store.proxyEnabled = v),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: TextField(
              controller: _proxyCtrl,
              style: TextStyle(color: fg, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'http://user:pass@host:port',
                hintStyle: TextStyle(color: muted, fontSize: 13.5),
                filled: true,
                fillColor: fg.withValues(alpha: 0.06),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
              onChanged: (v) => store.update(() => store.proxyUrl = v.trim()),
            ),
          ),
        ], fg),
      ],
    );
  }
}

// ============================================================================
// 9. Сервисы и ключи (Яндекс, Spotify, Deezer, SoundCloud, VK, Gateway)
// ============================================================================

class _ServicesSettingsPage extends StatefulWidget {
  final String? initialFocus;
  const _ServicesSettingsPage({this.initialFocus});

  @override
  State<_ServicesSettingsPage> createState() => _ServicesSettingsPageState();
}

class _ServicesSettingsPageState extends State<_ServicesSettingsPage> {
  late final TextEditingController _ymCtrl;
  late final TextEditingController _spIdCtrl;
  late final TextEditingController _spSecCtrl;
  late final TextEditingController _dzCtrl;
  late final TextEditingController _scCtrl;
  late final TextEditingController _vkCtrl;
  late final TextEditingController _gwUrlCtrl;
  late final TextEditingController _gwSecCtrl;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final s = context.read<NexoryStore>();
    _ymCtrl = TextEditingController(text: s.yandexToken);
    _spIdCtrl = TextEditingController(text: s.spotifyClientId);
    _spSecCtrl = TextEditingController(text: s.spotifyClientSecret);
    _dzCtrl = TextEditingController(text: s.deezerArl);
    _scCtrl = TextEditingController(text: s.scClientId);
    _vkCtrl = TextEditingController(text: s.vkToken);
    _gwUrlCtrl = TextEditingController(text: s.gatewayUrl);
    _gwSecCtrl = TextEditingController(text: s.gatewaySecret);
  }

  @override
  void dispose() {
    _ymCtrl.dispose();
    _spIdCtrl.dispose();
    _spSecCtrl.dispose();
    _dzCtrl.dispose();
    _scCtrl.dispose();
    _vkCtrl.dispose();
    _gwUrlCtrl.dispose();
    _gwSecCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest(String service) async {
    final store = context.read<NexoryStore>();
    final api = context.read<NexoryApi>();
    store.update(() {
      store.yandexToken = _ymCtrl.text.trim();
      store.spotifyClientId = _spIdCtrl.text.trim();
      store.spotifyClientSecret = _spSecCtrl.text.trim();
      store.deezerArl = _dzCtrl.text.trim();
      store.scClientId = _scCtrl.text.trim();
      store.vkToken = _vkCtrl.text.trim();
      store.gatewayUrl = _gwUrlCtrl.text.trim();
      store.gatewaySecret = _gwSecCtrl.text.trim();
    });
    setState(() => _statusMsg = 'Проверяю $service...');
    try {
      String msg = 'Сохранено';
      if (service == 'yandex') {
        final info = await api.validateYandex(store.yandexToken);
        store.update(() => store.yandexUser = info);
        msg = 'Яндекс: подключён ($info)';
      } else if (service == 'spotify') {
        final cred = '${store.spotifyClientId}:${store.spotifyClientSecret}';
        final info = await api.validateSpotify(cred);
        store.update(() => store.spotifyUser = info);
        msg = 'Spotify: $info';
      } else if (service == 'deezer') {
        if (store.deezerArl.isEmpty) {
          msg = 'Deezer: работает без токена (авто)';
        } else {
          final info = await api.validateDeezer(store.deezerArl);
          store.update(() => store.deezerUser = info);
          msg = 'Deezer: $info';
        }
      } else if (service == 'vk') {
        final info = await api.validateVk(store.vkToken);
        store.update(() => store.vkUser = info);
        msg = 'VK: подключён ($info)';
      } else if (service == 'soundcloud') {
        final info = await api.validateSoundCloud(store.scClientId);
        msg = 'SoundCloud: $info';
      }
      if (mounted) setState(() => _statusMsg = msg);
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'Ошибка: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    return _DotifySubPage(
      title: 'Сервисы и ключи',
      children: [
        if (_statusMsg != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14)),
            child: Text(_statusMsg!, style: TextStyle(color: fg, fontSize: 13)),
          ),
        _serviceBlock(
          title: 'Яндекс Музыка',
          icon: Image.asset('assets/images/source-yandex-music.png', width: 22, height: 22),
          card: card,
          fg: fg,
          muted: muted,
          fields: [_inputField(_ymCtrl, 'OAuth Token (y0_...)', fg, muted, obscure: true)],
          onTest: () => _saveAndTest('yandex'),
        ),
        const SizedBox(height: 14),
        _serviceBlock(
          title: 'Spotify',
          icon: SvgPicture.asset('assets/images/source-spotify.svg', width: 22, height: 22),
          card: card,
          fg: fg,
          muted: muted,
          fields: [
            _inputField(_spIdCtrl, 'Client ID', fg, muted),
            const SizedBox(height: 8),
            _inputField(_spSecCtrl, 'Client Secret', fg, muted, obscure: true),
          ],
          onTest: () => _saveAndTest('spotify'),
        ),
        const SizedBox(height: 14),
        _serviceBlock(
          title: 'Deezer',
          icon: SvgPicture.asset('assets/images/source-deezer.svg', width: 22, height: 22),
          card: card,
          fg: fg,
          muted: muted,
          fields: [_inputField(_dzCtrl, 'ARL cookie (необязательно)', fg, muted, obscure: true)],
          onTest: () => _saveAndTest('deezer'),
        ),
        const SizedBox(height: 14),
        _serviceBlock(
          title: 'SoundCloud',
          icon: Image.asset('assets/images/source-soundcloud.png', width: 22, height: 22),
          card: card,
          fg: fg,
          muted: muted,
          fields: [_inputField(_scCtrl, 'Client ID (авто, если пусто)', fg, muted)],
          onTest: () => _saveAndTest('soundcloud'),
        ),
        const SizedBox(height: 14),
        _serviceBlock(
          title: 'VK Музыка',
          icon: Image.asset('assets/images/source-vk.png', width: 22, height: 22),
          card: card,
          fg: fg,
          muted: muted,
          fields: [_inputField(_vkCtrl, 'Access Token (vk1.a...)', fg, muted, obscure: true)],
          onTest: () => _saveAndTest('vk'),
        ),
        const SizedBox(height: 14),
        _serviceBlock(
          title: 'Gateway (резервный сервер)',
          icon: Icon(DotifyIcons.server, size: 21, color: fg),
          card: card,
          fg: fg,
          muted: muted,
          fields: [
            _inputField(_gwUrlCtrl, 'URL шлюза', fg, muted),
            const SizedBox(height: 8),
            _inputField(_gwSecCtrl, 'Секрет шлюза', fg, muted, obscure: true),
          ],
          onTest: () => _saveAndTest('gateway'),
        ),
      ],
    );
  }

  Widget _serviceBlock({
    required String title,
    required Widget icon,
    required Color card,
    required Color fg,
    required Color muted,
    required List<Widget> fields,
    required VoidCallback onTest,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              icon,
              const SizedBox(width: 10),
              Text(title, style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton(
                onPressed: onTest,
                child: Text('Проверить', style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...fields,
        ],
      ),
    );
  }

  Widget _inputField(TextEditingController c, String hint, Color fg, Color muted, {bool obscure = false}) {
    return TextField(
      controller: c,
      obscureText: obscure,
      style: TextStyle(color: fg, fontSize: 13.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: muted, fontSize: 13),
        filled: true,
        fillColor: fg.withValues(alpha: 0.06),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}

void _showSimplePicker(
  BuildContext context, {
  required List<(String, String)> items,
  required String current,
  required ValueChanged<String> onPick,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF111114),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99))),
            const SizedBox(height: 12),
            for (final it in items)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPick(it.$1);
                  Navigator.pop(ctx);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                  child: Row(
                    children: [
                      Expanded(child: Text(it.$2, style: const TextStyle(color: Colors.white, fontSize: 15.5))),
                      if (it.$1 == current) const Icon(DotifyIcons.check, color: Colors.white, size: 19),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
