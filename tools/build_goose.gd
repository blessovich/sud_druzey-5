extends SceneTree
## Собирает ресурсы эмоций и GooseJudge.tscn. Перезаписывает ручные правки сцены!
## godot --headless --path . --import && godot --headless --path . -s tools/build_goose.gd

const PARTS := "res://assets/goose/parts/"
const ORIGIN := Vector2(400, 940)

var goose: Node2D


func _init() -> void:
	_emotions()
	goose = Node2D.new()
	goose.name = "GooseJudge"
	goose.set_script(load("res://scripts/characters/GooseJudge.gd"))
	_scene()
	_animations()
	var packed := PackedScene.new()
	var error := packed.pack(goose)
	if error == OK:
		error = ResourceSaver.save(packed, "res://scenes/characters/GooseJudge.tscn")
	print("GooseJudge.tscn: ", error_string(error))
	goose.free()
	quit(error)


func _tex(part: String) -> Texture2D:
	return load(PARTS + part + ".svg")


func _emotions() -> void:
	# имя: глаза, зрачки, брови, клюв, щёки, слёзы, злость
	var table := {
		"neutral": ["eyes_open", "pupils", "brows_neutral", "beak_closed", true, false, false],
		"happy": ["eyes_happy", "", "brows_raised", "beak_closed", true, false, false],
		"surprised": ["eyes_wide", "pupils_small", "brows_raised", "beak_surprised", false, false, false],
		"angry": ["eyes_open", "pupils_small", "brows_angry", "beak_angry", false, false, true],
		"laughing": ["eyes_happy", "", "brows_raised", "beak_laugh", true, true, false],
	}
	for id: String in table:
		var row: Array = table[id]
		var res: Resource = load("res://scripts/characters/goose_emotion.gd").new()
		res.eyes = _tex(row[0])
		res.pupils = _tex(row[1]) if row[1] != "" else null
		res.brows = _tex(row[2])
		res.beak = _tex(row[3])
		res.show_cheeks = row[4]
		res.show_tears = row[5]
		res.show_anger = row[6]
		ResourceSaver.save(res, "res://assets/goose/emotions/%s.tres" % id)


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = goose
	return node


## Узел с точкой вращения, заданной в координатах холста.
func _pivot(parent: Node, node_name: String, at: Vector2) -> Node2D:
	var node := Node2D.new()
	node.position = at - _canvas_pos(parent)
	node.set_meta("canvas", at)
	_add(parent, node, node_name)
	return node


func _canvas_pos(node: Node) -> Vector2:
	return node.get_meta("canvas", ORIGIN)


func _sprite(parent: Node, node_name: String, part: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = _tex(part)
	# Левый верхний угол берём из viewBox самой детали.
	var svg := FileAccess.get_file_as_string(PARTS + part + ".svg")
	var box := svg.get_slice('viewBox="', 1).get_slice('"', 0).split_floats(" ")
	sprite.offset = Vector2(box[0], box[1]) - _canvas_pos(parent)
	_add(parent, sprite, node_name)
	return sprite


func _scene() -> void:
	_sprite(goose, "Shadow", "shadow")
	_sprite(goose, "Block", "block")
	_sprite(goose, "Feet", "feet")
	var rig := _pivot(goose, "Rig", Vector2(400, 900))
	var torso := _pivot(rig, "Torso", Vector2(400, 890))
	_sprite(torso, "Body", "body")
	_sprite(_pivot(torso, "WingLeft", Vector2(265, 610)), "Sleeve", "wing_left")
	var head := _pivot(torso, "Head", Vector2(400, 530))
	for pair: Array in [["Base", "head"], ["Cheeks", "cheeks"], ["Eyes", "eyes_open"],
			["Pupils", "pupils"], ["Lids", "lids"], ["Brows", "brows_neutral"],
			["Beak", "beak_closed"], ["Tears", "tears"], ["Anger", "anger"]]:
		_sprite(head, pair[0], pair[1])
	for hidden: String in ["Lids", "Tears", "Anger"]:
		head.get_node(hidden).visible = false
	_sprite(_pivot(head, "Hat", Vector2(400, 200)), "Cap", "hat")
	_sprite(torso, "Collar", "collar")
	var wing := _pivot(torso, "WingRight", Vector2(535, 610))
	_sprite(wing, "Sleeve", "wing_right")
	# Молоток поверх крыла: в SVG есть перо, обхватывающее рукоять.
	_sprite(_pivot(wing, "Gavel", Vector2(650, 765)), "Hammer", "gavel")
	_sprite(goose, "Exclaim", "exclaim").visible = false
	_sprite(goose, "Impact", "impact").visible = false
	# Удар рисуется позади подставки и бойка.
	goose.move_child(goose.get_node("Impact"), 1)

	var timer := Timer.new()
	timer.one_shot = true
	_add(goose, timer, "BlinkTimer")


## tracks: {"путь:свойство": [[время, значение], ...]}
func _anim(length: float, tracks: Dictionary, looped := false) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	for path: String in tracks:
		var i := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(i, path)
		if path.ends_with(":visible"):
			anim.value_track_set_update_mode(i, Animation.UPDATE_DISCRETE)
		else:
			anim.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC if looped else Animation.INTERPOLATION_LINEAR)
		for key: Array in tracks[path]:
			anim.track_insert_key(i, key[0], key[1])
	return anim


