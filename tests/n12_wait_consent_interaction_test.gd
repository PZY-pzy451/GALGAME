extends Control

const WAIT_SCENE := preload(
	"res://features/story/wait_consent_overlay.tscn"
)
const C07_SCENE := preload(
	"res://features/story/scenes/seion/c07.tscn"
)

var failures: Array[String] = []
var interactions: Array[WaitConsentInteractionData] = []
var controller_results: Array[Dictionary] = []
var overlay_results: Array[Dictionary] = []
var overlay: WaitConsentOverlay


func _ready() -> void:
	_check_loader_and_data()
	_check_controller_error_retry()
	_check_controller_breath_wait()
	_check_controller_consent()
	await _check_real_overlay_flow()
	await _check_c07_framework_entry()
	_finish()


func _check_loader_and_data() -> void:
	var loader := WaitConsentInteractionLoader.new()
	var payload := loader.load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N12 等待/同意数据加载失败：%s"
		% [payload.get("errors", [])]
	)
	interactions = _interactions(
		payload.get("interactions", [])
	)
	_expect(interactions.size() == 2, "N12 交互配置数量不是 2")
	var consent := _interaction(
		&"CONSENT-P00-UNFINISHED-NOTE"
	)
	var breath := _interaction(
		&"WAIT-C07-TEN-BREATHS"
	)
	_expect(
		consent != null
		and consent.chapter_id == &"P00"
		and consent.mode == &"CONSENT"
		and consent.decline_is_valid
		and consent.secondary_label
		== "暂时保留未完成的表达",
		"P00 请求许可没有把拒绝配置为有效结果"
	)
	_expect(
		breath != null
		and breath.chapter_id == &"C07"
		and breath.mode == &"BREATH_WAIT"
		and breath.breath_target == 10
		and breath.context_text.contains("不显示倒计时"),
		"C07 没有配置十次呼吸或无倒计时语义"
	)
	for interaction: WaitConsentInteractionData in interactions:
		_expect(
			interaction.validation_errors().is_empty(),
			"%s 未通过数据模型校验"
			% interaction.interaction_id
		)
		_expect(
			WaitConsentController.configuration_errors(
				interaction.to_interaction_dictionary()
			).is_empty(),
			"%s 未通过 Controller 配置校验"
			% interaction.interaction_id
		)
	_check_rejected_documents(loader)


func _check_rejected_documents(
	loader: WaitConsentInteractionLoader
) -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(
			WaitConsentInteractionLoader.DATA_PATH
		)
	)
	_expect(
		parse_error == OK and parser.data is Array,
		"无法读取 N12 异常数据测试基线"
	)
	if parse_error != OK or not parser.data is Array:
		return
	var countdown := (parser.data as Array).duplicate(true)
	(countdown[1] as Dictionary)["countdown_seconds"] = 10
	_expect(
		_errors_contain(
			loader.validate_document(countdown),
			"不得配置倒计时字段"
		),
		"倒计时字段未被 Loader 拒绝"
	)
	var invalid_refusal := (parser.data as Array).duplicate(true)
	(invalid_refusal[0] as Dictionary)["decline_is_valid"] = false
	_expect(
		_errors_contain(
			loader.validate_document(invalid_refusal),
			"拒绝视为有效结果"
		),
		"无效拒绝配置未被 Loader 拒绝"
	)
	var wrong_breath_target := (
		(parser.data as Array).duplicate(true)
	)
	(wrong_breath_target[1] as Dictionary)["breath_target"] = 9
	_expect(
		_errors_contain(
			loader.validate_document(wrong_breath_target),
			"十次完整呼吸"
		),
		"C07 非十次呼吸配置未被 Loader 拒绝"
	)
	var unknown_chapter := (parser.data as Array).duplicate(true)
	(unknown_chapter[0] as Dictionary)["chapter_id"] = "UNKNOWN"
	_expect(
		_errors_contain(
			loader.validate_document(unknown_chapter),
			"引用了未知章节"
		),
		"未知章节引用未被 Loader 拒绝"
	)


func _check_controller_error_retry() -> void:
	var controller := WaitConsentController.new()
	var states: Array[StringName] = []
	controller.view_state_changed.connect(
		func(state: WaitConsentViewState) -> void:
			states.append(state.state)
	)
	var invalid := _config(&"WAIT-C07-TEN-BREATHS")
	invalid["countdown_seconds"] = 10
	_expect(
		not controller.present(invalid)
		and controller.current_view_state.state == &"ERROR"
		and controller.current_view_state.retry_available
		and &"LOADING" in states
		and &"ERROR" in states,
		"非法配置没有经历加载、错误和可重试状态"
	)
	_expect(
		not controller.retry()
		and controller.current_view_state.state == &"ERROR",
		"重试错误配置没有安全停留在 ERROR"
	)
	_expect(
		controller.present(_config(&"WAIT-C07-TEN-BREATHS"))
		and controller.current_view_state.state == &"READY",
		"修正配置后没有恢复 READY"
	)


