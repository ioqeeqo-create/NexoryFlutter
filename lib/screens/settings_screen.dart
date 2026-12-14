import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/nexory_api.dart';
import '../services/nexory_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _subPage; // null | 'appearance' | 'player' | 'mini' | 'services'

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
      child: _subPage == null
          ? _buildRoot(store, fg, muted, card)
          : _buildSubView(store, fg, muted, card),
    );
  }

  Widget _buildRoot(NexoryStore store, Color fg, Color muted, Color card) {
    final mins = (store.listenSeconds / 60).floor();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 170),
      children: [
        Text('Настройки', style: TextStyle(color: fg, fontSize: 28, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/images/nexory-icon.png', width: 46, height: 46),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nexory Local', style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w700)),
                    Text('${store.listenTrackCount} треков · $mins мин прослушивания', style: TextStyle(color: muted, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _navRow(Icons.palette_outlined, 'Внешний вид', 'Темы, шрифты, стекло', card, fg, muted, () => setState(() => _subPage = 'appearance')),
        _navRow(Icons.play_circle_outline, 'Плеер', 'Режим обложки, фон, ползунок', card, fg, muted, () => setState(() => _subPage = 'player')),
        _navRow(Icons.view_agenda_outlined, 'Мини-плеер', 'Стиль капсулы над док-баром', card, fg, muted, () => setState(() => _subPage = 'mini')),
        _navRow(Icons.key_outlined, 'Сервисы и токены', 'Яндекс, VK, SoundCloud, Gateway', card, fg, muted, () => setState(() => _subPage = 'services')),
      ],
    );
  }

  Widget _navRow(IconData icon, String title, String sub, Color card, Color fg, Color muted, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
                    Text(sub, style: TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: muted),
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () => setState(() => _subPage = null),
                icon: Icon(Icons.arrow_back_ios_new, color: fg, size: 20),
              ),
              Text(titles[_subPage] ?? '', style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 170),
            children: [
              if (_subPage == 'appearance') ..._appearanceSection(store, fg, muted, card),
              if (_subPage == 'player') ..._playerSection(store, fg, muted, card),
              if (_subPage == 'mini') ..._miniSection(store, fg, muted, card),
              if (_subPage == 'services') ..._servicesSection(store, fg, muted, card),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _appearanceSection(NexoryStore store, Color fg, Color muted, Color card) {
    const themes = [
      ('amoled', 'AMOLED', Color(0xFF000000)),
      ('dark', 'Тёмная', Color(0xFF0E1117)),
      ('light', 'Светлая', Color(0xFFF5F5F7)),
      ('rose', 'Розовая', Color(0xFF3A0C22)),
    ];
    const fonts = [
      ('MedeoSans', 'Medeo Sans'),
      ('MedeoMono', 'Medeo Mono'),
      ('MedeoPixel', 'Medeo Pixel'),
    ];
    return [
      Text('Тема оформления', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.4,
        children: themes.map((t) {
          final active = store.themePreset == t.$1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              store.update(() => store.themePreset = t.$1);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: active ? fg : Colors.transparent, width: 1.8),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(color: t.$3, shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
                  ),
                  const SizedBox(width: 10),
                  Text(t.$2, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 18),
      Text('Шрифт', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: fonts.map((f) {
          final active = store.fontFamily == f.$1;
          return ChoiceChip(
            label: Text(f.$2, style: TextStyle(fontFamily: f.$1, color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg)),
            selected: active,
            selectedColor: fg,
            backgroundColor: card,
            onSelected: (_) => store.update(() => store.fontFamily = f.$1),
          );
        }).toList(),
      ),
      const SizedBox(height: 18),
      _capsuleSlider(
        label: 'Размытие стекла',
        value: store.glassBlur,
        min: 0,
        max: 48,
        fg: fg,
        card: card,
        onChanged: (v) => store.update(() => store.glassBlur = v),
      ),
      const SizedBox(height: 12),
      _capsuleSlider(
        label: 'Прозрачность стекла',
        value: store.glassOpacity,
        min: 0.25,
        max: 0.95,
        fg: fg,
        card: card,
        onChanged: (v) => store.update(() => store.glassOpacity = v),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            Expanded(child: Text('Акцент из обложки', style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w600))),
            CupertinoSwitch(
              value: store.accentFromCover,
              onChanged: (v) => store.update(() => store.accentFromCover = v),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _playerSection(NexoryStore store, Color fg, Color muted, Color card) {
    const seekStyles = [
      ('wave', 'Волновой'),
      ('live', 'Живая волна'),
      ('classic', 'Классический'),
      ('thin', 'Тонкий'),
      ('smooth', 'Плавный'),
      ('wavy', 'Волнистый'),
      ('shimmer', 'Переливы'),
    ];
    return [
      Text('Стиль полосы перемотки', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: seekStyles.map((s) {
          final active = store.seekbarStyle == s.$1;
          return ChoiceChip(
            label: Text(s.$2),
            selected: active,
            selectedColor: fg,
            backgroundColor: card,
            labelStyle: TextStyle(color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg),
            onSelected: (_) => store.update(() => store.seekbarStyle = s.$1),
          );
        }).toList(),
      ),
    ];
  }

  List<Widget> _miniSection(NexoryStore store, Color fg, Color muted, Color card) {
    const modes = [
      ('capsule', 'Капсула'),
      ('standard', 'Стандартный'),
      ('minimal', 'Минимализм'),
    ];
    return [
      Text('Стиль мини-плеера', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 8),
      ...modes.map((m) {
        final active = store.miniPlayerStyle == m.$1;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => store.update(() => store.miniPlayerStyle = m.$1),
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: active ? fg : Colors.transparent, width: 1.6),
              ),
              child: Row(
                children: [
                  Text(m.$2, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (active) Icon(Icons.check_circle, color: fg),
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
      Text('Режим работы API', style: TextStyle(color: muted, fontSize: 13)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: apiModes.map((m) {
          final active = store.apiMode == m.$1;
          return ChoiceChip(
            label: Text(m.$2),
            selected: active,
            selectedColor: fg,
            backgroundColor: card,
            labelStyle: TextStyle(color: active ? (fg == Colors.white ? Colors.black : Colors.white) : fg),
            onSelected: (_) => store.update(() => store.apiMode = m.$1),
          );
        }).toList(),
      ),
      const SizedBox(height: 12),
      _tokenField('Яндекс Музыка OAuth Токен', _ymCtrl, fg, muted, card),
      _tokenField('VK Токен', _vkCtrl, fg, muted, card),
      _tokenField('SoundCloud Client ID', _scCtrl, fg, muted, card),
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
              minimumSize: const Size(56, 48),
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

  Widget _tokenField(String label, TextEditingController ctrl, Color fg, Color muted, Color card) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        style: TextStyle(color: fg, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: muted, fontSize: 13),
          filled: true,
          fillColor: card,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _capsuleSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required Color fg,
    required Color card,
    required ValueChanged<double> onChanged,
  }) {
    final ratio = ((value - min) / (max - min)).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 13.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (ctx, c) {
            return GestureDetector(
              onHorizontalDragUpdate: (d) {
                final r = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                onChanged(min + (max - min) * r);
              },
              onTapDown: (d) {
                final r = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                onChanged(min + (max - min) * r);
              },
              child: Container(
                height: 28,
                decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14)),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(
                    height: 28,
                    decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