func _player(node_name: String, anims: Dictionary) -> void:
	var player := AnimationPlayer.new()
	var library := AnimationLibrary.new()
	for id: String in anims:
		library.add_animation(id, anims[id])
	player.add_animation_library("", library)
	_add(goose, player, node_name)


func _animations() -> void:
	const RIG := "Rig"
	const TORSO := "Rig/Torso"
	const HEAD := "Rig/Torso/Head"
	const HAT := "Rig/Torso/Head/Hat"
	const PUPILS := "Rig/Torso/Head/Pupils"
	const LEFT := "Rig/Torso/WingLeft"
	const RIGHT := "Rig/Torso/WingRight"
	const GAVEL := "Rig/Torso/WingRight/Gavel"
	var rig: Vector2 = goose.get_node(RIG).position
	var head: Vector2 = goose.get_node(HEAD).position
	var hat: Vector2 = goose.get_node(HAT).position
	var one := Vector2.ONE

	var reset := {}
	for entry: String in [RIG + ":position", RIG + ":rotation_degrees", TORSO + ":scale",
			HEAD + ":position", HEAD + ":rotation_degrees", HAT + ":position",
			HAT + ":rotation_degrees", PUPILS + ":position", LEFT + ":rotation_degrees",
			RIGHT + ":rotation_degrees", GAVEL + ":rotation_degrees", "Exclaim:visible", "Impact:visible"]:
		var parts := entry.split(":")
		reset[entry] = [[0.0, goose.get_node(parts[0]).get(parts[1])]]

	var idle := _anim(3.2, {
		TORSO + ":scale": [[0.0, one], [1.6, Vector2(1.015, 1.025)]],
		HEAD + ":position": [[0.0, head], [1.6, head + Vector2(0, -8)]],
		PUPILS + ":position": [[0.0, Vector2.ZERO], [1.2, Vector2.ZERO], [1.4, Vector2(10, 0)],
			[2.2, Vector2(10, 0)], [2.4, Vector2.ZERO]],
		LEFT + ":rotation_degrees": [[0.0, 0.0], [1.6, 3.0]],
	}, true)
	var sway := _anim(2.0, {
		RIG + ":rotation_degrees": [[0.0, 0.0], [0.5, 4.0], [1.0, 0.0], [1.5, -4.0]],
		HEAD + ":rotation_degrees": [[0.0, 0.0], [0.5, -6.0], [1.0, 0.0], [1.5, 6.0]],
		HAT + ":rotation_degrees": [[0.0, 0.0], [0.6, 3.0], [1.1, 0.0], [1.6, -3.0]],
	}, true)
	var surprised := _anim(1.4, {
		RIG + ":position": [[0.0, rig], [0.1, rig + Vector2(0, 8)], [0.3, rig + Vector2(0, -60)],
			[0.55, rig], [1.4, rig]],
		TORSO + ":scale": [[0.0, one], [0.1, Vector2(1.08, 0.9)], [0.3, Vector2(0.94, 1.08)],
			[0.55, Vector2(1.06, 0.95)], [0.75, one]],
		HAT + ":position": [[0.0, hat], [0.3, hat + Vector2(0, -55)], [0.7, hat]],
		LEFT + ":rotation_degrees": [[0.0, 0.0], [0.3, 45.0], [1.1, 40.0], [1.4, 0.0]],
		RIGHT + ":rotation_degrees": [[0.0, 0.0], [0.3, -30.0], [1.1, -25.0], [1.4, 0.0]],
		"Exclaim:visible": [[0.0, false], [0.2, true], [1.2, false]],
	})
	var shake := []
	for i in 23:
		var t := i * 0.05
		shake.append([t, rig + Vector2(0 if i in [0, 22] else (9 if i % 2 else -9), 0)])
	shake.append([1.6, rig])
	var angry := _anim(1.6, {
		RIG + ":position": shake,
		TORSO + ":scale": [[0.0, one], [0.25, Vector2(1.08, 1.02)], [1.3, Vector2(1.08, 1.02)], [1.6, one]],
		HEAD + ":position": [[0.0, head], [0.25, head + Vector2(0, 18)], [1.3, head + Vector2(0, 18)], [1.6, head]],
		LEFT + ":rotation_degrees": [[0.0, 0.0], [0.25, 30.0], [0.5, 14.0], [0.75, 30.0], [1.0, 14.0], [1.6, 0.0]],
		RIGHT + ":rotation_degrees": [[0.0, 0.0], [0.25, -22.0], [1.3, -18.0], [1.6, 0.0]],
	})
	var bounce := [[0.0, rig]]
	var squash := [[0.0, one]]
	var tilt := [[0.0, 0.0]]
	var flap := [[0.0, 0.0]]
	for i in 6:
		var t := 0.15 + i * 0.25
		bounce.append_array([[t, rig + Vector2(0, -22)], [t + 0.12, rig]])
		squash.append_array([[t, Vector2(0.97, 1.04)], [t + 0.12, Vector2(1.04, 0.95)]])
		tilt.append([t, -9.0 if i % 2 else 7.0])
		flap.append_array([[t, 28.0], [t + 0.12, 8.0]])
	for track: Array in [bounce, squash, tilt, flap]:
		track.append([1.8, track[0][1]])
	var laugh := _anim(1.8, {
		RIG + ":position": bounce, TORSO + ":scale": squash,
		HEAD + ":rotation_degrees": tilt, LEFT + ":rotation_degrees": flap,
	})
	var gavel := _anim(1.2, {
		RIGHT + ":rotation_degrees": [[0.0, 0.0], [0.35, -35.0], [0.45, -35.0], [0.55, 8.0],
			[0.8, 8.0], [1.2, 0.0]],
		GAVEL + ":rotation_degrees": [[0.0, 0.0], [0.35, -20.0], [0.45, -20.0], [0.55, 66.0],
			[0.8, 66.0], [1.2, 0.0]],
		HEAD + ":rotation_degrees": [[0.0, 0.0], [0.35, -5.0], [0.55, 6.0], [1.2, 0.0]],
		RIG + ":position": [[0.0, rig], [0.55, rig], [0.6, rig + Vector2(0, 10)], [0.7, rig]],
		"Impact:visible": [[0.0, false], [0.55, true], [0.8, false]],
	})
	var call_track := gavel.add_track(Animation.TYPE_METHOD)
	gavel.track_set_path(call_track, ".")
	gavel.track_insert_key(call_track, 0.55, {"method": &"_strike", "args": []})

	_player("Anim", {"RESET": _anim(0.001, reset), "idle": idle, "sway": sway,
		"surprised": surprised, "angry": angry, "laugh": laugh, "gavel_hit": gavel})
	var lids := HEAD + "/Lids:visible"
	_player("Blinker", {"blink": _anim(0.16, {lids: [[0.0, true], [0.13, false]]})})
