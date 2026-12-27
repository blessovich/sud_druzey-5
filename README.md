# Суд друзей

Мультяшная мобильная игра: двое рассказывают свои версии конфликта, гусь-судья выносит юмористический вердикт с помощью ИИ.

## Запуск
Godot 4.8 (проверено на 4.8.stable). Импортируйте `project.godot` и нажмите F5.

## Проверка
    godot --headless --path . --import
    godot --headless --path . res://tests/smoke_test.tscn

Код возврата 0 означает успех. Два предупреждения (неверный тип настройки, отсутствующая сцена) вызываются тестом намеренно.

## Структура
- `scenes/` — сцены
- `scripts/autoload/` — глобальные менеджеры
- `scripts/ui/` — скрипты интерфейса
- `assets/` — шрифты, изображения, звук
- `data/` — JSON-данные
- `tests/` — проверки (исключить из экспорта)

## Автозагрузки
- `SettingsManager`: `get_value`, `set_value`, `save_settings`; значения по умолчанию в `data/default_settings.json`.
- `AudioManager`: `play_music`, `stop_music`, `play_sfx`; шины Music и SFX.
- `SceneManager`: `await SceneManager.change_scene("res://scenes/...")`.
- `GameManager`: `go_to_main`, сохранение настроек при сворачивании и закрытии.

## Экран
Базовое разрешение 1080×1920, портрет, режим `canvas_items` + `expand`. Новые экраны размещайте в контейнерах со скриптом `scripts/ui/safe_area.gd`.

## Правила
- Секретные ключи не хранятся в Godot: запросы к OpenAI пойдут через Cloudflare Worker.
- Разработка идёт этапами, состояние записано в `DEVELOPMENT_STATUS.md`.

## Гусь-Судья
Добавьте `scenes/characters/GooseJudge.tscn` на экран. Начало координат на полу между лапками; размер около 800×900, в прыжке нужно до 1010 по высоте.

    goose.emotion = GooseJudge.Emotion.HAPPY   # NEUTRAL, HAPPY, SURPRISED, ANGRY, LAUGHING
    goose.loop = GooseJudge.Loop.SWAY          # NONE, IDLE, SWAY
    goose.play_action(&"gavel_hit")            # surprised, angry, laugh, gavel_hit
    goose.blink()                              # auto_blink включён по умолчанию

Свойства `emotion`, `loop`, `auto_blink`, `show_block` задаются и в инспекторе. Сигналы: `emotion_changed`, `action_finished`, `gavel_struck`.

- Ручная проверка: откройте `scenes/dev/GoosePreview.tscn` и нажмите F6.
- Тест: `godot --headless --path . res://tests/goose_test.tscn`
- Рисунок правится в `tools/make_goose_art.py`. `tools/build_goose.gd` пересобирает сцену и эмоции и **перезаписывает ручные правки** в них.
- `scenes/dev`, `tools`, `tests` исключить из экспорта.

## Меню и экраны
Стартовая сцена: `scenes/screens/MainMenu.tscn`. Экраны наследуют `ScreenBase`, их элементы создаются в скриптах `scripts/screens/`. `scenes/Main.tscn` из этапа 1 сохранена, но больше не стартовая.

- Бесплатных судов 3 в день (`GameManager.DAILY_TRIALS`). Суд списывается только вызовом `consume_trial()` после выдачи вердикта.
- История: `GameManager.add_history({"date": ..., "title": ..., "verdict": ...})`.
- Судьи: `data/judges.json`. Это один Гусь с разными характерами.
- Генераторы: `tools/make_menu_art.py`, `tools/make_sounds.py`, `tools/build_theme.gd`.
- Тест меню: `godot --headless --path . res://tests/menu_test.tscn`
- Шрифт Rubik (SIL OFL, `assets/fonts/OFL.txt`): включите лицензию в экраны «О приложении» или поставку.

## Запись голосов
`NewCase` → `Recording` → `Handoff` → `Recording` → `ReviewRecordings`. До 120 с на участника, WAV моно с половинной частотой захвата. Файлы и имена в `user://case/`, управляет `CaseManager`. Ничего никуда не отправляется.

- Тест: `godot --headless --path . res://tests/recording_test.tscn`
- Настоящий захват: `godot --headless --audio-driver PulseAudio --path . -s tools/check_real_mic.gd`
- Мобильные платформы: `docs/MICROPHONE.md`.
