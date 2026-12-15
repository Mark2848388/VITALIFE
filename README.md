# VITALIFE 0.3.0

VITALIFE — Flutter-приложение для привычек, учёбы, спорта и питания. Одна кодовая база для Android и Web.

## В этой версии

- Переработана визуальная система: Material 3, чистые поверхности, единые отступы, более мягкие карточки и светлая/тёмная темы.
- Учёба получила отдельный интерфейс: обзор учебной нагрузки, прогресс выполнения, задания, предметы, заметки и карточки для повторения.
- Добавлены быстрые действия для создания учебных материалов, поиск по учебным записям и просмотр ответа карточки.
- Добавлен Pomodoro-таймер на 25 минут с паузой и сбросом.
- Учебные записи синхронизируются через Supabase `entries` (`kind = study`) и обновляются через Realtime.
- Учебный ИИ получает специализированную инструкцию: объяснять темы, строить планы подготовки, создавать тесты и карточки.
- Деморежим содержит демонстрационные предметы, задания, заметку и карточку.

## Облачная конфигурация

Supabase project ref: `ejufbzuapfjlzljeeold`  
URL: `https://ejufbzuapfjlzljeeold.supabase.co`

Перед сборкой передайте публичные параметры через dart-define:

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://ejufbzuapfjlzljeeold.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Не добавляйте service-role ключ или Cloudflare секреты в Flutter-код. Клиент вызывает защищённую Supabase Edge Function `ai-assistant`; функция проверяет JWT пользователя и обращается к Cloudflare Worker.

## Сборка

```bash
flutter pub get
flutter analyze
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://ejufbzuapfjlzljeeold.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY

flutter build web --release \
  --dart-define=SUPABASE_URL=https://ejufbzuapfjlzljeeold.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

GitHub Actions workflow `Build VITALIFE Android + Web` собирает APK и Web artifact. Workflow `Deploy VITALIFE Web to GitHub Pages` публикует Web-версию при настроенных Pages permissions.

## Текущие ограничения

- Раздел учёбы уже поддерживает локальные демо-записи и облачное хранение через общий `entries` JSON payload. Это не полноценный LMS: пока нет вложений/файлов, повторения карточек по алгоритму интервального повторения, календарного расписания и уведомлений о сроках.
- Pomodoro работает пока открыт экран приложения; фоновые уведомления и сохранение состояния таймера ещё не добавлены.
- Друзья и челленджи имеют базовую схему Supabase, но UI и полноценные сценарии ещё не завершены.
- Поиск продуктов, сканирование штрихкодов и автоматический импорт КБЖУ ещё не реализованы в этой версии.
- ИИ-запрос зависит от доступности и совместимости Cloudflare Worker endpoint. Необходима проверка реального ответа на устройстве.
- Flutter SDK в среде подготовки отсутствует, поэтому `flutter pub get`, `flutter analyze`, сборка APK/Web и запуск на устройстве не выполнялись. Запусти эти проверки в GitHub Actions перед распространением приложения.
