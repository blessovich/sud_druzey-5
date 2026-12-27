extends Control
## Ручная проверка гуся: откройте GoosePreview.tscn и нажмите F6.

@onready var _goose: GooseJudge = $GooseJudge


func _ready() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	add_child(grid)
	grid.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 40)
	grid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for i in GooseJudge.EMOTIONS.size():
		_button(grid, "Лицо: " + GooseJudge.EMOTIONS[i], func() -> void: _goose.emotion = i as GooseJudge.Emotion)
	for action: StringName in GooseJudge.ACTIONS:
		_button(grid, action, _goose.play_action.bind(action))
	_button(grid, "idle", func() -> void: _goose.loop = GooseJudge.Loop.IDLE)
	_button(grid, "sway", func() -> void: _goose.loop = GooseJudge.Loop.SWAY)
	_button(grid, "blink", _goose.blink)


func _button(parent: Node, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 100)
	button.add_theme_font_size_override("font_size", 34)
	button.pressed.connect(action)
	parent.add_child(button)
