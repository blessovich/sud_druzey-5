extends MicBackend
## Источник звука для тестов.

var mode := "voice"  # voice, silence, nothing, denied, pending, broken
var chunk := 4410
var is_open := false


func request_permission() -> void:
	if mode != "pending":
		permission_resolved.emit.call_deferred(mode != "denied")


func open() -> Error:
	is_open = mode != "broken"
	return OK if is_open else FAILED


func read() -> PackedVector2Array:
	var frames := PackedVector2Array()
	if mode == "nothing" or not is_open:
		return frames
	frames.resize(chunk)
	var amplitude := 0.0 if mode == "silence" else 0.3
	for i in chunk:
		frames[i] = Vector2.ONE * amplitude * sin(i * 0.06)
	return frames


func close() -> void:
	is_open = false
