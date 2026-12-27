extends ScreenBase

var _cards: VBoxContainer
var _status: Label
var _confirm: GameButton


func _ready() -> void:
	super()
	add_header("ПРОВЕРЬТЕ ЗАПИСИ")
	_cards = VBoxContainer.new()
	_cards.add_theme_constant_override("separation", 24)
	content.add_child(_cards)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var panel := PanelContainer.new()
	_status = text_label("")
	_status.name = "Status"
	panel.add_child(_status)
	content.add_child(panel)
	_confirm = GameButton.create("ПОДТВЕРДИТЬ", &"GoldButton", 170)
	_confirm.name = "Confirm"
	_confirm.pressed.connect(func() -> void:
		ask("Обе стороны согласны? После подтверждения записи будут готовы к отправке судье.", "ДА, ГОТОВО", func() -> void:
			CaseManager.confirm()
			_refresh()))
	content.add_child(_confirm)
	var menu := GameButton.create("В МЕНЮ")
	menu.name = "Menu"
	menu.pressed.connect(go_back)
	content.add_child(menu)
	_refresh()


func _refresh() -> void:
	stop_playback()
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	for i in 2:
		_add_card(i)
	_confirm.visible = not CaseManager.confirmed
	_confirm.disabled = not CaseManager.is_complete()
	_confirm.modulate.a = 1.0 if CaseManager.is_complete() else 0.45
	if CaseManager.confirmed:
		_status.text = "Записи подтверждены и лежат на телефоне. Отправка судье появится на следующем этапе."
	elif CaseManager.is_complete():
		_status.text = "Пока ничего никуда не отправлено."
	else:
		_status.text = "Нужны обе записи."


func _add_card(index: int) -> void:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	_cards.add_child(panel)
	var has := CaseManager.has_recording(index)
	box.add_child(text_label("%s: %s" % [CaseManager.names[index], clock(CaseManager.seconds[index]) if has else "нет записи"]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	if not has:
		_button(row, "Record%d" % index, "ЗАПИСАТЬ", _record.bind(index))
		return
	var listen := _button(row, "Listen%d" % index, "СЛУШАТЬ", Callable())
	listen.pressed.connect(toggle_playback.bind(index, listen))
	_button(row, "Redo%d" % index, "ЗАНОВО", func() -> void:
		ask("Удалить запись и записать заново?", "ЗАПИСАТЬ ЗАНОВО", func() -> void:
			CaseManager.delete_recording(index)
			_record(index)))
	_button(row, "Delete%d" % index, "УДАЛИТЬ", func() -> void:
		ask("Удалить запись: %s?" % CaseManager.names[index], "УДАЛИТЬ", func() -> void:
			CaseManager.delete_recording(index)
			_refresh()))


func _button(parent: Node, id: String, label: String, action: Callable) -> GameButton:
	var button := GameButton.create(label, &"", 120)
	button.name = id
	button.add_theme_font_size_override("font_size", 36)
	if action.is_valid():
		button.pressed.connect(action)
	parent.add_child(button)
	return button


func _record(index: int) -> void:
	CaseManager.speaker = index
	open_screen("Recording")
