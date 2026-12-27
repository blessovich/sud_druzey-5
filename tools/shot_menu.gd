extends SceneTree
## xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/shot_menu.gd -- /tmp/menu
## Использует настоящие файлы user://.


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var shots := [["MainMenu", Vector2i(1080, 1920)], ["MainMenu", Vector2i(1080, 2400)],
		["MainMenu", Vector2i(1440, 1920)], ["JudgeSelect", Vector2i(1080, 1920)],
		["Settings", Vector2i(1080, 1920)], ["History", Vector2i(1080, 1920)], ["NewCase", Vector2i(1080, 1920)]]
	for i in shots.size():
		var view := SubViewport.new()
		view.size = shots[i][1]
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var screen: Control = load("res://scenes/screens/%s.tscn" % shots[i][0]).instantiate()
		view.add_child(screen)
		screen.size = view.size
		await create_timer(2.6 if i == 0 else 0.4).timeout
		view.get_texture().get_image().save_png("%s/%d_%s.png" % [out, i, shots[i][0]])
		view.queue_free()
	quit()
