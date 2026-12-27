extends SceneTree
## Снимки всех состояний: xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/shot_goose.gd -- /tmp/shots

var goose: Node2D
var out: String


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var view := SubViewport.new()
	view.size = Vector2i(940, 1000)
	view.transparent_bg = false
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bg := ColorRect.new()
	bg.color = Color(0.25, 0.14, 0.42)
	bg.size = view.size
	view.add_child(bg)
	goose = load("res://scenes/characters/GooseJudge.tscn").instantiate()
	goose.position = Vector2(420, 960)
	goose.auto_blink = false
	goose.loop = 0
	view.add_child(goose)
	for i in 5:
		goose.emotion = i
		await _save(view, "1_emotion_%d" % i)
	goose.emotion = 0
	goose.blink()
	goose.get_node("Blinker").advance(0.05)
	goose.get_node("Blinker").pause()
	await _save(view, "2_blink")
	goose.emotion = 0
	for shot: Array in [["idle", 1.6], ["sway", 0.5], ["surprised", 0.3], ["angry", 0.55],
			["laugh", 0.4], ["gavel_hit", 0.4], ["gavel_hit", 0.56]]:
		var anim: AnimationPlayer = goose.get_node("Anim")
		if shot[0] in ["idle", "sway"]:
			goose._reset_pose()
			anim.play(shot[0])
		else:
			goose.play_action(shot[0])
		anim.advance(shot[1])
		anim.pause()
		await _save(view, "3_%s_%d" % [shot[0], int(shot[1] * 100)])
	quit()


func _save(view: SubViewport, id: String) -> void:
	for i in 4:
		await process_frame
	view.get_texture().get_image().save_png("%s/%s.png" % [out, id])
