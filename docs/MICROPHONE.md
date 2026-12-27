# Микрофон на Android и iOS

Вывод по исходникам Godot 4.8-stable: нативный плагин для записи не требуется. На реальных устройствах это **не проверено**.

## Общее
- `audio/driver/enable_input=true`.
- Захват: `AudioServer.set_input_device_active` и `get_input_frames`, чтение в отдельном потоке.
- Буфер движка: Android около 0,19 с, macOS около 46 мс.
- **Ошибка Godot 4.8 (macOS):** через 3 с без воспроизведения драйвер засыпает и микрофон теряет весь звук. Обход: `EngineMicBackend` во время записи играет беззвучную петлю. Не убирайте её.

## Android
- Пресет: `permissions/record_audio=true`.
- `OS.request_permission("RECORD_AUDIO")`, ответ: `SceneTree.on_request_permissions_result` с `android.permission.RECORD_AUDIO`.
- После согласия движок сам включает захват, поэтому `EngineMicBackend` закрывает и открывает его заново.

## iOS
- Пресет: `privacy/microphone_usage_description`.
- `audio/general/ios/session_category=2` (Play and Record).
- Имя разрешения: `appleembedded.permission.AUDIO_RECORD` (iOS 17+).
- До iOS 17 движок разрешение не запрашивает; расчёт на системный запрос при захвате.
- При отказе iOS может не прислать ответ: игрок отменяет ожидание повторным нажатием.

## Чек-лист на телефоне
1. Первый запуск: разрешить; первые слова записаны.
2. Отказать в доступе, затем включить в настройках.
3. Звонок и сворачивание во время записи.
4. Паузы тишины 10+ секунд.
5. Проводная и Bluetooth-гарнитура, громкость прослушивания.
6. Запись полных 120 с.
7. Порог тишины `VoiceRecorder.LOUD_RMS` в тихой и шумной комнате.

## Если понадобится плагин
Унаследуйте `MicBackend` (`request_permission`, `open`, `read`, `mix_rate`, `close`, сигнал `permission_resolved`) и подставьте его в `VoiceRecorder.backend_factory`. Экраны менять не нужно.
