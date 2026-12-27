extends ScreenBase


func _ready() -> void:
	super()
	add_header("ИСТОРИЯ")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 24)
	scroll.add_child(list)
	content.add_child(scroll)
	var items := GameManager.load_history()
	if items.is_empty():
		_card(list, "Пока не было ни одного дела.")
	for item: Dictionary in items:
		_card(list, "%s\n%s\n%s" % [item.get("date", ""), item.get("title", ""), item.get("verdict", "")])
	add_back_button()


func _card(list: Node, text: String) -> void:
	var panel := PanelContainer.new()
	panel.add_child(text_label(text))
	list.add_child(panel)
