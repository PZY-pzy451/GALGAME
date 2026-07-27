extends Control

const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")

var failures: Array[String] = []
var rejected_reasons: Array[StringName] = []
var transition_states: Array[bool] = []
var committed_routes: Array[StringName] = []
var app: Control


func _ready() -> void:
	SceneRouter.navigation_rejected.connect(
		_on_navigation_rejected
	)
	SceneRouter.transition_state_changed.connect(
		_on_transition_state_changed
	)
	SceneRouter.route_changed.connect(_on_route_changed)

	app = APP_SCENE.instantiate()
	app.set_meta("bootstrap_mock_step_delay", 0.001)
	add_child(app)

	if not await _wait_route(
		&"main_menu",
		"启动进入主菜单"
	):
		return _finish()
	_check_initial_state()
	await _check_payload_duplicate_and_input_lock()
	await _check_back_stack_and_payload_restore()
	await _check_replace_compacts_history()
	await _check_root_back_and_invalid_routes()
	_check_final_state()
	_finish()


func _check_initial_state() -> void:
	_expect(
		SceneRouter.current_route() == &"main_menu",
		"Bootstrap 完成后 SceneRouter 当前路由错误"
	)
	_expect(
		SceneRouter.current_payload().is_empty(),
		"MainMenu 初始 Payload 应为空"
	)
	_expect(
		SceneRouter.history_size() == 0,
		"Bootstrap 替换到 MainMenu 时不应写入返回栈"
	)
	_expect(
		not SceneRouter.is_busy(),
		"Bootstrap 完成后 SceneRouter 仍处于忙碌状态"
	)


func _check_payload_duplicate_and_input_lock() -> void:
	var settings := app.current_screen.find_child(
		"SettingsButton",
		true,
		false
	) as Control
	_expect(settings != null, "MainMenu 缺少输入锁探针按钮")
	if settings == null:
		return
	settings.grab_focus()

	var home_payload := {
		"source": "c06",
		"nested": {
			"marker": "kept",
		},
	}
	_expect(
		SceneRouter.go(&"home", home_payload),
		"合法 Home 请求被拒绝"
	)
	home_payload["source"] = "mutated"
	var nested: Dictionary = home_payload["nested"]
	nested["marker"] = "mutated"

	_expect(
		not SceneRouter.go(&"chapter"),
		"切换中错误地接受了第二个导航请求"
	)
	_expect(
		rejected_reasons.back() == SceneRouter.REASON_BUSY,
		"重复切换没有以 busy 原因拒绝"
	)
	await get_tree().process_frame
	_expect(
		app.transition_running
		and SceneRouter.is_transitioning(),
		"合法导航没有进入过渡事务"
	)
	_expect(
		SceneRouter.current_route() == &"main_menu",
		"过渡完成前错误地提交了目标路由"
	)
	_expect(
		app.overlay.is_global_locked()
		and app.overlay.is_transition_active()
		and app.overlay.transition_rect.visible,
		"场景过渡期间没有同时启用淡入层和全局输入锁"
	)

	await _click_point(settings.get_global_rect().get_center())
	await _press_accept()
	_expect(
		not app.overlay.is_modal_open(),
		"场景过渡期间底层设置按钮仍收到输入"
	)

	if not await _wait_route(&"home", "Payload 导航进入首页"):
		return
	var committed := SceneRouter.current_payload()
	var committed_nested: Dictionary = committed.get("nested", {})
	_expect(
		str(committed.get("source", "")) == "c06"
		and str(committed_nested.get("marker", "")) == "kept",
		"SceneRouter 没有深拷贝导航 Payload"
	)
	var screen_payload: Dictionary = app.current_screen.get_meta(
		"route_payload",
		{}
	)
	var screen_nested: Dictionary = screen_payload.get(
		"nested",
		{}
	)
	_expect(
		str(screen_payload.get("source", "")) == "c06"
		and str(screen_nested.get("marker", "")) == "kept",
		"目标场景收到的 Payload 被调用方后续修改"
	)
	_expect(
		SceneRouter.history_routes() == [&"main_menu"],
		"MainMenu → Home 没有生成正确返回栈"
	)


func _check_back_stack_and_payload_restore() -> void:
	var vocabulary_payload := {
		"filter": "recent",
		"nested": {
			"row": 2,
		},
	}
	_expect(
		SceneRouter.go(&"vocabulary", vocabulary_payload),
		"Home → Vocabulary 请求被拒绝"
	)
	_expect(
		not SceneRouter.back(),
		"前进切换中错误地接受了返回请求"
	)
	if not await _wait_route(
		&"vocabulary",
		"进入单词书"
	):
		return
	_expect(
		SceneRouter.history_routes()
		== [&"main_menu", &"home"],
		"两级前进后的返回栈顺序错误"
	)

	var history_copy := SceneRouter.history_entries()
	var copied_home_payload: Dictionary = history_copy[1].get(
		"payload",
		{}
	)
	copied_home_payload["source"] = "external-change"
	var fresh_history := SceneRouter.history_entries()
	var fresh_home_payload: Dictionary = fresh_history[1].get(
		"payload",
		{}
	)
	_expect(
		str(fresh_home_payload.get("source", "")) == "c06",
		"返回栈查询泄漏了可变 Payload 引用"
	)

	_expect(SceneRouter.back(), "Vocabulary 返回请求被拒绝")
	_expect(
		not SceneRouter.back(),
		"返回切换中错误地接受了重复返回"
	)
	_expect(
		rejected_reasons.back() == SceneRouter.REASON_BUSY,
		"重复返回没有以 busy 原因拒绝"
	)
	if not await _wait_route(
		&"home",
		"返回首页并恢复 Payload"
	):
		return
	var restored := SceneRouter.current_payload()
	var restored_nested: Dictionary = restored.get("nested", {})
	_expect(
		str(restored.get("source", "")) == "c06"
		and str(restored_nested.get("marker", "")) == "kept",
		"返回导航没有恢复 Home 的原始 Payload"
	)
	_expect(
		SceneRouter.history_routes() == [&"main_menu"],
		"返回 Home 后没有只弹出一层历史"
	)

	_expect(SceneRouter.back(), "Home 返回 MainMenu 被拒绝")
	await _wait_route(&"main_menu", "首页返回主菜单")
	_expect(
		SceneRouter.history_size() == 0,
		"返回根页面后历史栈没有清空"
	)


