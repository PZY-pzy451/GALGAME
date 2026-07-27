extends RefCounted
class_name MockBootstrapLoader

signal progress_changed(value: float, status_text: String)

const LOAD_STEPS: Array[Dictionary] = [
	{"progress": 12.0, "status": "正在校验声音档案…"},
	{"progress": 36.0, "status": "正在读取本地旅途记录…"},
	{"progress": 64.0, "status": "正在连接异世界回声…"},
	{"progress": 84.0, "status": "正在准备旅途…"},
]

var attempt_count: int = 0
var _tree: SceneTree
var _step_delay_seconds: float
var _failures_remaining: int = 0


func _init(tree: SceneTree, step_delay_seconds: float = 0.06) -> void:
	_tree = tree
	_step_delay_seconds = maxf(step_delay_seconds, 0.001)


func fail_next_attempts(count: int) -> void:
	_failures_remaining = maxi(count, 0)


func load_async() -> Dictionary:
	attempt_count += 1
	for step: Dictionary in LOAD_STEPS:
		progress_changed.emit(
			float(step.get("progress", 0.0)),
			str(step.get("status", "正在准备旅途…"))
		)
		await _tree.create_timer(_step_delay_seconds).timeout

	if _failures_remaining > 0:
		_failures_remaining -= 1
		return {
			"ok": false,
			"code": &"MOCK_BOOTSTRAP_FAILURE",
			"message": "启动校验没有完成。请检查本地资源后重新尝试。",
		}

	progress_changed.emit(100.0, "准备完成，正在进入风铃镇…")
	await _tree.create_timer(_step_delay_seconds).timeout
	return {
		"ok": true,
		"code": &"OK",
		"message": "",
	}
