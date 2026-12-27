extends CanvasLayer
## Переходы между сценами с затемнением.

signal transition_started(path: String)
signal transition_finished(path: String)

const FADE_TIME := 0.25
const FADE_COLOR := Color(0.07, 0.03, 0.13)

var is_transitioning := false
var _overlay := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.color = FADE_COLOR
	_overlay.modulate.a = 0.0
	_overlay.visible = false
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Возвращает false, если переход уже идёт или сцену нельзя загрузить.
func change_scene(path: String) -> bool:
	if is_transitioning:
		return false
	if not ResourceLoader.exists(path, "PackedScene"):
		push_warning("Сцена не найдена: " + path)
		return false
	var scene := load(path) as PackedScene
	if scene == null or not scene.can_instantiate():
		push_warning("Сцену нельзя открыть: " + path)
		return false
	is_transitioning = true
	transition_started.emit(path)
	_overlay.visible = true  # Заодно блокирует нажатия.
	await _fade(1.0)
	var error := get_tree().change_scene_to_packed(scene)
	if error == OK:
		await get_tree().scene_changed
	else:
		push_error("Ошибка смены сцены: " + error_string(error))
	await _fade(0.0)
	_overlay.visible = false
	is_transitioning = false
	if error == OK:
		transition_finished.emit(path)
	return error == OK


func _fade(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_overlay, "modulate:a", alpha, FADE_TIME)
	await tween.finished
