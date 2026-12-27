extends ScreenBase
## Первый шаг суда: кто с кем спорит.

var _first: LineEdit
var _second: LineEdit
var _status: Label


func _ready() -> void:
	super()
	add_header("КТО СПОРИТ?")
	_first = _field("First", "Имя первого", 0)
	_second = _field("Second", "Имя второго", 1)
	var panel := PanelContainer.new()
	_status = text_label("Назовите обе стороны конфликта.")
	panel.add_child(_status)
	content.add_child(panel)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var save := GameButton.create("К ЗАПИСИ", &"GoldButton", 180)
	save.name = "Save"
	save.add_theme_font_size_override("font_size", 52)
	save.pressed.connect(_on_save)
	content.add_child(save)
	add_back_button()


func _field(id: String, hint: String, index: int) -> LineEdit:
	var field := LineEdit.new()
	field.name = id
	field.placeholder_text = hint
	field.max_length = 20
	field.custom_minimum_size.y = 140
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.text = CaseManager.names[index]
	content.add_child(field)
	return field


func _on_save() -> void:
	var first := _first.text.strip_edges()
	var second := _second.text.strip_edges()
	if first.is_empty() or second.is_empty():
		_status.text = "Нужны оба имени."
	elif first.to_lower() == second.to_lower():
		_status.text = "Имена должны различаться."
	elif CaseManager.has_any() and (CaseManager.names[0] != first or CaseManager.names[1] != second):
		ask("Имена изменились. Старые записи будут удалены.", "НАЧАТЬ ЗАНОВО", _proceed.bind(first, second))
	else:
		_proceed(first, second)


func _proceed(first: String, second: String) -> void:
	CaseManager.start_case(first, second)
	if CaseManager.is_complete():
		open_screen("ReviewRecordings")
	elif CaseManager.speaker == 1:
		open_screen("Handoff")
	else:
		open_screen("Recording")