func _check_controller_breath_wait() -> void:
	var controller := WaitConsentController.new()
	controller.interaction_completed.connect(
		func(result: Dictionary) -> void:
			controller_results.append(result.duplicate(true))
	)
	var config := _config(&"WAIT-C07-TEN-BREATHS")
	_expect(controller.present(config), "Controller 拒绝十次呼吸配置")
	for cycle: int in range(2):
		_expect(
			controller.request_primary()
			and controller.is_input_locked()
			and not controller.request_primary(),
			"呼吸阶段没有输入锁或接受了重复输入"
		)
		controller.tick(float(config["breath_phase_seconds"]))
		_expect(
			controller.current_view_state.state == &"EXHALE"
			and controller.is_input_locked(),
			"呼吸没有进入锁定的呼气阶段"
		)
		controller.tick(float(config["breath_phase_seconds"]))
		_expect(
			controller.current_view_state.state == &"READY"
			and controller.current_view_state.completed_breaths
			== cycle + 1,
			"完整呼吸没有按次记录"
		)
	_expect(
		controller.request_secondary()
		and controller.current_view_state.completed_breaths == 0
		and controller.current_view_state.interruptions == 1,
		"催促没有把等待记录重置为零"
	)
	for cycle: int in range(10):
		_expect(
			controller.request_primary(),
			"第 %d 次呼吸无法开始" % (cycle + 1)
		)
		controller.tick(float(config["breath_phase_seconds"]))
		controller.tick(float(config["breath_phase_seconds"]))
	_expect(
		controller_results.size() == 1
		and controller.current_view_state.completed
		and controller.current_view_state.input_locked
		and not controller.request_primary(),
		"十次呼吸没有唯一完成并锁定输入"
	)
	var result := controller_results[0]
	_expect(
		result.get("outcome", &"") == &"WAITED"
		and int(result.get("completed_breaths", 0)) == 10
		and int(result.get("interruptions", 0)) == 1
		and bool(result.get("valid_completion", false)),
		"十次呼吸结果没有记录完整等待"
	)
	_expect_payload_guardrails(result)


func _check_controller_consent() -> void:
	var controller := WaitConsentController.new()
	var results: Array[Dictionary] = []
	controller.interaction_completed.connect(
		func(result: Dictionary) -> void:
			results.append(result.duplicate(true))
	)
	var config := _config(&"CONSENT-P00-UNFINISHED-NOTE")
	_expect(
		controller.present(config)
		and controller.request_secondary(),
		"拒绝许可没有被接受"
	)
	_expect(
		results.size() == 1
		and results[0].get("outcome", &"") == &"DECLINED"
		and not bool(results[0].get("consent_granted", true))
		and bool(results[0].get("refusal_valid", false))
		and bool(results[0].get("valid_completion", false))
		and controller.current_view_state.result_text.contains(
			"拒绝不会降低永久关系"
		),
		"拒绝没有成为无关系扣减的有效结果"
	)
	_expect_payload_guardrails(results[0])
	_expect(
		not controller.request_primary()
		and results.size() == 1,
		"许可拒绝后仍能重复提交"
	)
	results.clear()
	_expect(
		controller.present(config)
		and controller.request_primary()
		and results.size() == 1
		and results[0].get("outcome", &"") == &"GRANTED"
		and bool(results[0].get("consent_granted", false)),
		"许可同意没有形成有效结果"
	)
	_expect_payload_guardrails(results[0])


