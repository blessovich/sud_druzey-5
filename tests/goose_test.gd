extends Node
## godot --headless --path . res://tests/goose_test.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, title: String) -> void:
	print(("OK   " if condition else "FAIL ") + title)
	if not condition:
		_failures += 1


func _run() -> void:
	var goose: GooseJudge = load("res://scenes/characters/GooseJudge.tscn").instantiate()
	add_child(goose)
	var anim: AnimationPlayer = goose.get_node("Anim")
	var rig: Node2D = goose.get_node("Rig")
	var rest := rig.position

	# Все дорожки должны указывать на существующие узлы и свойства.
	for player: AnimationPlayer in [anim, goose.get_node("Blinker")]:
		for id in player.get_animation_list():
			var a := player.get_animation(id)
			for i in a.get_track_count():
				var path := a.track_get_path(i)
				var node := goose.get_node_or_null(NodePath(path.get_concatenated_names()))
				var ok := node != null and (path.get_subname_count() == 0 or node.get_indexed(NodePath(path.get_concatenated_subnames())) != null)
				if not ok:
					_check(false, "%s: битая дорожка %s" % [id, path])

	for i in GooseJudge.EMOTIONS.size():
		goose.emotion = i as GooseJudge.Emotion
		var data: GooseEmotion = load("res://assets/goose/emotions/%s.tres" % GooseJudge.EMOTIONS[i])
		_check(goose.get_node("Rig/Torso/Head/Beak").texture == data.beak, "эмоция " + GooseJudge.EMOTIONS[i])

	goose.emotion = GooseJudge.Emotion.HAPPY
	goose.blink()
	_check(not goose.get_node("Blinker").is_playing(), "закрытые глаза не моргают")
	goose.emotion = GooseJudge.Emotion.NEUTRAL
	goose.blink()
	await get_tree().create_timer(0.05).timeout
	var lids: Sprite2D = goose.get_node("Rig/Torso/Head/Lids")
	_check(lids.visible, "веки закрылись")
	await get_tree().create_timer(0.3).timeout
	_check(not lids.visible, "веки открылись")

	var strikes := [0]
	goose.gavel_struck.connect(func() -> void: strikes[0] += 1)
	for action: StringName in GooseJudge.ACTIONS:
		_check(goose.play_action(action), "запуск " + action)
		var finished: StringName = await goose.action_finished
		_check(finished == action and goose.current_action().is_empty(), "завершение " + action)
		_check(anim.current_animation == &"idle", "возврат в ожидание после " + action)
	_check(strikes[0] == 1, "сигнал удара молотка один раз")
	_check(not goose.play_action(&"dance"), "неизвестное действие отклонено")

	goose.play_action(&"surprised")
	await get_tree().create_timer(0.3).timeout
	goose.play_action(&"gavel_hit")
	_check(not goose.get_node("Exclaim").visible and rig.position == rest, "прерывание восстанавливает позу")
	await goose.action_finished

	for loop in [GooseJudge.Loop.SWAY, GooseJudge.Loop.IDLE, GooseJudge.Loop.NONE]:
		goose.loop = loop
		await get_tree().create_timer(0.4).timeout
		_check(anim.is_playing() == (loop != GooseJudge.Loop.NONE), "цикл %d" % loop)

	var preview: Node = load("res://scenes/dev/GoosePreview.tscn").instantiate()
	add_child(preview)
	_check(preview.find_children("*", "Button", true, false).size() == 12, "кнопки предпросмотра")

	print("Ошибок: %d" % _failures)
	get_tree().quit(1 if _failures else 0)
