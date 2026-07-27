extends Node

signal voice_state_changed(is_playing: bool, audio_key: StringName, slow: bool)

var _timer: Timer
var _active_key: StringName = &""


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_finished)
	add_child(_timer)


func play_voice(audio_key: StringName, slow: bool = false) -> bool:
	if not _timer.is_stopped():
		return false
	_active_key = audio_key
	voice_state_changed.emit(true, audio_key, slow)
	_timer.start(1.25 if slow else 0.82)
	return true


func stop_voice() -> void:
	_timer.stop()
	_on_finished()


func _on_finished() -> void:
	if _active_key == &"":
		return
	var completed := _active_key
	_active_key = &""
	voice_state_changed.emit(false, completed, false)
