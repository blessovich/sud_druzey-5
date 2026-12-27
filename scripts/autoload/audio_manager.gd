extends Node
## Музыка и эффекты. Громкость берётся из SettingsManager.

const SFX_PLAYERS := 8

var _music := AudioStreamPlayer.new()
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music.bus = &"Music"
	add_child(_music)
	for i in SFX_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_sfx.append(player)
	SettingsManager.setting_changed.connect(_on_setting_changed)
	apply_volumes()


## Зацикливание задаётся в настройках импорта самого аудиофайла.
func play_music(stream: AudioStream) -> void:
	if stream == null or (_music.stream == stream and _music.playing):
		return
	_music.stream = stream
	_music.play()


func stop_music() -> void:
	_music.stop()


func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	var player := _sfx[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx.size()
	player.stream = stream
	player.play()


func apply_volumes() -> void:
	_apply_bus(&"Music", "music")
	_apply_bus(&"SFX", "sfx")


func _apply_bus(bus_name: StringName, prefix: String) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_error("Нет аудиошины " + bus_name)
		return
	var volume: float = clampf(SettingsManager.get_value("audio", prefix + "_volume"), 0.0, 1.0)
	var enabled: bool = SettingsManager.get_value("audio", prefix + "_enabled")
	AudioServer.set_bus_volume_db(index, linear_to_db(volume))
	AudioServer.set_bus_mute(index, not enabled or is_zero_approx(volume))


func _on_setting_changed(section: String, _key: String, _value: Variant) -> void:
	if section == "audio":
		apply_volumes()
