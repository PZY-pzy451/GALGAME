extends Control

const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")

var failures: Array[String] = []
var app: Control


func _ready() -> void:
	app = APP_SCENE.instantiate()
	app.set_meta("bootstrap_mock_failures", 1)
	app.set_meta("bootstrap_mock_step_delay", 0.06)
	add_child(app)

	if not await _wait_for(
		func() -> bool:
			return (
				app.bootstrap_view != null
				and app.bootstrap_controller != null
				and app.bootstrap_view.progress_bar.value > 0.0
			),
		"Bootstrap 显示加载进度"
	):
		return _finish()

	_check_loading_state()
	if not await _wait_for(
		func() -> bool:
			return (
				app.bootstrap_controller.current_view_model.state
				== BootstrapViewModel.State.ERROR
			),
		"Mock 失败进入错误态"
	):
		return _finish()

	await get_tree().process_frame
	await get_tree().process_frame
	_check_error_state()

	SceneRouter.back()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(app.current_route == &"bootstrap", "启动失败时返回操作不得绕过重试")

	var retry: V6Button = app.bootstrap_view.retry_button()
	await _click_control(retry, "BootstrapRetryButton")
	_expect(
		app.bootstrap_controller.is_running,
		"点击重试后 Controller 没有重新进入加载"
	)
	_expect(
		app.bootstrap_view.input_lock.visible,
		"重试加载期间没有启用输入锁"
	)

	if not await _wait_for(
		func() -> bool:
			return app.current_route == &"main_menu" and not app.transition_running,
		"重试成功进入 MainMenu",
		4000
	):
		return _finish()

	_check_success_state()
	_finish()


func _check_loading_state() -> void:
	var view: BootstrapView = app.bootstrap_view
	_expect(
		view.current_view_model.state == BootstrapViewModel.State.LOADING,
		"加载中 ViewModel 状态错误"
	)
	_expect(view.progress_bar.value > 0.0, "加载进度没有变化")
	_expect(not view.status_label.text.is_empty(), "加载状态缺少真实文本")
	_expect(view.input_lock.visible, "异步加载期间必须锁定输入")
	_expect(
		view.version_label.text == AppVersionInfo.version_text(),
		"Bootstrap 版本显示与项目设置不一致"
	)
	_expect(
		AppVersionInfo.client_version() == "6.0.0"
		and AppVersionInfo.content_version() == "6.0.0",
		"客户端或内容版本没有更新到 6.0.0"
	)


func _check_error_state() -> void:
	var view: BootstrapView = app.bootstrap_view
	var retry := view.retry_button()
	_expect(app.current_route == &"bootstrap", "Mock 失败后错误地离开 Bootstrap")
	_expect(not view.input_lock.visible, "错误态必须解除输入锁以允许重试")
	_expect(view.error_state.visible, "Mock 失败后没有显示错误组件")
	_expect(retry != null and retry.visible, "错误态缺少重试按钮")
	if retry != null:
		_expect(
			retry.custom_minimum_size.x >= DesignTokens.TOUCH_MINIMUM.x
			and retry.custom_minimum_size.y >= DesignTokens.TOUCH_MINIMUM.y,
			"重试按钮触控区小于 64×64"
		)
	_expect(
		get_viewport().gui_get_focus_owner() == retry,
		"错误态没有把焦点交给重试按钮"
	)
	var detail := view.error_state.find_child("StateDetail", true, false) as Label
	_expect(
		detail != null and detail.text.contains("重新尝试"),
		"错误态没有提供可恢复说明"
	)
	_expect(app.bootstrap_loader.attempt_count == 1, "首次 Mock 失败的尝试次数错误")


func _check_success_state() -> void:
	_expect(app.bootstrap_loader.attempt_count == 2, "重试成功前应恰好执行两次加载")
	_expect(
		app.bootstrap_controller.current_view_model.state
		== BootstrapViewModel.State.READY,
		"成功后 Controller 没有进入 READY"
	)
	_expect(app.current_screen.name == "MainMenuScreen", "成功后没有实例化 MainMenuScreen")
	var version := app.current_screen.find_child(
		"MainMenuVersionLabel",
		true,
		false
	) as Label
	_expect(
		version != null and version.text == AppVersionInfo.footer_text(),
		"MainMenu 没有沿用统一版本来源"
	)


func _click_control(control: Control, label: String) -> void:
	if control == null:
		failures.append("找不到可点击控件：%s" % label)
		return
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != control and (hovered == null or not control.is_ancestor_of(hovered)):
		failures.append(
			"鼠标未命中 %s；实际悬停：%s"
			% [label, hovered.name if hovered != null else "<none>"]
		)
		return
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.pressed = true
	pressed.position = center
	pressed.global_position = center
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.pressed = false
	released.position = center
	released.global_position = center
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _wait_for(
	predicate: Callable,
	label: String,
	timeout_ms: int = 2000
) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	failures.append("等待超时：%s" % label)
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C03_BOOTSTRAP_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
