extends MarginContainer
## Отступы от вырезов и системных панелей на телефоне.

@export var base_margin := 48


func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	_update_margins()


func _update_margins() -> void:
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if window.x > 0 and window.y > 0:
			var ratio := get_viewport_rect().size / window
			left = maxf(safe.position.x, 0) * ratio.x
			top = maxf(safe.position.y, 0) * ratio.y
			right = maxf(window.x - safe.end.x, 0) * ratio.x
			bottom = maxf(window.y - safe.end.y, 0) * ratio.y
	add_theme_constant_override("margin_left", base_margin + int(left))
	add_theme_constant_override("margin_top", base_margin + int(top))
	add_theme_constant_override("margin_right", base_margin + int(right))
	add_theme_constant_override("margin_bottom", base_margin + int(bottom))
