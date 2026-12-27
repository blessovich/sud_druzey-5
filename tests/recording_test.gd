extends Node
## godot --headless --path . res://tests/recording_test.tscn

const Fake := preload("res://tests/fake_mic.gd")

var _failures := 0
var _mode := "voice"
var _mic: Fake


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, title: String) -> void:
	print(("OK   " if condition else "FAIL ") + title)
	if not condition:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _scene() -> Node:
	return get_tree().current_scene


func _find(id: String) -> Control:
	return _scene().find_child(id, true, false) as Control


func _click(id: String, settle := 0.15) -> void:
	var control := _find(id)
	if control == null or not control.is_visible_in_tree():
		_check(false, "на экране %s нет элемента %s" % [_scene().name, id])
		return
	var at := control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await get_tree().process_frame
	await _wait(settle)


func _on_screen(screen: String) -> void:
	await _wait(0.8)
	_check(_scene().name == screen, "открыт экран " + screen)


## Один проход записи заданной длины в кадрах (44100 в секунду).
func _record(mode: String, chunk := 8820, time := 0.6) -> String:
	_mode = mode
	_scene().recorder._backend.mode = mode
	_scene().recorder._backend.chunk = chunk
	await _click("Mic", time)
	if _scene().recorder.state != VoiceRecorder.State.IDLE:
		await _click("Mic")
	return (_find("Status") as Label).text


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	CaseManager.folder = "user://t_case"
	CaseManager.clear()
	SettingsManager.save_path = "user://t_settings.cfg"
	VoiceRecorder.backend_factory = func() -> MicBackend:
		_mic = Fake.new()
		_mic.mode = _mode
		return _mic
	_check(VoiceRecorder.MAX_SECONDS == 120.0, "лимит 120 секунд")

	CaseManager.start_case("Аня", "Боря")
	await SceneManager.change_scene("res://scenes/screens/Recording.tscn")

	# Отказы и пустые записи.
	for pair: Array in [["denied", "Нет доступа"], ["broken", "Не удалось включить"],
			["silence", "не слышно"]]:
		var text: String = await _record(pair[0])
		_check(pair[1] in text and not CaseManager.has_recording(0), "отклонено: " + pair[0])
	var short: String = await _record("voice", 200, 0.3)
	_check("короткая" in short and not CaseManager.has_recording(0), "короткая запись отклонена")
	var gaps: String = await _record("voice", 20, 2.6)
	_check("Сбой микрофона" in gaps and not CaseManager.has_recording(0), "обрывки звука: это сбой, а не короткая запись")
	var none: String = await _record("nothing", 0, 3.6)
	_check("не даёт звук" in none, "нет сигнала: остановка сама")

	# Ожидание разрешения и отмена.
	_scene().recorder._backend.mode = "pending"
	await _click("Mic")
	_check(_scene().recorder.state == VoiceRecorder.State.REQUESTING, "ждём разрешение")
	await _click("Mic")
	_check(_scene().recorder.state == VoiceRecorder.State.IDLE, "ожидание отменено")
	_mic.permission_resolved.emit(true)
	_check(_scene().recorder.state == VoiceRecorder.State.IDLE and not _mic.is_open, "поздний ответ не включает микрофон")

	# Нормальная запись первого: таймер, индикация, остановка.
	_mic.mode = "voice"
	_mic.chunk = 8820
	await _click("Mic", 1.2)
	_check(_scene().recorder.state == VoiceRecorder.State.RECORDING and _find("Mic").recording, "идёт запись")
	_check((_find("Timer") as Label).text.begins_with("0:01 / 2:00"), "таймер идёт")
	_check(not _find("Back").visible, "во время записи «назад» скрыта")
	await _wait(0.5)
	await _click("Mic")
	_check(CaseManager.has_recording(0) and not _mic.is_open, "запись 1 сохранена, микрофон закрыт")
	var wav := CaseManager.load_recording(0)
	_check(wav != null and not wav.stereo and wav.mix_rate == 22050, "WAV моно 22050 Гц")
	_check(absf(wav.get_length() - CaseManager.seconds[0]) < 0.05, "длительность совпадает")

	await _click("Listen")
	_check(_scene()._player.playing and (_find("Listen") as Button).text == "СТОП", "прослушивание")
	await _click("Listen")
	_check(not _scene()._player.playing and (_find("Listen") as Button).text == "СЛУШАТЬ", "стоп")
	await _click("Redo")
	await _click("No")
	_check(CaseManager.has_recording(0), "отмена удаления")
	await _click("Redo")
	await _click("Yes")
	_check(not CaseManager.has_recording(0) and not FileAccess.file_exists(CaseManager.path(0)), "запись 1 удалена")
	await _record("voice", 8820, 1.0)
	_check(CaseManager.has_recording(0), "перезаписана")

	await _click("Next")
	await _on_screen("Handoff")
	_check(_find("Listen") == null, "на передаче чужую запись не послушать")
	await _click("Ready")
	await _on_screen("Recording")
	_check(CaseManager.speaker == 1, "очередь второго")

	# Лимит: 130 секунд звука обрезаются ровно до 120.
	_mic.chunk = 44100 * 13
	await _click("Mic", 1.0)
	_check(_scene().recorder.state == VoiceRecorder.State.IDLE, "запись остановилась сама")
	_check(is_equal_approx(CaseManager.seconds[1], 120.0), "сохранено ровно 120 секунд")

	await _click("Next")
	await _on_screen("ReviewRecordings")
	_check(not CaseManager.confirmed, "без подтверждения не готово")

	for i in 2:
		await _click("Listen%d" % i)
		_check(_scene()._player.playing, "прослушивание на проверке %d" % (i + 1))
		await _click("Listen%d" % i)
	await _click("Confirm")
	await _click("No")
	_check(not CaseManager.confirmed, "подтверждение можно отменить")
	await _click("Confirm")
	await _click("Yes")
	_check(CaseManager.confirmed, "подтверждено")

	await _click("Delete0")
	await _click("Yes")
	_check(not CaseManager.has_recording(0) and not CaseManager.confirmed, "удаление снимает подтверждение")
	_check((_find("Confirm") as Button).disabled, "с одной записью подтвердить нельзя")
	_check(not CaseManager.confirm(), "хранилище тоже отказывает")
	await _click("Record0")
	await _on_screen("Recording")
	await _record("voice", 8820, 1.0)
	await _click("Next")
	await _on_screen("ReviewRecordings")
	await _click("Redo1")
	await _click("Yes")
	await _on_screen("Recording")
	_check(CaseManager.speaker == 1 and not CaseManager.has_recording(1), "перезапись второго с проверки")

	# Сворачивание во время записи сохраняет сказанное.
	_mic.chunk = 8820
	await _click("Mic", 1.0)
	_scene().notification(NOTIFICATION_APPLICATION_PAUSED)
	_check(CaseManager.has_recording(1) and not _mic.is_open, "сворачивание: запись сохранена")

	# Уход с экрана во время записи закрывает микрофон.
	CaseManager.delete_recording(1)
	_scene()._refresh()
	await _wait(0.1)
	await _click("Mic", 0.3)
	var mic := _mic
	await SceneManager.change_scene(GameManager.MAIN_SCENE)
	_check(not mic.is_open, "уход с экрана закрывает микрофон")

	# Перезапуск приложения.
	CaseManager.load_case()
	_check(CaseManager.names == ["Аня", "Боря"] and CaseManager.has_recording(0), "дело читается с диска")
	CaseManager.start_case("Аня", "Боря")
	_check(CaseManager.has_recording(0) and CaseManager.speaker == 1, "те же имена: записи целы")
	CaseManager.start_case("Вася", "Боря")
	_check(not CaseManager.has_any() and not FileAccess.file_exists(CaseManager.path(0)), "новое дело: записи удалены")

	CaseManager.clear()
	DirAccess.remove_absolute(SettingsManager.save_path)
	print("Ошибок: %d" % _failures)
	get_tree().quit(1 if _failures else 0)
