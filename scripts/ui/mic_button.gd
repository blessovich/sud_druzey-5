class_name MicButton
extends Button
## Круглая кнопка-микрофон: пульсирует в покое, при записи реагирует на голос.

var recording := false
var level := 0.0
var _time := 0.0
var _shown := 0.0


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	custom_minimum_size = Vector2(0, 460)


func _process(delta: float) -> void:
	_time += delta
	_shown = lerpf(_shown, level if recording else 0.0, minf(delta * 12.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var center := size / 2
	var radius := minf(size.x, size.y) * 0.32
	var pulse := sin(_time * (6.0 if recording else 2.5)) * 0.03
	var accent := Color("ff3b4e") if recording else Color("ffb524")
	for ring: int in [2, 1]:
		var extra := radius * (0.14 * ring + _shown * 0.22 * ring + pulse)
		draw_circle(center, radius + extra, Color(accent, 0.22 / ring + 0.08), true, -1.0, true)
	radius *= 1.0 + pulse - (0.05 if button_pressed else 0.0)
	draw_circle(center + Vector2(0, 14), radius, Color("2a0d55"), true, -1.0, true)
	draw_circle(center, radius, accent, true, -1.0, true)
	draw_circle(center, radius, Color("2b1736"), false, 8.0, true)
	var u := radius / 100.0
	if recording:  # Квадрат «стоп».
		draw_rect(Rect2(center - Vector2(34, 34) * u, Vector2(68, 68) * u), Color.WHITE)
		return
	var ink := Color("2b1736")
	draw_line(center + Vector2(0, -38) * u, center + Vector2(0, 2) * u, ink, 46 * u)
	draw_circle(center + Vector2(0, -38) * u, 23 * u, ink, true, -1.0, true)
	draw_circle(center + Vector2(0, 2) * u, 23 * u, ink, true, -1.0, true)
	draw_arc(center + Vector2(0, 2) * u, 40 * u, 0.0, PI, 32, ink, 10 * u, true)
	draw_line(center + Vector2(0, 42) * u, center + Vector2(0, 62) * u, ink, 10 * u)
	draw_line(center + Vector2(-28, 62) * u, center + Vector2(28, 62) * u, ink, 10 * u)