func _check_real_overlay_flow() -> void:
	overlay = WAIT_SCENE.instantiate() as WaitConsentOverlay
	overlay.interaction_completed.connect(
		func(result: Dictionary) -> void:
			overlay_results.append(result.duplicate(true))
	)
	add_child(overlay)
	var invalid := _config(&"WAIT-C07-TEN-BREATHS")
	invalid["countdown_seconds"] = 10
	_expect(
		not overlay.present_interaction(invalid),
		"真实 Overlay 没有拒绝倒计时配置"
	)
	await _settle()
	_expect(
		overlay.error_label.visible
		and overlay.retry_button.visible
		and not overlay.primary_button.visible
		and overlay.error_label.text.contains(
			"不得配置倒计时字段"
		),
		"真实 Overlay 没有显示错误和重试入口"
	)
	await _click_control(
		overlay.retry_button,
		"WaitConsentRetryButton"
	)
	_expect(
		overlay.controller.current_view_state.state == &"ERROR"
		and overlay.retry_button.visible,
		"真实鼠标重试错误配置没有安全停留在 ERROR"
	)
	var breath := _config(&"WAIT-C07-TEN-BREATHS")
	breath["breath_phase_seconds"] = 0.05
	_expect(
		overlay.present_interaction(breath),
		"真实 Overlay 拒绝十次呼吸配置"
	)
	await _settle()
	_expect(
		overlay.visible
		and overlay.breath_marker_labels.size() == 10
		and overlay.breath_progress_label.text
		== "已记录 0 次完整呼吸"
		and overlay.find_child("CountdownLabel", true, false)
		== null
		and not overlay.breath_progress_label.text.contains("剩余"),
		"十次呼吸没有真实进度节点或出现倒计时"
	)
	for cycle: int in range(10):
		await _click_control(
			overlay.primary_button,
			"WaitConsentPrimaryButton"
		)
		_expect(
			overlay.input_lock.visible,
			"第 %d 次呼吸期间没有输入锁" % (cycle + 1)
		)
		await _wait_until(
			func() -> bool:
				return (
					overlay.controller.current_view_state.state
					in [&"READY", &"COMPLETED"]
				),
			"第 %d 次呼吸完成" % (cycle + 1),
			1000
		)
	_expect(
		overlay_results.size() == 1
		and overlay.result_label.visible
		and overlay.result_label.text.contains(
			"十次完整呼吸均已记录"
		),
		"真实鼠标没有完成十次呼吸"
	)
	var consent := _config(&"CONSENT-P00-UNFINISHED-NOTE")
	_expect(
		overlay.present_interaction(consent),
		"真实 Overlay 拒绝许可配置"
	)
	await _settle()
	await _click_control(
		overlay.secondary_button,
		"WaitConsentSecondaryButton"
	)
	_expect(
		overlay_results.size() == 2
		and overlay_results[1].get("outcome", &"")
		== &"DECLINED"
		and overlay.result_label.text.contains(
			"拒绝不会降低永久关系"
		)
		and not overlay.primary_button.visible
		and not overlay.secondary_button.visible,
		"真实鼠标拒绝没有作为有效终态显示"
	)
	await _click_control(
		overlay.close_button,
		"WaitConsentCloseButton"
	)
	_expect(not overlay.visible, "关闭等待/同意 Overlay 失败")


func _check_c07_framework_entry() -> void:
	var screen := C07_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(screen)
	await _settle()
	_expect(
		screen.controller.current_view_model.state == &"NORMAL"
		and bool(
			screen.controller.current_view_model.chapter.get(
				"wait_interaction_configured",
				false
			)
		)
		and screen.view.wait_interaction_panel.visible
		and screen.view.wait_interaction_label.text.contains(
			"无倒计时"
		),
		"C07 框架没有发布并渲染等待交互"
	)
	await _click_control(
		screen.view.wait_interaction_button,
		"FrameworkWaitInteractionButton"
	)
	_expect(
		screen.wait_overlay.visible
		and screen.wait_overlay.controller.current_view_state
		.interaction_id == &"WAIT-C07-TEN-BREATHS"
		and screen.wait_overlay.prompt_label.text.contains(
			"十次完整呼吸"
		),
		"C07 真实入口没有打开十次呼吸 Overlay"
	)
	await _click_control(
		screen.wait_overlay.close_button,
		"WaitConsentCloseButton"
	)
	_expect(
		not screen.wait_overlay.visible,
		"C07 等待 Overlay 无法暂时离开"
	)
	screen.queue_free()
	await get_tree().process_frame


func _config(interaction_id: StringName) -> Dictionary:
	var interaction := _interaction(interaction_id)
	return (
		interaction.to_interaction_dictionary()
		if interaction != null
		else {}
	)


func _interaction(
	interaction_id: StringName
) -> WaitConsentInteractionData:
	for interaction: WaitConsentInteractionData in interactions:
		if interaction.interaction_id == interaction_id:
			return interaction
	return null


func _interactions(
	value: Variant
) -> Array[WaitConsentInteractionData]:
	var result: Array[WaitConsentInteractionData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is WaitConsentInteractionData:
				result.append(
					entry as WaitConsentInteractionData
				)
	return result


func _expect_payload_guardrails(payload: Dictionary) -> void:
	_expect(
		not payload.has("score")
		and not payload.has("damage")
		and not payload.has("rank")
		and not payload.has("relationship_delta")
		and not payload.has("permanent_relationship_loss"),
		"等待/同意结果混入评分、伤害、排名或永久关系变化"
	)


func _errors_contain(
	errors: Array[String],
	fragment: String
) -> bool:
	for error: String in errors:
		if error.contains(fragment):
			return true
	return false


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
	if hovered != control and (
		hovered == null or not control.is_ancestor_of(hovered)
	):
		failures.append(
			"鼠标未命中 %s；实际悬停：%s"
			% [
				label,
				hovered.name if hovered != null else "<none>",
			]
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


func _wait_until(
	predicate: Callable,
	label: String,
	timeout_ms: int
) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	failures.append("等待超时：%s" % label)
	return false


func _settle() -> void:
	for _frame: int in range(4):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N12_WAIT_CONSENT_OK: "
			+ "10 breaths, valid refusal, no countdown"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
