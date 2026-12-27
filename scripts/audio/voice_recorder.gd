class_name VoiceRecorder
extends Node
## Пишет голос в моно 16 бит с половинной частотой и отсеивает пустые записи.

signal started
signal finished(recording: AudioStreamWAV, seconds: float)
signal failed(reason: String)

enum State { IDLE, REQUESTING, RECORDING }

const MAX_SECONDS := 120.0
const MIN_SECONDS := 2.0
const MIN_LOUD_SECONDS := 1.0
const LOUD_RMS := 0.012  ## Порог речи; подобрать на реальных телефонах.
const NO_DATA_TIMEOUT := 3.0

## Подмена источника звука для тестов и нативных плагинов.
static var backend_factory := func() -> MicBackend: return EngineMicBackend.new()

var max_seconds := MAX_SECONDS
var state := State.IDLE
var level := 0.0

var _backend: MicBackend
var _data := PackedByteArray()
var _rate := 0
## Микрофон открыт, но звук ещё не пошёл: снаружи это всё ещё REQUESTING.
var _opening := false
var _started_ms := 0
var _pair_sum := 0.0
var _pair_count := 0
var _window_energy := 0.0
var _window_count := 0
var _loud_windows := 0


func _ready() -> void:
	_backend = backend_factory.call()
	_backend.permission_resolved.connect(_on_permission)


func start() -> void:
	if state != State.IDLE:
		return
	state = State.REQUESTING
	_backend.request_permission()


func elapsed() -> float:
	if state != State.RECORDING:
		return 0.0
	return minf((Time.get_ticks_msec() - _started_ms) / 1000.0, max_seconds)


## Прервать без сохранения.
func cancel() -> void:
	if state == State.RECORDING or _opening:
		_backend.close()
	_opening = false
	state = State.IDLE
	level = 0.0
	_data = PackedByteArray()


func stop() -> void:
	if state != State.RECORDING:
		return
	_pull(_backend.read())
	var wall := (Time.get_ticks_msec() - _started_ms) / 1000.0
	var input_rate := _backend.mix_rate()
	var details := _backend.diagnostics()
	_backend.close()
	state = State.IDLE
	level = 0.0
	var seconds := _data.size() / 2.0 / _rate
	if wall >= MIN_SECONDS and seconds < minf(wall, max_seconds) * 0.7:
		# Прошло много времени, а звука мало: это сбой захвата, а не игрок.
		var report := "Сбой микрофона: за %.1f с получено %.1f с звука (%d Гц, %s)." % [wall, seconds, input_rate, OS.get_name()]
		push_warning(report + " " + details)
		print(report + " " + details)
		report += "\n" + details
		failed.emit(report)
	elif seconds < MIN_SECONDS:
		failed.emit("Слишком короткая запись. Говорите хотя бы %d секунды." % int(MIN_SECONDS))
	elif _loud_windows < int(MIN_LOUD_SECONDS * 10):
		failed.emit("Почти ничего не слышно. Говорите громче и ближе к телефону.")
	else:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = _rate
		wav.data = _data
		finished.emit(wav, seconds)
	_data = PackedByteArray()


func _on_permission(granted: bool) -> void:
	if state != State.REQUESTING or _opening:
		return
	if not granted:
		state = State.IDLE
		failed.emit("Нет доступа к микрофону. Разрешите его в настройках телефона.")
		return
	if _backend.open() != OK:
		state = State.IDLE
		_backend.close()
		failed.emit("Не удалось включить микрофон.")
		return
	_rate = _backend.mix_rate() / 2
	_data = PackedByteArray()
	_pair_sum = 0.0
	_pair_count = 0
	_window_energy = 0.0
	_window_count = 0
	_loud_windows = 0
	_opening = true
	_started_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if _opening:
		_wait_for_sound()
		return
	if state != State.RECORDING:
		return
	_pull(_backend.read())
	var time := elapsed()
	if time >= max_seconds or _data.size() >= int(max_seconds * _rate) * 2 \
:
		stop()


## Запись начинается с первого звука, иначе теряются первые слова.
func _wait_for_sound() -> void:
	var frames := _backend.read()
	if not frames.is_empty():
		_opening = false
		_started_ms = Time.get_ticks_msec()
		state = State.RECORDING
		_pull(frames)
		started.emit()
	elif Time.get_ticks_msec() - _started_ms >= NO_DATA_TIMEOUT * 1000:
		cancel()
		failed.emit("Микрофон не даёт звук. Проверьте разрешение и не занят ли он другим приложением.")


func _pull(frames: PackedVector2Array) -> void:
	if frames.is_empty():
		return
	var limit := int(max_seconds * _rate) * 2
	var offset := _data.size()
	_data.resize(offset + (frames.size() + _pair_count) / 2 * 2)
	var window := _rate / 10
	var peak := 0.0
	for frame in frames:
		_pair_sum += (frame.x + frame.y) * 0.5
		_pair_count += 1
		if _pair_count < 2:
			continue
		var sample := clampf(_pair_sum * 0.5, -1.0, 1.0)
		_pair_sum = 0.0
		_pair_count = 0
		_data.encode_s16(offset, int(sample * 32767.0))
		offset += 2
		peak = maxf(peak, absf(sample))
		_window_energy += sample * sample
		_window_count += 1
		if _window_count >= window:
			if sqrt(_window_energy / _window_count) >= LOUD_RMS:
				_loud_windows += 1
			_window_energy = 0.0
			_window_count = 0
	if _data.size() > limit:
		_data.resize(limit)
	level = clampf(peak * 2.5, 0.0, 1.0)


func _exit_tree() -> void:
	cancel()
