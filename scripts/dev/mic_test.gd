extends Control
## Диагностика микрофона: откройте scenes/dev/MicTest.tscn и запустите текущую сцену.
## Сравнивает прямое чтение (как в игре) и способ из официального примера Godot.

const SECONDS := 8

var _label := Label.new()


func _ready() -> void:
	add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 34)
	_run()


func _log(text: String) -> void:
	print(text)
	_label.text += text + "\n"


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	_log("ГОВОРИТЕ НЕПРЕРЫВНО около 20 секунд")
	_log("%s %s, вход %d Гц, выход %d Гц, задержка %s мс" % [OS.get_name(), OS.get_version(),
		AudioServer.get_input_mix_rate(), AudioServer.get_mix_rate(),
		ProjectSettings.get_setting_with_override("audio/driver/output_latency")])
	_log("Микрофон: " + AudioServer.input_device)
	await _direct()
	await get_tree().create_timer(1.0).timeout
	await _bus()
	_log("ГОТОВО. Пришлите снимок этого текста.")


## А: AudioServer.get_input_frames. Считаем, сколько кадров пришло.
func _direct() -> void:
	AudioServer.set_input_device_active(false)
	var error := AudioServer.set_input_device_active(true)
	_log("А (прямой), запуск: %s. сек: %% кадров / пик" % error_string(error))
	var rate := AudioServer.get_input_mix_rate()
	var line := ""
	for second in SECONDS:
		var count := 0
		var peak := 0.0
		var begin := Time.get_ticks_msec()
		while Time.get_ticks_msec() - begin < 1000:
			await get_tree().process_frame
			var available := AudioServer.get_input_frames_available()
			if available > 0:
				for frame in AudioServer.get_input_frames(available):
					count += 1
					peak = maxf(peak, absf(frame.x))
		var spent := (Time.get_ticks_msec() - begin) / 1000.0
		line += "%d: %d%%/%.2f  " % [second + 1, roundi(count / (rate * spent) * 100), peak]
	AudioServer.set_input_device_active(false)
	_log(line)


## Б: AudioStreamMicrophone на шине. Считаем долю непустых кадров.
func _bus() -> void:
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "MicTest")
	AudioServer.set_bus_volume_db(bus, -80.0)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 0.5
	AudioServer.add_bus_effect(bus, capture)
	var player := AudioStreamPlayer.new()
	player.stream = AudioStreamMicrophone.new()
	player.bus = &"MicTest"
	add_child(player)
	player.play()
	_log("Б (через шину). сек: % звука / пик")
	var line := ""
	for second in SECONDS:
		var count := 0
		var filled := 0
		var peak := 0.0
		var begin := Time.get_ticks_msec()
		while Time.get_ticks_msec() - begin < 1000:
			await get_tree().process_frame
			for frame in capture.get_buffer(capture.get_frames_available()):
				count += 1
				if frame.x != 0.0:
					filled += 1
				peak = maxf(peak, absf(frame.x))
		line += "%d: %d%%/%.2f  " % [second + 1, roundi(filled * 100.0 / maxi(count, 1)), peak]
	player.stop()
	player.queue_free()
	AudioServer.remove_bus(bus)
	_log(line)
