extends ScreenBase

var _slot: GooseSlot
var _about: Label
var _buttons: Dictionary = {}


func _ready() -> void:
	super()
	add_header("ВЫБРАТЬ СУДЬЮ")
	_slot = GooseSlot.new()
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_slot)
	var panel := PanelContainer.new()
	_about = text_label("")
	_about.custom_minimum_size.y = 120
	panel.add_child(_about)
	content.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 16)
	content.add_child(grid)
	for judge: Dictionary in GameManager.judges:
		var button := GameButton.create(judge.name)
		button.name = judge.id
		button.pressed.connect(_select.bind(judge.id))
		grid.add_child(button)
		_buttons[judge.id] = button
	add_back_button()
	_refresh()


func _select(id: String) -> void:
	if GameManager.select_judge(id):
		_slot.apply_judge()
		_refresh()


func _refresh() -> void:
	var current := GameManager.current_judge()
	_about.text = current.about
	for id: String in _buttons:
		_buttons[id].theme_type_variation = &"GoldButton" if id == current.id else &""
		_buttons[id].add_theme_font_size_override("font_size", 44)
