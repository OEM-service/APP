# Онлайн-заправка — iOS (SwiftUI)

Интерактивное приложение: **регистрация** на бэкенде, **карта АЗС** (публичный `map/bbox`), **чаты** и **звонки/видео** (LiveKit), сценарий **заправки**, **помощник AI** через сервер.

## Требования

- **Xcode 16+** (рекомендуется)
- **iOS 17.0+** (карта: `Map` + `MapAnnotation`, обновлённые `onChange`)
- Аккаунт Apple Developer для запуска на устройстве (камера, микрофон, геолокация)

## Swift Package: LiveKit

1. В Xcode: **File → Add Package Dependencies…**
2. URL: `https://github.com/livekit/client-sdk-swift`
3. Версия: **Up to Next Major** от **2.0.0** (или последняя стабильная **2.x**)
4. Продукт **LiveKit** подключите к target приложения.

Без пакета проект не соберётся (используются `Room`, `VideoView`, `VideoTrack`).

## Собрать проект в Xcode

1. **File → New → Project…** → **iOS** → **App**  
   - Interface: **SwiftUI**  
   - Language: **Swift**  
2. Сохраните проект (удобно рядом с папкой `OnlineFueling-iOS`).
3. Удалите автогенерированный `ContentView.swift`, если заменяете точку входа.
4. Перетащите в target папки: **`App/`**, **`Models/`**, **`Theme/`**, **`Views/`**, **`Components/`**, **`ViewModels/`**, **`Services/`** (галочка **Copy items if needed**).
5. Замените `@main` приложения на `App/OnlineFuelingApp.swift` (дубликат `@main` удалите).
6. Подключите пакет **LiveKit** (см. выше).
7. **Signing & Capabilities** — своя Team.
8. **Privacy** — в `Info` target добавьте ключи (или объедините с `Info.plist.example`):
   - **Privacy - Location When In Use** — текст про карту АЗС  
   - **Privacy - Camera** — видеозвонки  
   - **Privacy - Microphone** — звонки  
9. Для отладки по **HTTP** (LAN): в **Info** → **App Transport Security** → **Allow Arbitrary Loads** = **YES** *или* **Exception Domains** для IP Mac (в продакшене лучше только HTTPS).

**⌘R** — запуск.

## Вкладки

| Вкладка | Содержание |
|--------|------------|
| **Заправка** | Домашний экран, список АЗС (мок), переход на **карту**, сценарий налива |
| **Карта** | АЗС из `GET /api/v1/map/bbox?kinds=azs`, выбор пина → **Заправить здесь** |
| **Чаты** | Треды `GET .../chat/threads`, диалог, опрос новых сообщений; блок **Позвонить** по `client_id` |
| **Ещё** | Помощник AI, профиль (`/me`, `/me/profile`), настройки сервера |

Входящие звонки: опрос `GET .../comms/calls/recent` (как в comms-lab). Нужны **LiveKit** на сервере и доступный с телефона **`LIVEKIT_URL`** (не только `127.0.0.1` с внешней сети).

## Бэкенд

1. Запустите **`BackEnd/online-fueling-backend-go`** (порт **8080**), Postgres, при необходимости **LiveKit** (`deploy/docker-compose` profile `comms`).
2. Для помощника: **`client-assistant-api`**, в окружении бэкенда `ASSISTANT_BASE_URL` / `ASSISTANT_SERVER_SECRET`.
3. Первый экран приложения: ввод **базового URL** → **`POST /api/v1/mobile/register`** → токен в **Keychain**.

## Структура каталогов

| Путь | Назначение |
|------|------------|
| `App/` | `OnlineFuelingApp`, `SessionGate` |
| `Models/` | АЗС, топливо, API-модели чата/карты/звонков |
| `ViewModels/` | `FuelingViewModel`, `CallCoordinator` |
| `Services/` | HTTP, карта, чат, звонки, LiveKit-вью, Keychain |
| `Views/` | Онбординг, карта, мессенджер, оверлеи вызова, профиль, настройки |
| `Theme/` / `Components/` | Стиль и UI-заправки |

## Дизайн и дальнейшие шаги

Сейчас используется существующая тёмная тема (`AppTheme`, стеклянные карточки). Когда пришлёте **скриншоты референса**, можно подогнать типографику, отступы, карточки АЗС и поведение карты (кластеры, bottom sheet, брендовые цвета).
