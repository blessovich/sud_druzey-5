extends SceneTree
## Проверка настоящего захвата (нужны звуковой вход и сигнал на нём):
## godot --headless --audio-driver PulseAudio --path . -s tools/check_real_mic.gd


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var recorder: Node = load("res://scripts/audio/voice_recorder.gd").new()
	root.add_child(recorder)
	await create_timer(1.0).timeout  # Первый кадр после запуска искажает таймеры.
	var results: Array = []
	recorder.finished.connect(func(wav: AudioStreamWAV, seconds: float) -> void: results.append([wav, seconds]))
	recorder.failed.connect(func(reason: String) -> void: results.append([null, reason]))
	for take in 2:
		recorder.start()
		await recorder.started
		var begin := Time.get_ticks_msec()
		await create_timer(3.0).timeout
		print("Прошло %d мс" % (Time.get_ticks_msec() - begin))
		recorder.stop()
		var result: Array = results.back()
		if result[0] == null:
			print("Запись %d отклонена: %s" % [take + 1, result[1]])
		else:
			var data: PackedByteArray = result[0].data
			var peak := 0
			for i in range(0, data.size(), 2):
				peak = maxi(peak, absi(data.decode_s16(i)))
			print("Запись %d: %.2f с, %d Гц, пик %d из 32767" % [take + 1, result[1], result[0].mix_rate, peak])
		await create_timer(0.5).timeout
	quit()
