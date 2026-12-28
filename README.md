<div align="center">

<img src="assets/images/nexory-icon.png" alt="Nexory Mobile" width="92" height="92" />

# Nexory Mobile (iOS & Android)

**Нативный мобильный музыкальный плеер на Flutter (Impeller 120 FPS)**

Яндекс Музыка · VK Музыка · SoundCloud · Моя волна · 60 FPS Караоке

[![Release](https://img.shields.io/github/v/release/ioqeeqo-create/NexoryFlutter?style=flat-square&color=111111&labelColor=222222)](https://github.com/ioqeeqo-create/NexoryFlutter/releases/latest)
[![iOS](https://img.shields.io/badge/iOS-IPA%20(Unsigned)-000000?style=flat-square&logo=apple)](https://github.com/ioqeeqo-create/NexoryFlutter/releases/latest)
[![Android](https://img.shields.io/badge/Android-APK-3DDC84?style=flat-square&logo=android&logoColor=white)](https://github.com/ioqeeqo-create/NexoryFlutter/releases/latest)

[**Скачать последнюю сборку (Nexory.ipa + Nexory.apk)**](https://github.com/ioqeeqo-create/NexoryFlutter/releases/latest)

</div>

---

## Возможности

- **3 музыкальных сервиса** — Яндекс Музыка (OAuth), VK Музыка (Access Token) и SoundCloud (Client ID + автопоиск) с прямым режимом или через опциональный Gateway.
- **«Моя волна» без повторов** — продолжение сессии `/rotor/session/{id}/tracks` с историей `queue`, отправка фидбека (`radioStarted / trackStarted / trackFinished / skip`), клиентская дедупликация по 160 трекам и фоновая предзагрузка.
- **Плавное караоке без подпрыгивания** — постоянный `fontSize`, GPU `scale`, прогрессивный блюр по дистанции и переход к строке по тапу.
- **Таймер сна** — пресеты `10 / 15 / 30 / 45 / 60 мин` и «После трека» с плавным 10-секундным затуханием громкости.
- **Итоги Nexory** — локальная статистика прослушиваний (время в эфире, топ-5 исполнителей, «Забытые любимые» с запуском в один тап).
- **Кастомизация** — 4 темы (`AMOLED`, `Тёмная`, `Светлая`, `Розовая`), 5 шрифтов (`Medeo Sans`, `Roboto Flex`, `Medeo Mono`, `Medeo Pixel`, `Minecraft`), 7 стилей полосы перемотки, 3 режима полноэкранного плеера и 3 стиля мини-плеера.
- **Нативные жесты** — свайп вниз для закрытия плеера, свайп назад в подразделах настроек, быстрый поиск по настройкам.

---

## Установка

1. Перейдите в [**Releases**](https://github.com/ioqeeqo-create/NexoryFlutter/releases/latest).
2. Для **iOS**: скачайте `Nexory.ipa` и установите через AltStore / SideStore / TrollStore / Sideloadly.
3. Для **Android**: скачайте и установите `Nexory.apk`.
4. Откройте **Настройки → Сервисы и токены** и подключите нужные площадки.

---

## Десктопная версия

Версия для Windows (Rust + Tauri v2, AudioFX, локальные FLAC/MP3, оверлей поверх игр, Discord RPC):
👉 [**NexoryDesktop**](https://github.com/ioqeeqo-create/NexoryDesktop)
