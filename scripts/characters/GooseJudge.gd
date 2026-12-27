@tool
class_name GooseJudge
extends Node2D
## Гусь-Судья. Начало координат находится на полу между лапками.

signal emotion_changed(emotion: Emotion)
signal action_finished(action: StringName)
signal gavel_struck

enum Emotion { NEUTRAL, HAPPY, SURPRISED, ANGRY, LAUGHING }
enum Loop { NONE, IDLE, SWAY }

const EMOTIONS: Array[String] = ["neutral", "happy", "surprised", "angry", "laughing"]
const LOOPS: Array[StringName] = [&"RESET", &"idle", &"sway"]
## Разовые действия и эмоция на время каждого (-1 — оставить текущую).
const ACTIONS := {
	&"surprised": Emotion.SURPRISED,
	&"angry": Emotion.ANGRY,
	&"laugh": Emotion.LAUGHING,
	&"gavel_hit": -1,
}

@export var emotion := Emotion.NEUTRAL:
	set(value):
		emotion = value
		if is_node_ready():
			_apply_look(value)
			emotion_changed.emit(value)
@export var loop := Loop.IDLE:
	set(value):
		loop = value
		if is_node_ready() and not Engine.is_editor_hint() and _action.is_empty():
			_start_loop()
@export var auto_blink := true:
	set(value):
		auto_blink = value
		if is_node_ready() and not Engine.is_editor_hint():
			_schedule_blink()
@export var show_block := true:
	set(value):
		show_block = value
		if is_node_ready():
			$Block.visible = value

var _action: StringName = &""

@onready var _anim: AnimationPlayer = $Anim
@onready var _blinker: AnimationPlayer = $Blinker
@onready var _blink_timer: Timer = $BlinkTimer
@onready var _head: Node2D = $Rig/Torso/Head


func _ready() -> void:
	$Block.visible = show_block
	_apply_look(emotion)
	if Engine.is_editor_hint():
		return
	_anim.animation_finished.connect(_on_animation_finished)
	_blink_timer.timeout.connect(_on_blink_timeout)
	_start_loop()
	_schedule_blink()


## Разовая анимация. Новое действие прерывает предыдущее.
func play_action(action: StringName) -> bool:
	if not ACTIONS.has(action):
		push_warning("Неизвестное действие гуся: %s" % action)
		return false
	_reset_pose()
	_action = action
	var look: int = ACTIONS[action]
	_apply_look(emotion if look < 0 else look as Emotion)
	_anim.play(action)
	return true


func blink() -> void:
	# Прищуренные глаза уже закрыты.
	if $Rig/Torso/Head/Pupils.visible:
		_blinker.play(&"blink")


func current_action() -> StringName:
	return _action


func _apply_look(value: Emotion) -> void:
	var data := load("res://assets/goose/emotions/%s.tres" % EMOTIONS[value]) as GooseEmotion
	_blinker.stop()
	_head.get_node("Lids").visible = false
	_head.get_node("Eyes").texture = data.eyes
	var pupils: Sprite2D = _head.get_node("Pupils")
	pupils.visible = data.pupils != null
	if data.pupils:
		pupils.texture = data.pupils
	_head.get_node("Brows").texture = data.brows
	_head.get_node("Beak").texture = data.beak
	_head.get_node("Cheeks").visible = data.show_cheeks
	_head.get_node("Tears").visible = data.show_tears
	_head.get_node("Anger").visible = data.show_anger


func _reset_pose() -> void:
	_anim.stop()
	_anim.play(&"RESET")
	_anim.advance(0)


func _start_loop() -> void:
	_reset_pose()
	if loop != Loop.NONE:
		_anim.play(LOOPS[loop])


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name != _action:
		return
	_action = &""
	_apply_look(emotion)
	_start_loop()
	action_finished.emit(anim_name)


func _schedule_blink() -> void:
	if auto_blink:
		_blink_timer.start(randf_range(1.8, 4.5))
	else:
		_blink_timer.stop()


func _on_blink_timeout() -> void:
	blink()
	_schedule_blink()


## Вызывается дорожкой анимации gavel_hit в момент удара.
func _strike() -> void:
	gavel_struck.emit()
