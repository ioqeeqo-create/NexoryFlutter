import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/nexory_api.dart';
import '../services/nexory_player.dart';
import '../services/nexory_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _subPage; // null | 'appearance' | 'player' | 'mini' | 'services'
  double _subDragX = 0;
  bool _subDragging = false;

  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  final _ymCtrl = TextEditingController();
  final _vkCtrl = TextEditingController();
  final _scCtrl = TextEditingController();
  final _gwUrlCtrl = TextEditingController();
  final _gwSecCtrl = TextEditingController();
  String? _serviceMsg;

  @override
  void initState() {
    super.initState();
    final s = context.read<NexoryStore>();
    _ymCtrl.text = s.yandexToken;
    _vkCtrl.text = s.vkToken;
    _scCtrl.text = s.scClientId;
    _gwUrlCtrl.text = s.gatewayUrl;
    _gwSecCtrl.text = s.gatewaySecret;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _ymCtrl.dispose();
    _vkCtrl.dispose();
    _scCtrl.dispose();
    _gwUrlCtrl.dispose();
    _gwSecCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<NexoryStore>();
    final fg = store.textColor;
    final muted = store.subTextColor;
    final card = store.cardColor;

    return SafeArea(
      bottom: false,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final isSub = child.key == const ValueKey('sub');
          final offset = isSub
              ? Tween(begin: const Offset(0.18, 0), end: Offset.zero).animate(anim)
              : Tween(begin: const Offset(-0.08, 0), end: Offset.zero).animate(anim);
          return SlideTransition(position: offset, child: FadeTransition(opacity: anim, child: child));
        },
        child: _subPage == null
            ? KeyedSubtree(key: const ValueKey('root'), child: _buildRoot(store, fg, muted, card))
            : KeyedSubtree(key: const ValueKey('sub'), child: _buildSubView(store, fg, muted, card)),
      ),
    );
  }

  Widget _buildRoot(NexoryStore store, Color fg, Color muted, Color card) {
    final mins = (store.listenSeconds / 60).floor();
    final ymOk = store.yandexToken.trim().isNotEmpty;
    final vkOk = store.vkToken.trim().isNotEmpty;
    final scOk = store.scClientId.trim().isNotEmpty;

    final q = _searchQuery.trim().toLowerCase();
    bool match(String kw) => q.isEmpty || kw.toLowerCase().contains(q);
    final showAppearance = match('внешний вид тема шрифт размер стекло светлая тёмная amoled розовая roboto minecraft medeo');
    final showPlayer = match('плеер обложка фон ползунок волна пластинка караоке текст перемотка');
    final showMini = match('мини плеер мини-плеер капсула минимализм стандартный');
    final showServices = match('сервисы токены яндекс vk soundcloud gateway api вход');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 175),
      children: [
        Text('Настройки', style: TextStyle(color: fg, fontSize: 30, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),

        // Quick Search across all settings
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: fg.withValues(alpha: 0.07)),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: muted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: TextStyle(color: fg, fontSize: 14.5),
                  decoration: InputDecoration(
                    hintText: 'Найти настройку (шрифт, волна, токен...)',
                    hintStyle: TextStyle(color: muted, fontSize: 14),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                  child: Icon(Icons.close_rounded, color: muted, size: 18),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (q.isEmpty) ...[
        // Profile / Stats Card (tap to open "Итоги Nexory")
        GestureDetector(
          onTap: () => _openStatsSheet(context, store, fg, muted, card),
          child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: fg.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset('assets/images/nexory-icon.png', width: 52, height: 52),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nexory Local', style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(
                      '${store.listenTrackCount} треков · $mins мин в эфире',
                      style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                      Row(
                        children: [
                          _statusDot('Яндекс', ymOk, fg),
                          const SizedBox(width: 10),
                          _statusDot('VK', vkOk, fg),
                          const SizedBox(width: 10),
                          _statusDot('SC', scOk, fg),
                          const Spacer(),
                          Text('Итоги ›', style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        ],

        if (showAppearance || showPlayer || showMini) ...[
          _sectionLabel('ИНТЕРФЕЙС', muted),
          const SizedBox(height: 8),
        ],
        if (showAppearance)
          _navRow(
            icon: Icons.palette_rounded,
            iconBg: const Color(0xFF7C3AED),
            title: 'Внешний вид',
            sub: '${_themeName(store.themePreset)} · ${store.fontFamily}',
            card: card,
            fg: fg,
            muted: muted,
            onTap: () => setState(() => _subPage = 'appearance'),
          ),
        if (showPlayer)
          _navRow(
            icon: Icons.graphic_eq_rounded,
            iconBg: const Color(0xFFE11D48),
            title: 'Плеер и караоке',
            sub: '${_fpModeName(store.fpDisplayMode)} · ${_seekName(store.seekbarStyle)}',
            card: card,
            fg: fg,
            muted: muted,
            onTap: () => setState(() => _subPage = 'player'),
          ),
        if (showMini)
          _navRow(
            icon: Icons.dock_rounded,
            iconBg: const Color(0xFF0284C7),
            title: 'Мини-плеер',
            sub: _miniName(store.miniPlayerStyle),
            card: card,
            fg: fg,
            muted: muted,
            onTap: () => setState(() => _subPage = 'mini'),
          ),
        if (showServices) ...[
          const SizedBox(height: 14),
          _sectionLabel('ПОДКЛЮЧЕНИЕ', muted),
          const SizedBox(height: 8),
          _navRow(
            icon: Icons.key_rounded,
            iconBg: const Color(0xFF059669),
            title: 'Сервисы и токены',
            sub: 'Яндекс, VK, SoundCloud, Gateway',
            card: card,
            fg: fg,
            muted: muted,
            onTap: () => setState(() => _subPage = 'services'),
          ),
        ],
        if (!showAppearance && !showPlayer && !showMini && !showServices)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Center(
              child: Text('Ничего не найдено по запросу «$_searchQuery»', style: TextStyle(color: muted, fontSize: 14)),
            ),
          ),
      ],
    );
  }

  void _openStatsSheet(BuildContext context, NexoryStore store, Color fg, Color muted, Color card) {
    HapticFeedback.mediumImpact();
    final hrs = store.listenSeconds ~/ 3600;
    final mins = (store.listenSeconds % 3600) ~/ 60;
    final timeStr = hrs > 0 ? '$hrs ч $mins м' : '$mins мин';

    final artistCounts = <String, int>{};
    for (final t in [...store.recent, ...store.likes]) {
      final a = t.artist.split(',').first.trim();
      if (a.isEmpty || a == '—') continue;
      artistCounts[a] = (artistCounts[a] ?? 0) + 1;
    }
    final topArtists = artistCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topArtists.take(5).toList();
    final maxCnt = top5.isEmpty ? 1 : top5.first.value;

    final recentKeys = store.recent.take(15).map((t) => t.key).toSet();
    final forgotten = store.likes.where((t) => !recentKeys.contains(t.key)).take(5).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: store.isLight ? const Color(0xFFF5F5F7) : const Color(0xFF111116),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(color: fg.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(99)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Итоги Nexory', style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Локальная статистика прослушиваний', style: TextStyle(color: muted, fontSize: 13)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _statBox(timeStr, 'В эфире', card, fg, muted)),
                      const SizedBox(width: 8),
                      Expanded(child: _statBox('${store.listenTrackCount}', 'Треков', card, fg, muted)),
                      const SizedBox(width: 8),
                      Expanded(child: _statBox('${store.likes.length}', 'Любимых', card, fg, muted)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (top5.isNotEmpty) ...[
                    Text('ТОП ИСПОЛНИТЕЛЕЙ', style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 11.5, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    for (final e in top5) ...[
                      Row(
                        children: [
                          Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600))),
                          Text('${e.value}', style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: e.value / maxCnt,
                          minHeight: 6,
                          backgroundColor: fg.withValues(alpha: 0.08),
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  if (forgotten.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text('ЗАБЫТЫЕ ЛЮБИМЫЕ', style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 11.5, letterSpacing: 0.8)),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            context.read<NexoryPlayer>().playQueue(forgotten, startIndex: 0);
                            Navigator.pop(ctx);
                          },
                          child: Text('▶ Вспомнить', style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    for (final t in forgotten)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                        subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12)),
                        onTap: () {
                          context.read<NexoryPlayer>().playQueue(forgotten, startIndex: forgotten.indexOf(t));
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _statBox(String val, String lbl, Color card, Color fg, Color muted) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fg.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          Text(val, style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(lbl, style: TextStyle(color: muted, fontSize: 11.5)),
        ],
      ),
    );
  }

  Widget _statusDot(String label, bool ok, Color fg) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ok ? const Color(0xFF22C55E) : fg.withValues(alpha: 0.22),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: ok ? fg.withValues(alpha: 0.9) : fg.withValues(alpha: 0.42),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text, Color muted) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          text,
          style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 11.5, letterSpacing: 0.8),
        ),
      );

  Widget _navRow({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String sub,
    required Color card,
    required Color fg,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: fg.withValues(alpha: 0.05)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: iconBg, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 1),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12.5)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubView(NexoryStore store, Color fg, Color muted, Color card) {
    final titles = {
      'appearance': 'Внешний вид',
      'player': 'Плеер',
      'mini': 'Мини-плеер',
      'services': 'Сервисы и токены',
    };

    return GestureDetector(
      onHorizontalDragStart: (_) => setState(() => _subDragging = true),
      onHorizontalDragUpdate: (d) {
        if (d.delta.dx > 0 || _subDragX > 0) {
          setState(() => _subDragX = (_subDragX + d.delta.dx).clamp(0.0, 360.0));
        }
      },
      onHorizontalDragEnd: (d) {
        final vel = d.primaryVelocity ?? 0;
        if (_subDragX > 95 || vel > 480) {
          HapticFeedback.lightImpact();
          setState(() {
            _subDragging = false;
            _subDragX = 0;
            _subPage = null;
          });
        } else {
          setState(() {
            _subDragging = false;
            _subDragX = 0;
          });
        }
      },
      child: AnimatedContainer(
        duration: _subDragging ? Duration.zero : const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_subDragX, 0, 0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _subPage = null);
                    },
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: fg, size: 20),
                  ),
                  Text(titles[_subPage] ?? '', style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 175),
                children: [
                  if (_subPage == 'appearance') ..._appearanceSection(store, fg, muted, card),
                  if (_subPage == 'player') ..._playerSection(store, fg, muted, card),
                  if (_subPage == 'mini') ..._miniSection(store, fg, muted, card),
                  if (_subPage == 'services') ..._servicesSection(store, fg, muted, card),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _appearanceSection(NexoryStore store, Color fg, Color muted, Color card) {
    const themes = [
      ('amoled', 'AMOLED', Color(0xFF000000), Color(0xFF16161B), Colors.white),
      ('dark', 'Тёмная', Color(0xFF0E1117), Color(0xFF1B2230), Colors.white),
      ('light', 'Светлая', Color(0xFFF5F5F7), Color(0xFFFFFFFF), Color(0xFF111111)),
      ('rose', 'Розовая', Color(0xFF1A0710), Color(0xFF341022), Color(0xFFFFD6E5)),
    ];
    const fonts = [
      ('MedeoSans', 'Medeo Sans'),
      ('RobotoFlex', 'Roboto Flex'),
      ('MedeoMono', 'Medeo Mono'),
      ('MedeoPixel', 'Medeo Pixel'),
      ('MinecraftRus', 'Minecraft'),
    ];
    const scales = [0.9, 1.0, 1.1, 1.2];

    return [
      _sectionLabel('ТЕМА ОФОРМЛЕНИЯ', muted),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.42,
        children: themes.map((t) {
          final active = store.themePreset == t.$1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              store.update(() => store.themePreset = t.$1);
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.$3,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? fg : fg.withValues(alpha: 0.12),
                  width: active ? 2.2 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mini UI preview inside card
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Center(
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: t.$5.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: Container(height: 18, decoration: BoxDecoration(color: t.$4, borderRadius: BorderRadius.circular(6)))),
                            const SizedBox(width: 6),
                            Expanded(child: Container(height: 18, decoration: BoxDecoration(color: t.$4, borderRadius: BorderRadius.circular(6)))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Text(t.$2, style: TextStyle(color: t.$5, fontSize: 13.5, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      if (active) Icon(Icons.check_circle_rounded, color: t.$5, size: 17),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 20),

      _sectionLabel('ШРИФТ И РАЗМЕР', muted),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: fonts.map((f) {
            final active = store.fontFamily == f.$1;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                store.update(() => store.fontFamily = f.$1);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: active ? fg : fg.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  f.$2,
                  style: TextStyle(
                    fontFamily: f.$1,
                    color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: scales.map((sc) {
            final active = (store.fontScale - sc).abs() < 0.02;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  store.update(() => store.fontScale = sc);
                },
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? fg : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    '${(sc * 100).round()}%',
                    style: TextStyle(
                      fontFamily: 'MedeoMono',
                      color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg,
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
      const SizedBox(height: 20),

      _sectionLabel('СТЕКЛО И ЭФФЕКТЫ', muted),
      const SizedBox(height: 10),
      _capsuleSlider(
        label: 'Размытие док-бара',
        valueLabel: '${store.glassBlur.round()} px',
        value: store.glassBlur,
        min: 0,
        max: 48,
        fg: fg,
        muted: muted,
        card: card,
        onChanged: (v) => store.update(() => store.glassBlur = v),
      ),
      const SizedBox(height: 14),
      _capsuleSlider(
        label: 'Прозрачность стекла',
        valueLabel: '${(store.glassOpacity * 100).round()}%',
        value: store.glassOpacity,
        min: 0.25,
        max: 0.95,
        fg: fg,
        muted: muted,
        card: card,
        onChanged: (v) => store.update(() => store.glassOpacity = v),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Expanded(child: Text('Акцент интерфейса из обложки', style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600))),
            CupertinoSwitch(
              value: store.accentFromCover,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                store.update(() => store.accentFromCover = v);
              },
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _playerSection(NexoryStore store, Color fg, Color muted, Color card) {
    const displayModes = [
      ('large', 'Большой'),
      ('standard', 'Стандартный'),
      ('vinyl', 'Пластинка'),
    ];
    const bgModes = [
      ('blur', 'Размытие'),
      ('blob', 'Пятно'),
      ('dim', 'Затемнение'),
      ('animated', 'Живой'),
    ];
    const seekStyles = [
      ('wave', 'Волновой'),
      ('live', 'Живая волна'),
      ('classic', 'Классика'),
      ('thin', 'Тонкий'),
      ('smooth', 'Плавный'),
      ('wavy', 'Волнистый'),
      ('shimmer', 'Переливы'),
    ];

    return [
      _sectionLabel('ОБЛОЖКА В ПЛЕЕРЕ', muted),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: displayModes.map((m) {
            final active = store.fpDisplayMode == m.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  store.update(() => store.fpDisplayMode = m.$1);
                },
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? fg : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    m.$2,
                    style: TextStyle(
                      color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg,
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
      const SizedBox(height: 18),

      _sectionLabel('ФОН ПЛЕЕРА', muted),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.6,
        children: bgModes.map((b) {
          final active = store.fpBgMode == b.$1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              store.update(() => store.fpBgMode = b.$1);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: active ? fg : Colors.transparent, width: 1.8),
              ),
              child: Row(
                children: [
                  Text(b.$2, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (active) Icon(Icons.check_circle_rounded, color: fg, size: 18),
                ],
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 18),

      _sectionLabel('СТИЛЬ ПОЛОСЫ ПЕРЕМОТКИ', muted),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.05,
        children: seekStyles.map((s) {
          final active = store.seekbarStyle == s.$1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              store.update(() => store.seekbarStyle = s.$1);
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: active ? fg : fg.withValues(alpha: 0.06), width: active ? 1.8 : 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.$2, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  SizedBox(
                    height: 22,
                    width: double.infinity,
                    child: CustomPaint(painter: _MiniSeekPreviewPainter(s.$1, fg)),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    ];
  }

  List<Widget> _miniSection(NexoryStore store, Color fg, Color muted, Color card) {
    const modes = [
      ('capsule', 'Капсула', 'Скруглённая стеклянная плашка с обложкой'),
      ('standard', 'Стандартный', 'На всю ширину экрана над док-баром'),
      ('minimal', 'Минимализм', 'Компактная строка без обложки'),
    ];
    return [
      _sectionLabel('СТИЛЬ МИНИ-ПЛЕЕРА', muted),
      const SizedBox(height: 10),
      ...modes.map((m) {
        final active = store.miniPlayerStyle == m.$1;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              store.update(() => store.miniPlayerStyle = m.$1);
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: active ? fg : fg.withValues(alpha: 0.06), width: active ? 1.8 : 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(m.$2, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      if (active) Icon(Icons.check_circle_rounded, color: fg, size: 20),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(m.$3, style: TextStyle(color: muted, fontSize: 12.5)),
                  const SizedBox(height: 10),
                  // Visual mini-player schematic
                  Container(
                    height: m.$1 == 'minimal' ? 30 : 40,
                    margin: EdgeInsets.symmetric(horizontal: m.$1 == 'standard' ? 0 : 12),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(m.$1 == 'standard' ? 4 : 14),
                    ),
                    child: Row(
                      children: [
                        if (m.$1 != 'minimal') ...[
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(color: fg.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(6)),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(width: 90, height: 8, decoration: BoxDecoration(color: fg.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4))),
                        const Spacer(),
                        Icon(Icons.play_arrow_rounded, color: fg, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _servicesSection(NexoryStore store, Color fg, Color muted, Color card) {
    const apiModes = [('auto', 'Авто'), ('direct', 'Прямой'), ('gateway', 'Gateway')];
    return [
      _sectionLabel('РЕЖИМ РАБОТЫ API', muted),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: apiModes.map((m) {
            final active = store.apiMode == m.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  store.update(() => store.apiMode = m.$1);
                },
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? fg : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    m.$2,
                    style: TextStyle(
                      color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg,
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
      const SizedBox(height: 16),

      _sectionLabel('ТОКЕНЫ СЕРВИСОВ', muted),
      const SizedBox(height: 8),
      _tokenField('Яндекс Музыка OAuth Токен', _ymCtrl, fg, muted, card, asset: 'assets/images/source-yandex-music.png'),
      _tokenField('VK Токен', _vkCtrl, fg, muted, card, asset: 'assets/images/source-vk.png'),
      _tokenField('SoundCloud Client ID', _scCtrl, fg, muted, card, asset: 'assets/images/source-soundcloud.png'),
      const SizedBox(height: 10),

      _sectionLabel('GATEWAY СЕРВЕР', muted),
      const SizedBox(height: 8),
      _tokenField('Gateway URL (http://85.239.34.229)', _gwUrlCtrl, fg, muted, card),
      _tokenField('Gateway Secret', _gwSecCtrl, fg, muted, card),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: () {
            _gwUrlCtrl.text = NexoryStore.defaultGatewayUrl;
            _gwSecCtrl.text = NexoryStore.defaultGatewaySecret;
            store.update(() {
              store.gatewayUrl = NexoryStore.defaultGatewayUrl;
              store.gatewaySecret = NexoryStore.defaultGatewaySecret;
              store.apiMode = 'auto';
            });
            setState(() => _serviceMsg = 'Подставлен стандартный Gateway');
          },
          child: Text('Подставить стандартный Gateway', style: TextStyle(color: muted, fontSize: 12.5)),
        ),
      ),
      const SizedBox(height: 6),

      Row(
        children: [
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: fg,
                foregroundColor: fg == Colors.white ? Colors.black : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () async {
                store.update(() {
                  store.yandexToken = _ymCtrl.text.trim();
                  store.vkToken = _vkCtrl.text.trim();
                  store.scClientId = _scCtrl.text.trim();
                  store.gatewayUrl = _gwUrlCtrl.text.trim();
                  store.gatewaySecret = _gwSecCtrl.text.trim();
                });
                final api = context.read<NexoryApi>();
                final notes = <String>[];
                if (store.yandexToken.isNotEmpty) {
                  try {
                    final u = await api.validateYandex(store.yandexToken);
                    notes.add('Яндекс: $u');
                  } catch (e) {
                    notes.add('Яндекс: ошибка ($e)');
                  }
                }
                if (store.vkToken.isNotEmpty) {
                  try {
                    final u = await api.validateVk(store.vkToken);
                    notes.add('VK: $u');
                  } catch (e) {
                    notes.add('VK: ошибка');
                  }
                }
                if (mounted) {
                  setState(() => _serviceMsg = notes.isEmpty ? 'Сохранено локально' : notes.join(' · '));
                }
              },
              child: const Text('Сохранить и проверить', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: card,
              foregroundColor: fg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              minimumSize: const Size(58, 48),
            ),
            onPressed: () async {
              try {
                final cid = await context.read<NexoryApi>().discoverSoundCloudClientId();
                _scCtrl.text = cid;
                store.update(() => store.scClientId = cid);
                if (mounted) setState(() => _serviceMsg = 'SC Client ID найден!');
              } catch (e) {
                if (mounted) setState(() => _serviceMsg = e.toString());
              }
            },
            child: const Text('SC ID'),
          ),
        ],
      ),
      if (_serviceMsg != null) ...[
        const SizedBox(height: 10),
        Text(_serviceMsg!, style: TextStyle(color: muted, fontSize: 13)),
      ],
    ];
  }

  Widget _tokenField(String label, TextEditingController ctrl, Color fg, Color muted, Color card, {String? asset}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        style: TextStyle(color: fg, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: muted, fontSize: 13),
          prefixIcon: asset != null
              ? Padding(
                  padding: const EdgeInsets.all(11),
                  child: ClipOval(child: Image.asset(asset, width: 22, height: 22)),
                )
              : null,
          filled: true,
          fillColor: card,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _capsuleSlider({
    required String label,
    required String valueLabel,
    required double value,
    required double min,
    required double max,
    required Color fg,
    required Color muted,
    required Color card,
    required ValueChanged<double> onChanged,
  }) {
    final ratio = ((value - min) / (max - min)).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 13.5, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(valueLabel, style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 12.5)),
          ],
        ),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (ctx, c) {
            return GestureDetector(
              onHorizontalDragUpdate: (d) {
                final r = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                onChanged(min + (max - min) * r);
              },
              onTapDown: (d) {
                HapticFeedback.selectionClick();
                final r = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                onChanged(min + (max - min) * r);
              },
              child: Container(
                height: 30,
                decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(15)),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(
                    height: 30,
                    decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  String _themeName(String id) =>
      {'amoled': 'AMOLED', 'dark': 'Тёмная', 'light': 'Светлая', 'rose': 'Розовая'}[id] ?? id;
  String _fpModeName(String id) =>
      {'large': 'Большой', 'standard': 'Стандартный', 'vinyl': 'Пластинка'}[id] ?? id;
  String _seekName(String id) =>
      {'wave': 'Волновой', 'live': 'Живая волна', 'classic': 'Классика', 'thin': 'Тонкий', 'smooth': 'Плавный', 'wavy': 'Волнистый', 'shimmer': 'Переливы'}[id] ?? id;
  String _miniName(String id) =>
      {'capsule': 'Капсула', 'standard': 'Стандартный', 'minimal': 'Минимализм'}[id] ?? id;
}

class _MiniSeekPreviewPainter extends CustomPainter {
  final String style;
  final Color fg;
  _MiniSeekPreviewPainter(this.style, this.fg);

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final active = Paint()..color = fg;
    final inactive = Paint()..color = fg.withValues(alpha: 0.25);

    if (style == 'thin' || style == 'classic' || style == 'smooth' || style == 'shimmer') {
      final h = style == 'thin' ? 2.0 : (style == 'smooth' ? 7.0 : 4.0);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - h / 2, size.width, h), Radius.circular(h / 2)), inactive);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - h / 2, size.width * 0.58, h), Radius.circular(h / 2)), active);
      if (style == 'classic') canvas.drawCircle(Offset(size.width * 0.58, cy), 5.0, active);
      return;
    }

    if (style == 'wavy') {
      final p = Path();
      for (double x = 0; x <= size.width; x += 2) {
        final y = cy + math.sin(x * 0.22) * 4.0;
        if (x == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      canvas.drawPath(p, Paint()..color = fg..style = PaintingStyle.stroke..strokeWidth = 2.4..strokeCap = StrokeCap.round);
      return;
    }

    const bars = [0.4, 0.7, 0.95, 0.5, 0.8, 0.6, 0.9, 0.45, 0.75, 0.55, 0.85, 0.4];
    final step = size.width / bars.length;
    for (int i = 0; i < bars.length; i++) {
      final h = size.height * bars[i] * 0.85;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i * step + 1, cy - h / 2, step * 0.55, h), const Radius.circular(9)),
        i < 7 ? active : inactive,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSeekPreviewPainter old) => old.style != style || old.fg != fg;
}
