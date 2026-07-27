extends RefCounted
class_name BootstrapController

signal view_model_changed(view_model: BootstrapViewModel)
signal bootstrap_completed

var loader: MockBootstrapLoader
var current_view_model := BootstrapViewModel.new()
var is_running: bool = false


func _init(loader_value: MockBootstrapLoader) -> void:
	loader = loader_value
	loader.progress_changed.connect(_on_progress_changed)


func start() -> void:
	if is_running:
		return
	is_running = true
	current_view_model = BootstrapViewModel.new(
		BootstrapViewModel.State.LOADING,
		0.0,
		"正在校验声音档案…",
		"",
		loader.attempt_count + 1
	)
	view_model_changed.emit(current_view_model)

	var result: Dictionary = await loader.load_async()
	is_running = false
	if bool(result.get("ok", false)):
		current_view_model = BootstrapViewModel.new(
			BootstrapViewModel.State.READY,
			100.0,
			"准备完成，正在进入风铃镇…",
			"",
			loader.attempt_count
		)
		view_model_changed.emit(current_view_model)
		bootstrap_completed.emit()
		return

	current_view_model = BootstrapViewModel.new(
		BootstrapViewModel.State.ERROR,
		current_view_model.progress,
		"启动校验中断",
		str(result.get("message", "启动失败，请重新尝试。")),
		loader.attempt_count
	)
	view_model_changed.emit(current_view_model)


func retry() -> void:
	if current_view_model.state != BootstrapViewModel.State.ERROR:
		return
	start()


func _on_progress_changed(value: float, status_text: String) -> void:
	if not is_running:
		return
	current_view_model = BootstrapViewModel.new(
		BootstrapViewModel.State.LOADING,
		value,
		status_text,
		"",
		loader.attempt_count
	)
	view_model_changed.emit(current_view_model)
