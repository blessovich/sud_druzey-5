class_name EngineMicBackend
extends MicBackend
## Встроенный захват Godot (AudioServer). Имена разрешений взяты из исходников 4.8.

const ANDROID_PERMISSION := "android.permission.RECORD_AUDIO"
const IOS_PERMISSION := "appleembedded.permission.AUDIO_RECORD"

var _waiting := ""
# Буфер движка мал (на Mac по умолчанию около 46 мс), поэтому читаем его
# в отдельном потоке, не дожидаясь следующего кадра.
var _thread: Thread
var _keep_awake: AudioStreamPlayer
var _mutex := Mutex.new()
var _frames := PackedVector2Array()
var _running := false
var _polls := 0
var _max_gap := 0
var _max_chunk := 0


func request_permission() -> void:
	var wanted := ""
	if OS.has_feature("android"):
		wanted = ANDROID_PERMISSION
	elif OS.has_feature("ios") and OS.get_version().to_int() >= 17:
		# До iOS 17 движок не умеет спрашивать: система спросит сама при захвате.
		wanted = IOS_PERMISSION
	if wanted.is_empty() or OS.get_granted_permissions().has(wanted):
		permission_resolved.emit.call_deferred(true)
		return
	_waiting = wanted
	var tree := Engine.get_main_loop() as SceneTree
	if not tree.on_request_permissions_result.is_connected(_on_result):
		# Отложенно: iOS отвечает не из главного потока.
		tree.on_request_permissions_result.connect(_on_result, CONNECT_DEFERRED)
	var request := "RECORD_AUDIO" if wanted == ANDROID_PERMISSION else wanted
	if OS.request_permission(request):
		_waiting = ""
		permission_resolved.emit.call_deferred(true)


func _on_result(permission: String, granted: bool) -> void:
	if permission != _waiting:
		return
	_waiting = ""
	# Android сам включает захват после согласия; закрываем и открываем заново.
	AudioServer.set_input_device_active(false)
	permission_resolved.emit(granted)


func open() -> Error:
	_stop_thread()
	AudioServer.set_input_device_active(false)
	_start_keep_awake()
	var error := AudioServer.set_input_device_active(true)
	if error != OK:
		_stop_keep_awake()
		return error
	_frames = PackedVector2Array()
	_polls = 0
	_max_gap = 0
	_max_chunk = 0
	_running = true
	_thread = Thread.new()
	return _thread.start(_capture, Thread.PRIORITY_HIGH)


func read() -> PackedVector2Array:
	_mutex.lock()
	var frames := _frames
	_frames = PackedVector2Array()
	_mutex.unlock()
	return frames


func diagnostics() -> String:
	_mutex.lock()
	var text := "опросов %d, перерыв до %d мс, порция до %d" % [_polls, _max_gap, _max_chunk]
	_mutex.unlock()
	return text


func _capture() -> void:
	var last := Time.get_ticks_msec()
	var running := true
	while running:
		var available := AudioServer.get_input_frames_available()
		var frames := AudioServer.get_input_frames(available) if available > 0 else PackedVector2Array()
		var now := Time.get_ticks_msec()
		_mutex.lock()
		_frames.append_array(frames)
		_polls += 1
		_max_gap = maxi(_max_gap, now - last)
		_max_chunk = maxi(_max_chunk, frames.size())
		running = _running
		_mutex.unlock()
		last = now
		OS.delay_msec(5)


## Godot 4.8 на macOS усыпляет аудиодрайвер через 3 с тишины, а спящий драйвер
## выбрасывает и звук микрофона. Пока идёт запись, играем беззвучную петлю.
func _start_keep_awake() -> void:
	_stop_keep_awake()
	var silence := AudioStreamWAV.new()
	silence.format = AudioStreamWAV.FORMAT_16_BITS
	silence.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050 * 2)
	silence.data = data
	silence.loop_mode = AudioStreamWAV.LOOP_FORWARD
	silence.loop_end = 22050
	_keep_awake = AudioStreamPlayer.new()
	_keep_awake.stream = silence
	(Engine.get_main_loop() as SceneTree).root.add_child(_keep_awake)
	_keep_awake.play()


func _stop_keep_awake() -> void:
	if is_instance_valid(_keep_awake):
		_keep_awake.queue_free()
	_keep_awake = null


func _stop_thread() -> void:
	if _thread == null:
		return
	_mutex.lock()
	_running = false
	_mutex.unlock()
	_thread.wait_to_finish()
	_thread = null


func mix_rate() -> int:
	return int(AudioServer.get_input_mix_rate())


func close() -> void:
	_waiting = ""
	_stop_thread()
	AudioServer.set_input_device_active(false)
	_stop_keep_awake()
