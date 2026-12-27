extends SceneTree
## xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/shot_recording.gd -- /tmp/rec_shots

var out: String
var view: SubViewport


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await create_timer(1.0).timeout
	var cases := root.get_node("CaseManager")
	cases.folder = "user://shot_case"
	cases.clear()
	cases.start_case("Аня", "Боря")
	load("res://scripts/audio/voice_recorder.gd").backend_factory = func() -> RefCounted:
		return load("res://tests/fake_mic.gd").new()
	view = SubViewport.new()
	view.size = Vector2i(1080, 1920)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var screen := _open("Recording")
	await _save("1_idle")
	screen.recorder.start()
	await create_timer(2.6).timeout
	await _save("2_recording")
	screen.recorder.stop()
	await _save("3_saved")
	cases.speaker = 1
	_open("Handoff")
	await _save("4_handoff")
	var wav: AudioStreamWAV = cases.load_recording(0)
	cases.save_recording(1, wav, 75.0)
	screen = _open("ReviewRecordings")
	await _save("5_review")
	screen.ask("Обе стороны согласны? После подтверждения записи будут готовы к отправке судье.", "ДА, ГОТОВО", func() -> void: pass)
	await _save("6_confirm")
	cases.clear()
	quit()


func _open(screen_name: String) -> Control:
	for child in view.get_children():
		view.remove_child(child)
		child.queue_free()
	var screen: Control = load("res://scenes/screens/%s.tscn" % screen_name).instantiate()
	view.add_child(screen)
	screen.size = view.size
	return screen


func _save(id: String) -> void:
	await create_timer(0.3).timeout
	view.get_texture().get_image().save_png("%s/%s.png" % [out, id])
