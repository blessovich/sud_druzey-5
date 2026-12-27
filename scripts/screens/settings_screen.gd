extends ScreenBase


func _ready() -> void:
	super()
	add_header("НАСТРОЙКИ")
	_audio_block("Музыка", "music")
	_audio_block("Звуковые эффекты", "sfx")
	content.add_child(text_label("Музыка появится в одном из следующих обновлений."))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	add_back_button()


func _audio_block(title: String, prefix: String) -> void:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	panel.add_child(box)
	var toggle := GameButton.create("")
	toggle.name = prefix + "_toggle"
	var refresh := func() -> void:
		toggle.text = "%s: %s" % [title, "ВКЛ" if SettingsManager.get_value("audio", prefix + "_enabled") else "ВЫКЛ"]
	toggle.pressed.connect(func() -> void:
		var key := prefix + "_enabled"
		SettingsManager.set_value("audio", key, not SettingsManager.get_value("audio", key))
		refresh.call())
	refresh.call()
	toggle.add_theme_font_size_override("font_size", 40)
	box.add_child(toggle)
	var slider := HSlider.new()
	slider.name = prefix + "_volume"
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size.y = 90
	slider.value = SettingsManager.get_value("audio", prefix + "_volume")
	slider.value_changed.connect(func(value: float) -> void:
		SettingsManager.set_value("audio", prefix + "_volume", value))
	box.add_child(slider)
	content.add_child(panel)


func go_back() -> void:
	SettingsManager.save_settings()
	super()