func _check_replace_compacts_history() -> void:
	_expect(
		SceneRouter.go(&"home", {"checkpoint": "home"}),
		"构造替换栈时无法进入 Home"
	)
	if not await _wait_route(&"home", "替换用例进入首页"):
		return
	_expect(
		SceneRouter.go(&"chapter", {"chapter": 1}),
		"构造替换栈时无法进入 Chapter"
	)
	if not await _wait_route(
		&"chapter",
		"替换用例进入章节"
	):
		return
	_expect(
		SceneRouter.go(&"narrative", {"node": "wind-bell"}),
		"构造替换栈时无法进入 Narrative"
	)
	if not await _wait_route(
		&"narrative",
		"替换用例进入剧情"
	):
		return
	_expect(
		SceneRouter.history_routes()
		== [&"main_menu", &"home", &"chapter"],
		"替换前历史栈构造错误"
	)

	_expect(
		SceneRouter.go(
			&"home",
			{"checkpoint": "replaced"},
			true
		),
		"替换到历史中的 Home 被拒绝"
	)
	if not await _wait_route(
		&"home",
		"替换并压缩返回栈"
	):
		return
	_expect(
		SceneRouter.history_routes() == [&"main_menu"],
		"替换到已有路由后没有移除循环历史"
	)
	_expect(
		str(
			SceneRouter.current_payload().get(
				"checkpoint",
				""
			)
		) == "replaced",
		"替换导航没有提交新 Payload"
	)
	_expect(
		SceneRouter.back(),
		"替换后的 Home 无法返回 MainMenu"
	)
	await _wait_route(
		&"main_menu",
		"替换后返回主菜单"
	)


func _check_root_back_and_invalid_routes() -> void:
	_expect(
		not SceneRouter.go(&"main_menu"),
		"SceneRouter 接受了当前路由的重复切换"
	)
	_expect(
		rejected_reasons.back()
		== SceneRouter.REASON_DUPLICATE,
		"当前路由重复切换的拒绝原因错误"
	)
	_expect(
		not SceneRouter.go(&"missing-route"),
		"SceneRouter 接受了未注册路由"
	)
	_expect(
		rejected_reasons.back()
		== SceneRouter.REASON_UNKNOWN_ROUTE,
		"未注册路由的拒绝原因错误"
	)

	_expect(
		SceneRouter.back(),
		"根页面返回请求没有交给 AppRoot 处理"
	)
	await _wait_for(
		func() -> bool:
			return app.overlay.is_modal_open(),
		"根页面返回提示"
	)
	_expect(
		not SceneRouter.is_busy(),
		"根页面返回被模态处理后仍残留待处理请求"
	)
	app.overlay.close_modal()
	await get_tree().process_frame


func _check_final_state() -> void:
	_expect(
		transition_states.count(true)
		== transition_states.count(false),
		"过渡开始与结束 Signal 数量不平衡"
	)
	_expect(
		not transition_states.is_empty()
		and true in transition_states
		and false in transition_states,
		"没有发布完整过渡状态"
	)
	_expect(
		committed_routes.back() == &"main_menu",
		"最终提交路由不是 MainMenu"
	)
	_expect(
		not SceneRouter.is_busy()
		and not app.transition_running
		and not app.overlay.is_global_locked()
		and not app.overlay.is_transition_active(),
		"用例结束后仍残留路由或输入锁"
	)


func _click_point(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.pressed = true
	pressed.position = point
	pressed.global_position = point
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.pressed = false
	released.position = point
	released.global_position = point
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _press_accept() -> void:
	var pressed := InputEventAction.new()
	pressed.action = &"ui_accept"
	pressed.pressed = true
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventAction.new()
	released.action = &"ui_accept"
	released.pressed = false
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _wait_route(
	route: StringName,
	label: String,
	timeout_ms: int = 4000
) -> bool:
	return await _wait_for(
		func() -> bool:
			return (
				app.current_route == route
				and SceneRouter.current_route() == route
				and not app.transition_running
				and not SceneRouter.is_busy()
			),
		label,
		timeout_ms
	)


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


func _on_navigation_rejected(
	_route: StringName,
	reason: StringName
) -> void:
	rejected_reasons.append(reason)


func _on_transition_state_changed(
	active: bool,
	_from_route: StringName,
	_to_route: StringName
) -> void:
	transition_states.append(active)


func _on_route_changed(
	route: StringName,
	_payload: Dictionary
) -> void:
	committed_routes.append(route)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C06_SCENE_ROUTER_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
