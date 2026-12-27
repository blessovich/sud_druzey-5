class_name MicBackend
extends RefCounted
## Контракт источника звука. Нативный плагин Android/iOS, если понадобится,
## подключается наследником этого класса через VoiceRecorder.backend_factory.

signal permission_resolved(granted: bool)


## Отвечает сигналом permission_resolved, сразу или после диалога системы.
func request_permission() -> void:
	permission_resolved.emit.call_deferred(true)


func open() -> Error:
	return ERR_UNAVAILABLE


## Все накопившиеся стереокадры.
func read() -> PackedVector2Array:
	return PackedVector2Array()


func mix_rate() -> int:
	return 44100


func close() -> void:
	pass


## Технические подробности для сообщения о сбое.
func diagnostics() -> String:
	return ""
