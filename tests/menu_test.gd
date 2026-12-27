extends Node
## godot --headless --path . res://tests/menu_test.tscn

var _failures := 0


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


## Настоящий щелчок по центру элемента: проверяет и то, что его ничто не перекрывает.
func _click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _find(id: String) -> Control:
	return _scene().find_child(id, true, false) as Control


func _open(id: String, expected: String) -> void:
	await _click(_find(id))
	await _wait(1.6)
	_check(_scene().name == expected, "кнопка %s открывает %s" % [id, expected])


func _back() -> void:
	await _click(_find("Back"))
	await _wait(1.0)
	_check(_scene().name == &"MainMenu", "возврат в меню")


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	SettingsManager.save_path = "user://t_settings.cfg"
	GameManager.progress_path = "user://t_progress.cfg"
	GameManager.history_path = "user://t_history.json"
	CaseManager.folder = "user://t_case"
	CaseManager.load_case()
	_cleanup()
	SettingsManager.load_settings()

	await SceneManager.change_scene(GameManager.MAIN_SCENE)
	_check(_find("start").disabled, "во время появления кнопки выключены")
	await _wait(2.2)
	_check(not _find("start").disabled and _find("judge").modulate.a == 1.0, "кнопки появились")
	_check(_scene()._goose_slot.goose.position.y == 0.0, "гусь на месте")

	await _open("history", "History")
	await _back()
	GameManager.add_history({"date": "2026-12-26", "title": "Тест", "verdict": "Мир"})
	await _open("history", "History")
	_check(_find("List").get_child_count() == 1, "запись истории показана")
	await _back()

	await _open("settings", "Settings")
	await _click(_find("sfx_toggle"))
	_check(SettingsManager.get_value("audio", "sfx_enabled") == false, "эффекты выключены кнопкой")
	(_find("music_volume") as HSlider).value = 0.3
	_check(is_equal_approx(SettingsManager.get_value("audio", "music_volume"), 0.3), "ползунок меняет громкость")
	await _back()
	SettingsManager.load_settings()
	_check(SettingsManager.get_value("audio", "sfx_enabled") == false, "настройки сохранены")

	await _open("judge", "JudgeSelect")
	await _click(_find("strict"))
	_check(GameManager.current_judge().id == "strict", "судья выбран")
	await _back()
	_check(_scene()._goose_slot.goose.emotion == GooseJudge.Emotion.ANGRY, "меню показывает выбранного судью")

	await _open("start", "NewCase")
	await _click(_find("Save"))
	_check(_scene().name == &"NewCase", "пустые имена отклонены")
	(_find("First") as LineEdit).text = "Аня"
	(_find("Second") as LineEdit).text = "Боря"
	await _click(_find("Save"))
	await _wait(1.0)
	_check(_scene().name == &"Recording" and CaseManager.names[1] == "Боря", "стороны записаны, открыта запись")
	_check(GameManager.trials_left() == 3, "имена не тратят суд")
	await SceneManager.change_scene(GameManager.MAIN_SCENE)

	for i in 3:
		GameManager.consume_trial()
	_check(GameManager.trials_left() == 0 and not GameManager.consume_trial(), "лимит соблюдается")
	await _click(_find("start"))
	await _wait(1.6)
	_check(_scene().name == &"MainMenu" and _find("Notice").visible, "без попыток суд не начинается")

	# Разные вертикальные экраны: всё внутри окна и без наложений.
	for size: Vector2i in [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920), Vector2i(1080, 2640)]:
		get_tree().root.content_scale_size = size
		get_tree().root.size = size
		for screen: String in ["MainMenu", "History", "Settings", "JudgeSelect", "NewCase", "Recording", "Handoff", "ReviewRecordings"]:
			await SceneManager.change_scene("res://scenes/screens/%s.tscn" % screen)
			await _wait(0.1)
			var content: Control = _scene().get_node("SafeArea/Content")
			var view := get_viewport().get_visible_rect()
			var fits := view.encloses(content.get_global_rect())
			var bottom := 0.0
			for child: Control in content.get_children():
				if child.visible:
					fits = fits and child.position.y >= bottom - 1
					bottom = child.position.y + child.size.y
			_check(fits, "%s помещается в %s (видимая область %s)" % [screen, size, view.size])

	_cleanup()
	print("Ошибок: %d" % _failures)
	get_tree().quit(1 if _failures else 0)


func _cleanup() -> void:
	CaseManager.clear()
	for path: String in ["user://t_settings.cfg", "user://t_progress.cfg", "user://t_history.json"]:
		DirAccess.remove_absolute(path)
