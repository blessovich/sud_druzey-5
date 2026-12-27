extends ScreenBase


func _ready() -> void:
	super()
	var next := CaseManager.names[CaseManager.speaker]
	add_header("ПЕРЕДАЙТЕ ТЕЛЕФОН")
	var slot := GooseSlot.new()
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(slot)
	var panel := PanelContainer.new()
	panel.add_child(text_label("Теперь очередь: %s.\nЧужую запись слушать пока не надо!" % next))
	content.add_child(panel)
	var ready_button := GameButton.create("Я ГОТОВ", &"GoldButton", 180)
	ready_button.name = "Ready"
	ready_button.pressed.connect(open_screen.bind("Recording"))
	content.add_child(ready_button)
	add_back_button()


func go_back() -> void:
	CaseManager.speaker = 1 - CaseManager.speaker
	open_screen("Recording")
