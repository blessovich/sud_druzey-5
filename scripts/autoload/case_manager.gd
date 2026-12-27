extends Node
## Текущее дело: имена и записи. Всё лежит только на устройстве.

signal confirmed_changed(confirmed: bool)

var folder := "user://case"
var names: Array[String] = ["", ""]
var seconds: Array[float] = [0.0, 0.0]
var confirmed := false
var speaker := 0  ## Чья очередь на экране записи.


func _ready() -> void:
	load_case()


func path(index: int) -> String:
	return "%s/speaker_%d.wav" % [folder, index + 1]


func has_recording(index: int) -> bool:
	return seconds[index] > 0.0 and FileAccess.file_exists(path(index))


func has_any() -> bool:
	return has_recording(0) or has_recording(1)


func is_complete() -> bool:
	return has_recording(0) and has_recording(1)


## Новые имена означают новое дело: старые записи удаляются.
func start_case(first: String, second: String) -> void:
	if names[0] != first or names[1] != second:
		clear()
		names = [first, second]
		_save()
	speaker = 0 if not has_recording(0) else 1


func save_recording(index: int, wav: AudioStreamWAV, length: float) -> Error:
	DirAccess.make_dir_recursive_absolute(folder)
	var error := wav.save_to_wav(path(index))
	if error != OK:
		return error
	seconds[index] = length
	_set_confirmed(false)
	return _save()


func delete_recording(index: int) -> void:
	if FileAccess.file_exists(path(index)):
		DirAccess.remove_absolute(path(index))
	seconds[index] = 0.0
	_set_confirmed(false)
	_save()


func load_recording(index: int) -> AudioStreamWAV:
	return AudioStreamWAV.load_from_file(path(index)) if has_recording(index) else null


## Только отметка готовности. Здесь ничего никуда не отправляется.
func confirm() -> bool:
	if not is_complete():
		return false
	_set_confirmed(true)
	return _save() == OK


func clear() -> void:
	for i in 2:
		if FileAccess.file_exists(path(i)):
			DirAccess.remove_absolute(path(i))
	if FileAccess.file_exists(folder + "/case.json"):
		DirAccess.remove_absolute(folder + "/case.json")
	names = ["", ""]
	seconds = [0.0, 0.0]
	speaker = 0
	_set_confirmed(false)


func load_case() -> void:
	names = ["", ""]
	seconds = [0.0, 0.0]
	confirmed = false
	if not FileAccess.file_exists(folder + "/case.json"):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "/case.json"))
	if not (data is Dictionary and data.get("names") is Array and data.get("seconds") is Array
			and data.names.size() == 2 and data.seconds.size() == 2):
		return
	for i in 2:
		names[i] = str(data.names[i])
		seconds[i] = float(data.seconds[i])
		if not FileAccess.file_exists(path(i)):
			seconds[i] = 0.0
	confirmed = data.get("confirmed") == true and is_complete()


func _set_confirmed(value: bool) -> void:
	if confirmed != value:
		confirmed = value
		confirmed_changed.emit(value)


func _save() -> Error:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder + "/case.json", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"names": names, "seconds": seconds, "confirmed": confirmed}))
	return OK
