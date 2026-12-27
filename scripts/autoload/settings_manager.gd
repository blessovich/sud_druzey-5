extends Node
## Глобальные настройки: значения по умолчанию из JSON, изменения в user://.

signal setting_changed(section: String, key: String, value: Variant)

const DEFAULTS_PATH := "res://data/default_settings.json"

var save_path := "user://settings.cfg"
var _defaults: Dictionary = {}
var _values: Dictionary = {}


func _ready() -> void:
	var json := load(DEFAULTS_PATH) as JSON
	if json and json.data is Dictionary:
		_defaults = json.data
	else:
		push_error("Не удалось загрузить " + DEFAULTS_PATH)
	load_settings()


func load_settings() -> void:
	_values = _defaults.duplicate(true)
	var config := ConfigFile.new()
	var error := config.load(save_path)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_warning("Настройки повреждены, используются значения по умолчанию.")
		return
	# Берём только известные ключи с подходящим типом.
	for section: String in _values:
		for key: String in _values[section]:
			var value: Variant = config.get_value(section, key, _values[section][key])
			if typeof(value) == typeof(_values[section][key]):
				_values[section][key] = value


func get_value(section: String, key: String) -> Variant:
	return _values.get(section, {}).get(key)


func set_value(section: String, key: String, value: Variant) -> bool:
	var current: Variant = get_value(section, key)
	if current == null or typeof(current) != typeof(value):
		push_warning("Неверная настройка: %s/%s" % [section, key])
		return false
	if current == value:
		return true
	_values[section][key] = value
	setting_changed.emit(section, key, value)
	return true


func save_settings() -> Error:
	var config := ConfigFile.new()
	for section: String in _values:
		for key: String in _values[section]:
			config.set_value(section, key, _values[section][key])
	var error := config.save(save_path)
	if error != OK:
		push_error("Не удалось сохранить настройки: " + error_string(error))
	return error
