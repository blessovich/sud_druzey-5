extends ScreenBase
## Главное меню.

const SCREENS := "res://scenes/screens/"

# Появление гуся играется один раз за запуск.
static var _intro_done := false

var buttons: Dictionary = {}
var _busy := false
var _goose_slot: GooseSlot
var _trials: Label
var _notice: Label


func _ready() -> void:
	super()
	var top := PanelContainer.new()
	top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_trials = Label.new()
	top.add_child(_trials)
	content.add_child(top)

	var title := Label.new()
	title.name = "Title"
	title.text = "СУД\nДРУЗЕЙ"
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("line_spacing", -34)
	content.add_child(title)
	content.add_theme_constant_override("separation", 16)

	_goose_slot = GooseSlot.new()
	_goose_slot.name = "GooseSlot"
	_goose_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_goose_slot)
	_goose_slot.gui_input.connect(_on_goose_input)

	_notice = text_label("")
	_notice.name = "Notice"
	_notice.visible = false
	content.add_child(_notice)

	_add_button(content, "start", "НАЧАТЬ СУД", &"GoldButton", 170)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	content.add_child(row)
	_add_button(row, "history", "ИСТОРИЯ", &"", 126)
	_add_button(row, "settings", "НАСТРОЙКИ", &"", 126)
	_add_button(content, "judge", "ВЫБРАТЬ СУДЬЮ", &"", 126)
	buttons.start.sound = preload("res://assets/audio/start.wav")

	GameManager.trials_changed.connect(_show_trials)
	_show_trials(GameManager.trials_left())
	_goose_slot.goose.gavel_struck.connect(func() -> void: AudioManager.play_sfx(preload("res://assets/audio/gavel.wav")))
	if not _intro_done:
		_intro_done = true
		_play_intro()


func _add_button(parent: Node, id: String, label: String, variation := &"", height := 140) -> void:
	var button := GameButton.create(label, variation, height)
	button.name = id
	button.pressed.connect(_on_pressed.bind(id))
	parent.add_child(button)
	buttons[id] = button


func _show_trials(left: int) -> void:
	_trials.text = "Бесплатные суды сегодня: %d из %d" % [left, GameManager.DAILY_TRIALS]


func _play_intro() -> void:
	_busy = true
	var goose := _goose_slot.goose
	goose.position.y = -1800
	for button: Button in buttons.values():
		button.modulate.a = 0.0
		button.disabled = true
	var tween := create_tween()
	tween.tween_property(goose, "position:y", 0.0, 0.8).set_delay(0.2) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(goose.play_action.bind(&"gavel_hit"))
	for button: Button in buttons.values():
		tween.tween_callback(_reveal.bind(button))
		tween.tween_interval(0.12)
	tween.tween_callback(func() -> void: _busy = false)


func _reveal(button: Button) -> void:
	button.disabled = false
	button.pivot_offset = button.size / 2
	button.scale = Vector2.ONE * 0.6
	var tween := button.create_tween().set_parallel()
	tween.tween_property(button, "modulate:a", 1.0, 0.25)
	tween.tween_property(button, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_goose_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
			and not _busy and _goose_slot.goose.current_action().is_empty():
		AudioManager.play_sfx(preload("res://assets/audio/honk.wav"))
		_goose_slot.goose.play_action([&"surprised", &"laugh", &"angry"].pick_random())


func _on_pressed(id: String) -> void:
	if _busy:
		return
	var goose := _goose_slot.goose
	if id == "start" and GameManager.trials_left() <= 0:
		_notice.text = "На сегодня суды закончились. Приходите завтра!"
		_notice.visible = true
		goose.play_action(&"surprised")
		return
	_busy = true
	var actions := {"start": &"gavel_hit", "history": &"surprised", "settings": &"surprised", "judge": &"laugh"}
	var screens := {"start": "NewCase", "history": "History", "settings": "Settings", "judge": "JudgeSelect"}
	goose.play_action(actions[id])
	# Даём увидеть реакцию гуся, затем переходим.
	await get_tree().create_timer(0.8 if id == "start" else 0.45).timeout
	if not await SceneManager.change_scene(SCREENS + screens[id] + ".tscn"):
		_busy = false


func go_back() -> void:
	SettingsManager.save_settings()
	get_tree().quit()
