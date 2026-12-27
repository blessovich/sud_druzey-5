class_name GameButton
extends Button
## Объёмная кнопка со звуком и отскоком.

@export var sound: AudioStream = preload("res://assets/audio/click.wav")

var _tween: Tween


func _ready() -> void:
	button_down.connect(_bounce.bind(0.93, 0.08))
	button_up.connect(_bounce.bind(1.0, 0.35))
	pressed.connect(func() -> void: AudioManager.play_sfx(sound))
	resized.connect(func() -> void: pivot_offset = size / 2)
	pivot_offset = size / 2


func _bounce(target: float, time: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * target, time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func create(label: String, variation := &"", height := 140) -> GameButton:
	var button := GameButton.new()
	button.text = label
	button.theme_type_variation = variation
	button.custom_minimum_size.y = height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button
