extends Node
## godot --headless --path . res://tests/smoke_test.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, title: String) -> void:
	print(("OK   " if condition else "FAIL ") + title)
	if not condition:
		_failures += 1


func _run() -> void:
	var tree := get_tree()
	# Переживаем смену сцен.
	reparent(tree.root)
	tree.current_scene = null

	# Отдельный файл, чтобы не трогать настройки игрока.
	SettingsManager.save_path = "user://settings_test.cfg"
	DirAccess.remove_absolute(SettingsManager.save_path)
	SettingsManager.load_settings()

	_check(SettingsManager.get_value("audio", "music_volume") == 0.8, "настройки по умолчанию")
	_check(not SettingsManager.set_value("audio", "music_volume", "x"), "неверный тип отклонён")
	_check(SettingsManager.set_value("audio", "music_volume", 0.5), "настройка изменена")
	var bus := AudioServer.get_bus_index(&"Music")
	_check(bus >= 0 and is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5)), "громкость применена к шине")
	SettingsManager.set_value("audio", "sfx_enabled", false)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "эффекты выключаются")
	_check(SettingsManager.save_settings() == OK, "настройки сохранены")
	SettingsManager.set_value("audio", "music_volume", 0.1)
	SettingsManager.load_settings()
	_check(SettingsManager.get_value("audio", "music_volume") == 0.5, "настройки прочитаны с диска")

	_check(not await SceneManager.change_scene("res://scenes/Missing.tscn"), "отсутствующая сцена отклонена")
	for i in 2:
		_check(await SceneManager.change_scene(GameManager.MAIN_SCENE), "переход на главную №%d" % (i + 1))
	_check(tree.current_scene != null and tree.current_scene.name == &"MainMenu", "меню открыто")
	_check(not SceneManager.is_transitioning, "переход завершён")
	var title := tree.current_scene.get_node("SafeArea/Content/Title") as Label
	_check(title.text == "СУД\nДРУЗЕЙ", "заголовок на экране")

	DirAccess.remove_absolute(SettingsManager.save_path)
	print("Ошибок: %d" % _failures)
	tree.quit(1 if _failures else 0)
