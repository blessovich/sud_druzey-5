extends Node
## Состояние игры: судья, бесплатные разбирательства, история.

signal trials_changed(left: int)
signal judge_changed(id: String)

const MAIN_SCENE := "res://scenes/screens/MainMenu.tscn"
const JUDGES_PATH := "res://data/judges.json"
const DAILY_TRIALS := 3

var progress_path := "user://progress.cfg"
var history_path := "user://history.json"
var judges: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	judges = (load(JUDGES_PATH) as JSON).data


func go_to_main() -> void:
	SceneManager.change_scene(MAIN_SCENE)


func current_judge() -> Dictionary:
	var id: String = SettingsManager.get_value("game", "judge")
	for judge: Dictionary in judges:
		if judge.id == id:
			return judge
	return judges[0]


func select_judge(id: String) -> bool:
	if not judges.any(func(judge: Dictionary) -> bool: return judge.id == id):
		return false
	SettingsManager.set_value("game", "judge", id)
	SettingsManager.save_settings()
	judge_changed.emit(id)
	return true


## Локальный счётчик. Защиту от обхода можно сделать только на сервере.
func trials_left() -> int:
	var config := ConfigFile.new()
	if config.load(progress_path) != OK or config.get_value("trials", "date", "") != _today():
		return DAILY_TRIALS
	return clampi(DAILY_TRIALS - int(config.get_value("trials", "used", 0)), 0, DAILY_TRIALS)


## Вызывать только когда вердикт действительно выдан.
func consume_trial() -> bool:
	var left := trials_left()
	if left <= 0:
		return false
	var config := ConfigFile.new()
	config.set_value("trials", "date", _today())
	config.set_value("trials", "used", DAILY_TRIALS - left + 1)
	if config.save(progress_path) != OK:
		return false
	trials_changed.emit(left - 1)
	return true


func load_history() -> Array:
	if not FileAccess.file_exists(history_path):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(history_path))
	if not data is Array:
		return []
	return data.filter(func(item: Variant) -> bool: return item is Dictionary)


func add_history(entry: Dictionary) -> Error:
	var items := load_history()
	items.push_front(entry)
	var file := FileAccess.open(history_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(items.slice(0, 50)))
	return OK


func _today() -> String:
	return Time.get_date_string_from_system()


func _notification(what: int) -> void:
	# На телефоне приложение могут закрыть из фона без предупреждения.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SettingsManager.save_settings()
