class_name GooseSlot
extends Control
## Вписывает гуся в отведённое место; нижний край слота — пол.

var goose: GooseJudge
var _stage := Node2D.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_stage)
	goose = preload("res://scenes/characters/GooseJudge.tscn").instantiate()
	_stage.add_child(goose)
	apply_judge()
	resized.connect(_layout)
	_layout()


func apply_judge() -> void:
	var judge := GameManager.current_judge()
	goose.emotion = GooseJudge.EMOTIONS.find(judge.emotion) as GooseJudge.Emotion
	goose.loop = GooseJudge.Loop.SWAY if judge.loop == "sway" else GooseJudge.Loop.IDLE


func _layout() -> void:
	var factor := minf(minf(size.x / 900.0, size.y / 880.0), 1.15)
	_stage.scale = Vector2.ONE * factor
	_stage.position = Vector2(size.x / 2 - 40 * factor, size.y - 25 * factor)
