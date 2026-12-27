extends ScreenBase
## Запись одного участника: CaseManager.speaker.

var recorder := VoiceRecorder.new()
var _index := 0
var _mic: MicButton
var _timer: Label
var _bar: ProgressBar
var _status: Label
var _saved: VBoxContainer
var _listen: GameButton
var _back: Button


func _ready() -> void:
	super()
	_index = CaseManager.speaker
	add_header("ГОВОРИТ:\n" + CaseManager.names[_index])
	add_child(recorder)
	recorder.started.connect(_refresh)
	recorder.finished.connect(_on_finished)
	recorder.failed.connect(_on_failed)

	_timer = text_label("")
	_timer.name = "Timer"
	_timer.theme_type_variation = &"HeaderLabel"
	content.add_child(_timer)
	_bar = ProgressBar.new()
	_bar.max_value = recorder.max_seconds
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 36
	content.add_child(_bar)

	_mic = MicButton.new()
	_mic.name = "Mic"
	_mic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mic.pressed.connect(_on_mic)
	content.add_child(_mic)

	var panel := PanelContainer.new()
	_status = text_label("")
	_status.name = "Status"
	_status.custom_minimum_size.y = 150
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_status)
	content.add_child(panel)

	_saved = VBoxContainer.new()
	_saved.add_theme_constant_override("separation", 20)
	_saved.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_saved.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(_saved)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_saved.add_child(row)
	_listen = _button(row, "Listen", "СЛУШАТЬ", func() -> void: toggle_playback(_index, _listen))
	_button(row, "Redo", "ЗАНОВО", func() -> void:
		ask("Удалить эту запись и записать заново?", "УДАЛИТЬ", func() -> void:
			CaseManager.delete_recording(_index)
			_refresh()))
	var next := _button(_saved, "Next", "ДАЛЬШЕ", _on_next)
	next.theme_type_variation = &"GoldButton"

	add_back_button()
	_back = content.get_node("Back")
	_refresh()


func _button(parent: Node, id: String, label: String, action: Callable) -> GameButton:
	var button := GameButton.create(label)
	button.name = id
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _on_mic() -> void:
	match recorder.state:
		VoiceRecorder.State.IDLE:
			stop_playback()
			recorder.start()
			_refresh()
		VoiceRecorder.State.RECORDING:
			recorder.stop()
		VoiceRecorder.State.REQUESTING:
			recorder.cancel()
			_refresh()


func _refresh() -> void:
	var recording := recorder.state == VoiceRecorder.State.RECORDING
	var has := CaseManager.has_recording(_index)
	_mic.recording = recording
	_mic.visible = not has
	_saved.visible = has
	_bar.visible = not has
	_back.visible = recorder.state == VoiceRecorder.State.IDLE
	DisplayServer.screen_set_keep_on(recording)
	if recording:
		_status.text = "ИДЁТ ЗАПИСЬ\nНажмите, чтобы остановить"
	elif recorder.state == VoiceRecorder.State.REQUESTING:
		_status.text = "Включаем микрофон…\nЕсли появится запрос, разрешите доступ. Нажмите ещё раз для отмены."
	elif has:
		_timer.text = clock(CaseManager.seconds[_index])
		_status.text = "Запись сохранена на телефоне."
	else:
		_timer.text = "0:00 / " + clock(recorder.max_seconds)
		_bar.value = 0
		_status.text = "Нажмите на микрофон и расскажите свою версию."


func _process(_delta: float) -> void:
	if recorder.state != VoiceRecorder.State.RECORDING:
		return
	var time := recorder.elapsed()
	_timer.text = "%s / %s" % [clock(time), clock(recorder.max_seconds)]
	_bar.value = time
	_mic.level = recorder.level
	# Мигающая красная надпись.
	_status.modulate = Color(1, 0.55, 0.55) if int(time * 2) % 2 == 0 else Color.WHITE


func _on_finished(wav: AudioStreamWAV, length: float) -> void:
	_status.modulate = Color.WHITE
	var error := CaseManager.save_recording(_index, wav, length)
	_refresh()
	if error != OK:
		_status.text = "Не удалось сохранить запись. Проверьте свободное место."


func _on_failed(reason: String) -> void:
	_status.modulate = Color.WHITE
	_refresh()
	_status.text = reason


func _on_next() -> void:
	var other := 1 - _index
	if CaseManager.has_recording(other):
		open_screen("ReviewRecordings")
	else:
		CaseManager.speaker = other
		open_screen("Handoff")


func go_back() -> void:
	match recorder.state:
		VoiceRecorder.State.RECORDING:
			recorder.stop()
		VoiceRecorder.State.REQUESTING:
			recorder.cancel()
			_refresh()
		_:
			open_screen("ReviewRecordings" if CaseManager.has_recording(1 - _index) else "NewCase")


func _notification(what: int) -> void:
	super(what)
	# Звонок или сворачивание: сохраняем то, что уже сказано.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		recorder.stop()


func _exit_tree() -> void:
	DisplayServer.screen_set_keep_on(false)
