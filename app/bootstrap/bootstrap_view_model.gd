extends RefCounted
class_name BootstrapViewModel

enum State {
	LOADING,
	ERROR,
	READY,
}

var state: State
var progress: float
var status_text: String
var error_message: String
var attempt: int
var client_version: String
var content_version: String


func _init(
	state_value: State = State.LOADING,
	progress_value: float = 0.0,
	status_value: String = "正在校验声音档案…",
	error_value: String = "",
	attempt_value: int = 1
) -> void:
	state = state_value
	progress = clampf(progress_value, 0.0, 100.0)
	status_text = status_value
	error_message = error_value
	attempt = maxi(attempt_value, 1)
	client_version = AppVersionInfo.client_version()
	content_version = AppVersionInfo.content_version()
