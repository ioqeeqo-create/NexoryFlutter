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
  String? _subPage; // null | 'appearance' | 'player' | 'audio' | 'mini' | 'services'
  double _subDragX = 0;
  bool _subDragging = false;

  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  final _ymCtrl = TextEditingController();
  final _vkCtrl = TextEditingController();
  final _scCtrl = TextEditingController();
  final _spCtrl = TextEditingController();
  final _dzCtrl = TextEditingController();
  final _gwUrlCtrl = TextEditingController();
  final _gwSecCtrl = TextEditingController();
  String? _serviceMsg;
  bool _serviceOk = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<NexoryStore>();
    _ymCtrl.text = s.yandexToken;
    _vkCtrl.text = s.vkToken;
    _scCtrl.text = s.scClientId;
    _spCtrl.text = (s.spotifyClientId.isNotEmpty && s.spotifyClientSecret.isNotEmpty)
        ? '${s.spotifyClientId}:${s.spotifyClientSecret}'
        : s.spotifyAccessToken;
    _dzCtrl.text = s.deezerArl;
    _gwUrlCtrl.text = s.gatewayUrl;
    _gwSecCtrl.text = s.gatewaySecret;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _ymCtrl.dispose();
    _vkCtrl.dispose();
    _scCtrl.dispose();
    _spCtrl.dispose();
    _dzCtrl.dispose();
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
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final isSub = child.key == const ValueKey('sub');
          final offset = isSub
              ? Tween(begin: const Offset(0.16, 0), end: Offset.zero).animate(anim)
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
    final ymOk = store.yandexToken.trim().isNotEmpty;
    final vkOk = store.vkToken.trim().isNotEmpty;
    final spOk = store.hasSpotify;

    final q = _searchQuery.trim().toLowerCase();
    bool match(String kw) => q.isEmpty || kw.toLowerCase().contains(q);
    final showAppearance = match('внешний вид тема шрифт unbounded inter размер стекло светлая тёмная amoled бордо изумруд roboto minecraft medeo');
    final showPlayer = match('плеер обложка фон ползунок волна пластинка караоке текст перемотка');
    final showAudio = match('аудио без цензуры explicit заблюрен скорость воспроизведения');
    final showMini = match('мини плеер мини-плеер капсула минимализм стандартный');
    final showServices = match('сервисы токены яндекс spotify deezer vk soundcloud gateway api вход');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 178),
      children: [
        Text('Настройки', style: store.headingStyle(26)),
        const SizedBox(height: 12),

        // Quick search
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
                    hintText: 'Найти настройку (без цензуры, шрифт, spotify...)',
                    hintStyle: TextStyle(color: muted, fontSize: 13.5),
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

        // Compact Status Banner (clean, without unneeded "Итоги")
        if (q.isEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: fg.withValues(alpha: 0.07)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.asset('assets/images/nexory-icon.png', width: 50, height: 50),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nexory Mobile v3.0', style: store.headingStyle(16)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _statusDot('YM', ymOk, const Color(0xFFFACC15), fg),
                          _statusDot('SP', spOk, const Color(0xFF1ED760), fg),
                          _statusDot('DZ', true, const Color(0xFF8B5CF6), fg),
                          _statusDot('SC', true, const Color(0xFFFF6A00), fg),
                          _statusDot('VK', vkOk, const Color(0xFF0077FF), fg),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        if (showAppearance || showPlayer || showAudio || showMini) ...[
          _sectionLabel('ПРИЛОЖЕНИЕ И ВИД', muted),
          const SizedBox(height: 8),
        ],
        if (showAppearance)
          _navRow(
            icon: Icons.palette_rounded,
            iconBg: const Color(0xFF7C3AED),
            title: 'Внешний вид',
            sub: '${_themeName(store.themePreset)} · ${store.headingFontFamily == 'Unbounded' ? 'Unbounded + ${store.fontFamily}' : store.fontFamily}',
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
        if (showAudio)
          _navRow(
            icon: Icons.explicit_rounded,
            iconBg: const Color(0xFFEA580C),
            title: 'Аудио и «Без цензуры»',
            sub: store.uncensoredFallback ? 'Без цензуры: Вкл · ${store.playbackSpeed}x' : 'Обычный режим · ${store.playbackSpeed}x',
            card: card,
            fg: fg,
            muted: muted,
            onTap: () => setState(() => _subPage = 'audio'),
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
          _sectionLabel('ПЛОЩАДКИ И ТОКЕНЫ', muted),
          const SizedBox(height: 8),
          _navRow(
            icon: Icons.hub_rounded,
            iconBg: const Color(0xFF16A34A),
            title: 'Сервисы и ключи',
            sub: 'Яндекс, Spotify, Deezer, SoundCloud, VK',
            card: card,
            fg: fg,
            muted: muted,
            onTap: () => setState(() => _subPage = 'services'),
          ),
        ],
      ],
    );
  }

  Widget _buildSubView(NexoryStore store, Color fg, Color muted, Color card) {
    final titles = {
      'appearance': 'Внешний вид',
      'player': 'Плеер и караоке',
      'audio': 'Аудио и «Без цензуры»',
      'mini': 'Мини-плеер',
      'services': 'Сервисы и ключи',
    };

    return GestureDetector(
      onHorizontalDragStart: (d) {
        if (d.globalPosition.dx < 64) setState(() => _subDragging = true);
      },
      onHorizontalDragUpdate: (d) {
        if (_subDragging) setState(() => _subDragX = (_subDragX + d.delta.dx).clamp(0.0, 260.0));
      },
      onHorizontalDragEnd: (d) {
        if (!_subDragging) return;
        final v = d.primaryVelocity ?? 0;
        if (_subDragX > 80 || v > 500) {
          HapticFeedback.lightImpact();
          setState(() {
            _subPage = null;
            _subDragX = 0;
            _subDragging = false;
          });
        } else {
          setState(() {
            _subDragX = 0;
            _subDragging = false;
          });
        }
      },
      child: AnimatedContainer(
        duration: _subDragging ? Duration.zero : const Duration(milliseconds: 220),
        transform: Matrix4.translationValues(_subDragX, 0, 0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => _subPage = null),
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: fg, size: 20),
                  ),
                  Text(titles[_subPage] ?? '', style: store.headingStyle(20)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 178),
                children: [
                  if (_subPage == 'appearance') ..._buildAppearancePage(store, fg, muted, card),
                  if (_subPage == 'player') ..._buildPlayerPage(store, fg, muted, card),
                  if (_subPage == 'audio') ..._buildAudioPage(store, fg, muted, card),
                  if (_subPage == 'mini') ..._buildMiniPage(store, fg, muted, card),
                  if (_subPage == 'services') ..._buildServicesPage(store, fg, muted, card),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAppearancePage(NexoryStore store, Color fg, Color muted, Color card) {
    final themes = const [
      ('amoled', 'AMOLED', Color(0xFF000000)),
      ('dark', 'Обсидиан', Color(0xFF0B0D12)),
      ('light', 'Светлая', Color(0xFFF4F5F8)),
      ('rose', 'Бордо', Color(0xFF230C18)),
      ('forest', 'Изумруд', Color(0xFF0E1D16)),
    ];
    final fonts = const [
      ('Inter', 'Unbounded', 'Unbounded + Inter'),
      ('MedeoSans', 'MedeoSans', 'Medeo Sans'),
      ('RobotoFlex', 'RobotoFlex', 'Roboto Flex'),
      ('MinecraftRus', 'MinecraftRus', 'Minecraft'),
    ];
    return [
      _groupCard(
        card: card,
        fg: fg,
        title: 'Тема оформления',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: themes.map((t) {
            final active = store.themePreset == t.$1;
            return ChoiceChip(
              avatar: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: t.$3,
                  shape: BoxShape.circle,
                  border: Border.all(color: fg.withValues(alpha: 0.35)),
                ),
              ),
              label: Text(t.$2),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) {
                HapticFeedback.selectionClick();
                store.update(() => store.themePreset = t.$1);
              },
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      _groupCard(
        card: card,
        fg: fg,
        title: 'Шрифт',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: fonts.map((f) {
            final active = store.fontFamily == f.$1 && store.headingFontFamily == f.$2;
            return ChoiceChip(
              label: Text(f.$3),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) {
                HapticFeedback.selectionClick();
                store.update(() {
                  store.fontFamily = f.$1;
                  store.headingFontFamily = f.$2;
                });
              },
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      _groupCard(
        card: card,
        fg: fg,
        title: 'Стекло и масштаб',
        child: Column(
          children: [
            _sliderRow('Масштаб текста', '${(store.fontScale * 100).round()}%', store.fontScale, 0.88, 1.18, fg, muted,
                (v) => store.update(() => store.fontScale = v)),
            _sliderRow('Размытие стекла', '${store.glassBlur.round()} px', store.glassBlur, 6, 36, fg, muted,
                (v) => store.update(() => store.glassBlur = v)),
            _sliderRow('Непрозрачность', '${(store.glassOpacity * 100).round()}%', store.glassOpacity, 0.45, 0.95, fg, muted,
                (v) => store.update(() => store.glassOpacity = v)),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildPlayerPage(NexoryStore store, Color fg, Color muted, Color card) {
    return [
      _groupCard(
        card: card,
        fg: fg,
        title: 'Режим обложки',
        child: Wrap(
          spacing: 8,
          children: const [('large', 'Большой'), ('standard', 'Стандартный'), ('vinyl', 'Пластинка')].map((e) {
            final active = store.fpDisplayMode == e.$1;
            return ChoiceChip(
              label: Text(e.$2),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) => store.update(() => store.fpDisplayMode = e.$1),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      _groupCard(
        card: card,
        fg: fg,
        title: 'Фон плеера',
        child: Wrap(
          spacing: 8,
          children: const [('animated', 'Живой'), ('blur', 'Размытие'), ('blob', 'Пятно'), ('dim', 'Тёмный')].map((e) {
            final active = store.fpBgMode == e.$1;
            return ChoiceChip(
              label: Text(e.$2),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) => store.update(() => store.fpBgMode = e.$1),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      _groupCard(
        card: card,
        fg: fg,
        title: 'Стиль полосы перемотки',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: const [
            ('wave', 'Волновой'),
            ('live', 'Живая волна'),
            ('classic', 'Классический'),
            ('thin', 'Тонкий'),
            ('smooth', 'Плавный'),
            ('wavy', 'Волнистый'),
            ('shimmer', 'Переливы'),
          ].map((e) {
            final active = store.seekbarStyle == e.$1;
            return ChoiceChip(
              label: Text(e.$2),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) => store.update(() => store.seekbarStyle = e.$1),
            );
          }).toList(),
        ),
      ),
    ];
  }

  List<Widget> _buildAudioPage(NexoryStore store, Color fg, Color muted, Color card) {
    final player = context.read<NexoryPlayer>();
    return [
      _groupCard(
        card: card,
        fg: fg,
        title: 'Режим «Без цензуры»',
        child: Column(
          children: [
            _switchRow(
              'Автопоиск оригинала',
              'Если трек заблюрен, зацензурен или забанен — сам находит полную версию на SoundCloud / VK / Deezer',
              store.uncensoredFallback,
              fg,
              muted,
              (v) => store.update(() => store.uncensoredFallback = v),
            ),
            const SizedBox(height: 10),
            Opacity(
              opacity: store.uncensoredFallback ? 1.0 : 0.45,
              child: _switchRow(
                'Заменять также E (Explicit)',
                'Автоподмена для треков Яндекса с меткой E, если слова заблюрены без предупреждения',
                store.uncensoredReplaceExplicit,
                fg,
                muted,
                (v) => store.update(() => store.uncensoredReplaceExplicit = v),
              ),
            ),
            if (store.uncensoredOverrides.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    store.update(() => store.uncensoredOverrides = {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Сохранённые замены треков очищены')),
                    );
                  },
                  child: Text('Сбросить ручные замены (${store.uncensoredOverrides.length})'),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      _groupCard(
        card: card,
        fg: fg,
        title: 'Скорость воспроизведения',
        child: Wrap(
          spacing: 8,
          children: [0.8, 0.9, 1.0, 1.15, 1.25, 1.5].map((spd) {
            final active = (store.playbackSpeed - spd).abs() < 0.03;
            return ChoiceChip(
              label: Text('${spd}x'),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) => player.setPlaybackSpeed(spd),
            );
          }).toList(),
        ),
      ),
    ];
  }

  List<Widget> _buildMiniPage(NexoryStore store, Color fg, Color muted, Color card) {
    return [
      _groupCard(
        card: card,
        fg: fg,
        title: 'Стиль мини-плеера',
        child: Wrap(
          spacing: 8,
          children: const [('capsule', 'Капсула'), ('standard', 'Стандартный'), ('minimal', 'Минимализм')].map((e) {
            final active = store.miniPlayerStyle == e.$1;
            return ChoiceChip(
              label: Text(e.$2),
              selected: active,
              selectedColor: fg,
              backgroundColor: fg.withValues(alpha: 0.06),
              labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
              onSelected: (_) => store.update(() => store.miniPlayerStyle = e.$1),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: fg.withValues(alpha: 0.06)),
        ),
        child: Text(
          'Жесты мини-плеера: свайп влево/вправо переключает треки, свайп вверх открывает полноэкранный плеер.',
          style: TextStyle(color: muted, fontSize: 13, height: 1.4),
        ),
      ),
    ];
  }

  List<Widget> _buildServicesPage(NexoryStore store, Color fg, Color muted, Color card) {
    final api = context.read<NexoryApi>();
    Future<void> runCheck(Future<String> Function() fn) async {
      FocusScope.of(context).unfocus();
      try {
        final msg = await fn();
        if (mounted) {
          setState(() {
            _serviceOk = true;
            _serviceMsg = msg;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _serviceOk = false;
            _serviceMsg = e.toString().replaceFirst('Exception: ', '');
          });
        }
      }
    }

    return [
      if (_serviceMsg != null) ...[
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: (_serviceOk ? const Color(0xFF1ED760) : Colors.redAccent).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(_serviceMsg!, style: TextStyle(color: _serviceOk ? const Color(0xFF4ADE80) : Colors.redAccent, fontSize: 13)),
        ),
      ],
      _serviceFieldCard(
        title: 'Яндекс Музыка',
        sub: store.yandexUser.isNotEmpty ? 'Подключено: ${store.yandexUser}' : 'OAuth-токен (Моя волна, чарты, тексты)',
        ctrl: _ymCtrl,
        hint: 'y0_AgAAA...',
        fg: fg,
        muted: muted,
        card: card,
        onCheck: () => runCheck(() async {
          final tok = _ymCtrl.text.trim();
          final u = await api.validateYandex(tok);
          store.update(() {
            store.yandexToken = tok;
            store.yandexUser = u;
          });
          return 'Яндекс подключён: $u';
        }),
      ),
      const SizedBox(height: 12),
      _serviceFieldCard(
        title: 'Spotify',
        sub: store.spotifyUser.isNotEmpty ? 'Подключено: ${store.spotifyUser}' : 'ClientID:ClientSecret (работает без VPN!) или Bearer',
        ctrl: _spCtrl,
        hint: 'client_id:client_secret',
        fg: fg,
        muted: muted,
        card: card,
        onCheck: () => runCheck(() async {
          final u = await api.validateSpotify(_spCtrl.text.trim());
          store.update(() => store.spotifyUser = u);
          return 'Spotify подключён: $u';
        }),
      ),
      const SizedBox(height: 12),
      _serviceFieldCard(
        title: 'SoundCloud',
        sub: 'Работает автоматически (Client ID подхватывается сам)',
        ctrl: _scCtrl,
        hint: 'Оставьте пустым для автоподбора',
        fg: fg,
        muted: muted,
        card: card,
        extraBtnLabel: 'Авто',
        onExtra: () => runCheck(() async {
          final cid = await api.discoverSoundCloudClientId();
          _scCtrl.text = cid;
          store.update(() => store.scClientId = cid);
          return 'SoundCloud Client ID найден';
        }),
        onCheck: () => runCheck(() async {
          final msg = await api.validateSoundCloud(_scCtrl.text.trim());
          store.update(() => store.scClientId = _scCtrl.text.trim());
          return 'SoundCloud: $msg';
        }),
      ),
      const SizedBox(height: 12),
      _serviceFieldCard(
        title: 'VK Музыка',
        sub: store.vkUser.isNotEmpty ? 'Подключено: ${store.vkUser}' : 'Access Token (Kate Mobile)',
        ctrl: _vkCtrl,
        hint: 'vk1.a....',
        fg: fg,
        muted: muted,
        card: card,
        onCheck: () => runCheck(() async {
          final tok = _vkCtrl.text.trim();
          final u = await api.validateVk(tok);
          store.update(() {
            store.vkToken = tok;
            store.vkUser = u;
          });
          return 'VK подключён: $u';
        }),
      ),
      const SizedBox(height: 12),
      _serviceFieldCard(
        title: 'Deezer',
        sub: store.deezerUser.isNotEmpty ? 'Подключено: ${store.deezerUser}' : 'Каталог работает без входа · ARL опционально',
        ctrl: _dzCtrl,
        hint: 'ARL-токен (опционально)',
        fg: fg,
        muted: muted,
        card: card,
        onCheck: () => runCheck(() async {
          final arl = _dzCtrl.text.trim();
          final u = await api.validateDeezer(arl);
          store.update(() {
            store.deezerArl = arl;
            store.deezerUser = u;
          });
          return 'Deezer подключён: $u';
        }),
      ),
      const SizedBox(height: 12),
      _groupCard(
        card: card,
        fg: fg,
        title: 'Режим запросов и Gateway',
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              children: const [('direct', 'Напрямую'), ('auto', 'Авто'), ('gateway', 'Gateway')].map((e) {
                final active = store.apiMode == e.$1;
                return ChoiceChip(
                  label: Text(e.$2),
                  selected: active,
                  selectedColor: fg,
                  backgroundColor: fg.withValues(alpha: 0.06),
                  labelStyle: TextStyle(color: active ? store.bgColor : fg, fontWeight: FontWeight.w600),
                  onSelected: (_) => store.update(() => store.apiMode = e.$1),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _gwUrlCtrl,
              style: TextStyle(color: fg, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Gateway URL (опционально)',
                hintStyle: TextStyle(color: muted),
                filled: true,
                fillColor: fg.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _gwSecCtrl,
              obscureText: true,
              style: TextStyle(color: fg, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Gateway Secret (опционально)',
                hintStyle: TextStyle(color: muted),
                filled: true,
                fillColor: fg.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: fg,
                  foregroundColor: store.bgColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  store.update(() {
                    store.yandexToken = _ymCtrl.text.trim();
                    store.vkToken = _vkCtrl.text.trim();
                    store.scClientId = _scCtrl.text.trim();
                    store.deezerArl = _dzCtrl.text.trim();
                    store.gatewayUrl = _gwUrlCtrl.text.trim();
                    store.gatewaySecret = _gwSecCtrl.text.trim();
                  });
                  setState(() {
                    _serviceOk = true;
                    _serviceMsg = 'Настройки сервисов сохранены';
                  });
                },
                child: const Text('Сохранить всё', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _serviceFieldCard({
    required String title,
    required String sub,
    required TextEditingController ctrl,
    required String hint,
    required Color fg,
    required Color muted,
    required Color card,
    required VoidCallback onCheck,
    String? extraBtnLabel,
    VoidCallback? onExtra,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ctrl,
                  obscureText: true,
                  style: TextStyle(color: fg, fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(color: muted, fontSize: 12.5),
                    filled: true,
                    fillColor: fg.withValues(alpha: 0.05),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              if (extraBtnLabel != null && onExtra != null) ...[
                const SizedBox(width: 6),
                TextButton(onPressed: onExtra, child: Text(extraBtnLabel, style: TextStyle(color: fg))),
              ],
              const SizedBox(width: 6),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: fg.withValues(alpha: 0.14),
                  foregroundColor: fg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onPressed: onCheck,
                child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _groupCard({required Color card, required Color fg, required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: fg.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _sliderRow(String label, String valStr, double val, double min, double max, Color fg, Color muted, ValueChanged<double> onCh) {
    return Column(
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w500)),
            const Spacer(),
            Text(valStr, style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 12)),
          ],
        ),
        Slider(
          value: val.clamp(min, max),
          min: min,
          max: max,
          activeColor: fg,
          inactiveColor: fg.withValues(alpha: 0.14),
          onChanged: onCh,
        ),
      ],
    );
  }

  Widget _switchRow(String title, String sub, bool val, Color fg, Color muted, ValueChanged<bool> onCh) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(color: muted, fontSize: 12, height: 1.35)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        CupertinoSwitch(value: val, activeTrackColor: const Color(0xFF1ED760), onChanged: onCh),
      ],
    );
  }

  Widget _statusDot(String label, bool ok, Color color, Color fg) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: ok ? color : fg.withValues(alpha: 0.2), shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: ok ? fg : fg.withValues(alpha: 0.4), fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _sectionLabel(String text, Color muted) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(text, style: TextStyle(fontFamily: 'MedeoMono', color: muted, fontSize: 11, letterSpacing: 0.9)),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: fg.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: iconBg.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconBg, size: 20),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12)),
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

  String _themeName(String id) {
    switch (id) {
      case 'light':
        return 'Светлая';
      case 'dark':
        return 'Обсидиан';
      case 'rose':
        return 'Бордо';
      case 'forest':
        return 'Изумруд';
      default:
        return 'AMOLED';
    }
  }

  String _fpModeName(String id) => id == 'vinyl' ? 'Пластинка' : (id == 'standard' ? 'Стандартный' : 'Большой');
  String _miniName(String id) => id == 'standard' ? 'Стандартный' : (id == 'minimal' ? 'Минимализм' : 'Капсула');
  String _seekName(String id) {
    switch (id) {
      case 'live':
        return 'Живая волна';
      case 'classic':
        return 'Классический';
      case 'thin':
        return 'Тонкий';
      case 'smooth':
        return 'Плавный';
      case 'wavy':
        return 'Волнистый';
      case 'shimmer':
        return 'Переливы';
      default:
        return 'Волновой';
    }
  }
}
