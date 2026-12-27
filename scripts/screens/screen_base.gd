class_name ScreenBase
extends Control
## Общий каркас экрана: фон, безопасная зона, заголовок, кнопка «назад».

var content: VBoxContainer
var dialog: Control
var _player := AudioStreamPlayer.new()
var _play_button: Button
var _play_label := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := TextureRect.new()
	background.texture = preload("res://assets/images/courtroom.svg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe := MarginContainer.new()
	safe.name = "SafeArea"
	safe.set_script(preload("res://scripts/ui/safe_area.gd"))
	add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content = VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 24)
	safe.add_child(content)
	add_child(_player)
	_player.finished.connect(stop_playback)


func add_header(title: String) -> void:
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"HeaderLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(label)


func add_back_button() -> void:
	var button := GameButton.create("НАЗАД")
	button.name = "Back"
	button.sound = preload("res://assets/audio/back.wav")
	button.pressed.connect(go_back)
	content.add_child(button)


func text_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Окно подтверждения поверх экрана.
func ask(text: String, yes_label: String, on_yes: Callable) -> void:
	close_dialog()
	stop_playback()
	dialog = ColorRect.new()
	dialog.name = "Dialog"
	dialog.color = Color(0.04, 0.01, 0.09, 0.85)
	add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	dialog.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE, Control.PRESET_MODE_MINSIZE)
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = 60
	panel.offset_right = -60
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	panel.add_child(box)
	box.add_child(text_label(text))
	var yes := GameButton.create(yes_label, &"GoldButton")
	yes.name = "Yes"
	yes.add_theme_font_size_override("font_size", 48)
	yes.pressed.connect(func() -> void:
		close_dialog()
		on_yes.call())
	box.add_child(yes)
	var no := GameButton.create("ОТМЕНА")
	no.name = "No"
	no.pressed.connect(close_dialog)
	box.add_child(no)


func close_dialog() -> void:
	if dialog:
		dialog.name = "Closing"
		dialog.queue_free()
		dialog = null


## Кнопка «слушать» работает и как «стоп».
func toggle_playback(index: int, button: Button) -> void:
	var same := _play_button == button
	stop_playback()
	if same:
		return
	var stream := CaseManager.load_recording(index)
	if stream == null:
		return
	_play_button = button
	_play_label = button.text
	button.text = "СТОП"
	_player.stream = stream
	_player.play()


func stop_playback() -> void:
	_player.stop()
	if is_instance_valid(_play_button):
		_play_button.text = _play_label
	_play_button = null


func go_back() -> void:
	GameManager.go_to_main()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if dialog:
			close_dialog()
		else:
			go_back()


static func clock(value: float) -> String:
	return "%d:%02d" % [int(value) / 60, int(value) % 60]


func open_screen(screen: String) -> void:
	stop_playback()
	SceneManager.change_scene("res://scenes/screens/%s.tscn" % screen)
