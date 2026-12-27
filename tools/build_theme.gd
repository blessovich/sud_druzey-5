extends SceneTree
## godot --headless --path . -s tools/build_theme.gd


func _init() -> void:
	var theme := Theme.new()
	theme.default_font = _font(700)
	theme.default_font_size = 44
	_button(theme, "Button", "purple", Color.WHITE, Color("2a0d55"), 46)
	theme.add_type("GoldButton")
	theme.set_type_variation("GoldButton", "Button")
	_button(theme, "GoldButton", "gold", Color("4a1d05"), Color("fff0a8"), 64)
	_label(theme, "TitleLabel", 136, Color("ffd34d"), 30)
	_label(theme, "HeaderLabel", 76, Color("ffd34d"), 18)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("2a1250ee")
	panel.border_color = Color("f2ae32")
	panel.set_border_width_all(5)
	panel.set_corner_radius_all(40)
	panel.set_content_margin_all(28)
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 12
	theme.set_stylebox("panel", "PanelContainer", panel)
	var field := panel.duplicate() as StyleBoxFlat
	field.bg_color = Color("150827")
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	var track := StyleBoxFlat.new()
	track.bg_color = Color("150827")
	track.set_corner_radius_all(16)
	track.content_margin_top = 16
	track.content_margin_bottom = 16
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color("ffb524")
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(state, "HSlider", load("res://assets/ui/knob.svg"))
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", fill)
	var error := ResourceSaver.save(theme, "res://assets/ui/theme.tres")
	print("theme.tres: ", error_string(error))
	quit(error)


func _font(weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/rubik-cyrillic-%d-normal.woff2" % weight)
	font.fallbacks = [load("res://assets/fonts/rubik-latin-%d-normal.woff2" % weight)]
	return font


func _box(name: String) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/ui/%s.svg" % name)
	box.set_texture_margin(SIDE_LEFT, 56)
	box.set_texture_margin(SIDE_RIGHT, 56)
	box.set_texture_margin(SIDE_TOP, 56)
	box.set_texture_margin(SIDE_BOTTOM, 70)
	box.set_content_margin_all(24)
	box.content_margin_bottom = 40
	return box


func _button(theme: Theme, type: String, skin: String, color: Color, outline: Color, size: int) -> void:
	for state: String in ["normal", "hover", "disabled"]:
		theme.set_stylebox(state, type, _box(skin))
	theme.set_stylebox("pressed", type, _box(skin + "_pressed"))
	theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, type, color)
	theme.set_color("font_outline_color", type, outline)
	theme.set_constant("outline_size", type, 8)
	theme.set_font("font", type, _font(900))
	theme.set_font_size("font_size", type, size)


func _label(theme: Theme, type: String, size: int, color: Color, outline: int) -> void:
	theme.add_type(type)
	theme.set_type_variation(type, "Label")
	theme.set_font("font", type, _font(900))
	theme.set_font_size("font_size", type, size)
	theme.set_color("font_color", type, color)
	theme.set_color("font_outline_color", type, Color("2b0b4f"))
	theme.set_constant("outline_size", type, outline)
	theme.set_color("font_shadow_color", type, Color(0, 0, 0, 0.45))
	theme.set_constant("shadow_offset_y", type, 12)
	theme.set_constant("shadow_outline_size", type, outline)
