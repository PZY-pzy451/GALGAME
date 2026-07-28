extends Control

const SILENT_SCENE := preload(
	"res://features/story/silent_mode_overlay.tscn"
)
const C11_SCENE := preload(
	"res://features/story/scenes/seion/c11.tscn"
)

var failures: Array[String] = []
var mode: SilentModeData
var controller_results: Array[Dictionary] = []
var controller_pulses: Array[Dictionary] = []
var overlay_results: Array[Dictionary] = []
var overlay_pulses: Array[Dictionary] = []
var overlay: SilentModeOverlay


func _ready() -> void:
	_check_loader_and_data()
	_check_rejected_documents()
	_check_controller_error_retry()
	_check_controller_full_flow()
	await _check_real_overlay_flow()
	await _check_c11_framework_entry()
	_finish()


func _check_loader_and_data() -> void:
	var payload := SilentModeLoader.new().load_mode()
	_expect(
		bool(payload.get("ok", false)),
		"N13 完全静音数据加载失败：%s"
		% [payload.get("errors", [])]
	)
	var value: Variant = payload.get("mode")
	if value is SilentModeData:
		mode = value as SilentModeData
	_expect(mode != null, "N13 没有生成完全静音数据模型")
	if mode == null:
		return
	_expect(
		mode.chapter_id == &"C11"
		and mode.encounter_id == &"ENC-11"
		and mode.phase_id == &"complete_silence"
		and not mode.text_enabled
		and not mode.standard_audio_enabled,
		"完全静音模式未挂接 C11 正史阶段或未关闭文字/标准音"
	)
	_expect(
		mode.round_order == [
			&"breath",
			&"armor",
			&"tail_tip",
			&"stomach",
		],
		"四种同伴特征轮次与正史顺序不符"
	)
	_expect(
		mode.signature(&"breath").character_id == &"CHR-MIO"
		and mode.signature(&"armor").character_id == &"CHR-REN"
		and mode.signature(&"tail_tip").character_id
		== &"CHR-KITSUNE"
		and mode.signature(&"stomach").character_id
		== &"CHR-MARU",
		"吸气、铠甲、尾尖、肚鸣没有映射到对应同伴"
	)
	_expect(
		SilentModeController.configuration_errors(
			mode.to_dictionary()
		).is_empty(),
		"完全静音模型未通过 Controller 配置校验"
	)


func _check_rejected_documents() -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(SilentModeLoader.DATA_PATH)
	)
	_expect(
		parse_error == OK and parser.data is Dictionary,
		"无法读取 N13 异常数据测试基线"
	)
	if parse_error != OK or not parser.data is Dictionary:
		return
	var loader := SilentModeLoader.new()
	var source := parser.data as Dictionary
	var text_leak := source.duplicate(true)
	text_leak["prompt"] = "不可出现"
	_expect(
		_errors_contain(
			loader.validate_document(text_leak),
			"不得包含文字"
		),
		"文字提示字段未被 Loader 拒绝"
	)
	var audio_leak := source.duplicate(true)
	audio_leak["standard_audio_enabled"] = true
	_expect(
		_errors_contain(
			loader.validate_document(audio_leak),
			"关闭文字与标准音"
		),
		"标准音开启未被 Loader 拒绝"
	)
	var bad_mapping := source.duplicate(true)
	var bad_signatures := bad_mapping["signatures"] as Array
	(bad_signatures[0] as Dictionary)["character_id"] = "CHR-REN"
	_expect(
		_errors_contain(
			loader.validate_document(bad_mapping),
			"映射错误"
		),
		"错误角色特征映射未被 Loader 拒绝"
	)
	var even_haptic := source.duplicate(true)
	var even_signatures := even_haptic["signatures"] as Array
	(even_signatures[0] as Dictionary)["haptic_pattern_ms"] = [
		100,
		100,
	]
	_expect(
		_errors_contain(
			loader.validate_document(even_haptic),
			"奇数段"
		),
		"无法以振动段结束的触觉序列未被 Loader 拒绝"
	)


func _check_controller_error_retry() -> void:
	if mode == null:
		return
	var controller := SilentModeController.new()
	var invalid := mode.to_dictionary()
	invalid["text_enabled"] = true
	_expect(
		not controller.present(invalid)
		and controller.current_view_state.state == &"ERROR"
		and controller.current_view_state.retry_available
		and not controller.current_view_state.choice_enabled,
		"非法静音配置没有进入可重试错误状态"
	)
	_expect(
		not controller.retry()
		and controller.current_view_state.state == &"ERROR",
		"错误配置重试没有安全停留在 ERROR"
	)
	_expect(
		controller.present(mode.to_dictionary())
		and controller.current_view_state.state == &"PLAYING_CUE",
		"修正配置后没有恢复到特征播报状态"
	)


func _check_controller_full_flow() -> void:
	if mode == null:
		return
	var controller := SilentModeController.new()
	controller.mode_completed.connect(
		func(result: Dictionary) -> void:
			controller_results.append(result.duplicate(true))
	)
	controller.haptic_pulse_requested.connect(
		func(
			signature_id: StringName,
			duration_ms: int,
			amplitude: float
		) -> void:
			controller_pulses.append(
				{
					"signature_id": signature_id,
					"duration_ms": duration_ms,
					"amplitude": amplitude,
				}
			)
	)
	var config := mode.to_dictionary()
	config["feedback_seconds"] = 0.05
	_expect(controller.present(config), "Controller 拒绝有效静音配置")
	_expect(
		controller.current_view_state.input_locked
		and not controller.select_signature(&"breath"),
		"特征播报期间未锁定选择输入"
	)
	for round_index: int in range(mode.round_order.size()):
		controller.tick(2.0)
		var target := mode.round_order[round_index]
		_expect(
			controller.current_view_state.state
			== &"AWAITING_CHOICE"
			and controller.current_view_state.replay_enabled,
			"第 %d 轮没有进入可重播选择状态"
			% (round_index + 1)
		)
		if round_index == 0:
			_expect(
				not controller.select_signature(&"armor")
				and controller.current_view_state.state
				== &"PLAYING_CUE"
				and controller.current_view_state.wrong_attempts
				== 1,
				"错误同伴选择没有安全重播且保持流程"
			)
			controller.tick(2.0)
		_expect(
			controller.select_signature(target)
			and controller.current_view_state.state == &"FEEDBACK"
			and controller.current_view_state.input_locked,
			"第 %d 轮正确选择没有进入锁定反馈"
			% (round_index + 1)
		)
		controller.tick(0.1)
	_expect(
		controller_results.size() == 1
		and controller.current_view_state.completed
		and controller.current_view_state.input_locked
		and not controller.select_signature(&"stomach"),
		"四轮辨认没有唯一完成并锁定输入"
	)
	if controller_results.is_empty():
		return
	var result := controller_results[0]
	_expect(
		result.get("outcome", &"") == &"RECOGNIZED"
		and result.get("recognized_character_ids", [])
		== [
			&"CHR-MIO",
			&"CHR-REN",
			&"CHR-KITSUNE",
			&"CHR-MARU",
		]
		and result.get("accessible_channels", [])
		== [&"HAPTIC", &"CHARACTER_VISUAL"]
		and not bool(result.get("text_enabled", true))
		and not bool(result.get("standard_audio_enabled", true)),
		"完全静音完成载荷缺少四名同伴或可访问通道"
	)
	_expect(
		controller_pulses.size() >= 7,
		"Controller 没有按多段触觉节奏发出振动"
	)
	_expect_payload_guardrails(result)


func _check_real_overlay_flow() -> void:
	if mode == null:
		return
	overlay = SILENT_SCENE.instantiate() as SilentModeOverlay
	overlay.mode_completed.connect(
		func(result: Dictionary) -> void:
			overlay_results.append(result.duplicate(true))
	)
	overlay.haptic_pulse_emitted.connect(
		func(
			signature_id: StringName,
			duration_ms: int,
			amplitude: float
		) -> void:
			overlay_pulses.append(
				{
					"signature_id": signature_id,
					"duration_ms": duration_ms,
					"amplitude": amplitude,
				}
			)
	)
	add_child(overlay)
	var config := mode.to_dictionary()
	config["feedback_seconds"] = 0.05
	_expect(overlay.present(config), "真实静音 Overlay 拒绝有效配置")
	await _settle()
	_expect_no_text_or_audio_nodes(overlay)
	_expect(
		overlay.visible
		and overlay.choice_buttons.size() == 4
		and overlay.input_lock.visible
		and not overlay_pulses.is_empty(),
		"真实静音 Overlay 没有四个图形选项、输入锁或触觉反馈"
	)
	for round_index: int in range(mode.round_order.size()):
		overlay.controller.tick(2.0)
		await get_tree().process_frame
		var target := mode.round_order[round_index]
		var button := _choice_button(target)
		await _click_control(
			button,
			"SilentChoice_%s" % target
		)
		overlay.controller.tick(0.1)
		await get_tree().process_frame
	_expect(
		overlay_results.size() == 1
		and overlay.controller.current_view_state.completed
		and _all_progress_complete(),
		"真实鼠标没有完成四轮同伴辨认"
	)
	_expect_no_text_or_audio_nodes(overlay)
	await _click_control(
		overlay.close_button,
		"SilentModeCloseButton"
	)
	_expect(not overlay.visible, "完全静音 Overlay 无法关闭")


func _check_c11_framework_entry() -> void:
	var screen := C11_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(screen)
	await _settle()
	_expect(
		screen.controller.current_view_model.state == &"NORMAL"
		and bool(
			screen.controller.current_view_model.chapter.get(
				"silent_mode_configured",
				false
			)
		)
		and screen.view.silent_mode_panel.visible
		and screen.view.silent_mode_button.text == "体验完全静音",
		"C11 框架没有发布并渲染完全静音入口"
	)
	screen.view.silent_mode_button.pressed.emit()
	await _settle()
	_expect(
		screen.silent_overlay.visible
		and screen.silent_overlay.controller.current_view_state.mode_id
		== &"SILENT-C11-COMPANION-RECOGNITION",
		"C11 入口没有打开正确的完全静音 Overlay"
	)
	_expect_no_text_or_audio_nodes(screen.silent_overlay)
	screen.silent_overlay.close_button.pressed.emit()
	await get_tree().process_frame
	_expect(
		not screen.silent_overlay.visible,
		"C11 完全静音 Overlay 无法暂时离开"
	)
	screen.queue_free()
	await get_tree().process_frame


func _choice_button(signature_id: StringName) -> Button:
	for button: Button in overlay.choice_buttons:
		if StringName(
			button.get_meta(&"signature_id", &"")
		) == signature_id:
			return button
	return null


func _all_progress_complete() -> bool:
	for mark: ColorRect in overlay.progress_marks:
		if mark.color.a <= 0.8:
			return false
	return true


func _expect_no_text_or_audio_nodes(root: Node) -> void:
	var nodes: Array[Node] = [root]
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		_expect(
			not node is Label
			and not node is RichTextLabel
			and not node is LineEdit
			and not node is TextEdit,
			"完全静音段出现文字节点：%s" % node.name
		)
		_expect(
			not node is AudioStreamPlayer
			and not node is AudioStreamPlayer2D
			and not node is AudioStreamPlayer3D,
			"完全静音段出现标准音频播放器：%s" % node.name
		)
		if node is Button:
			_expect(
				(node as Button).text.is_empty(),
				"完全静音按钮出现文字：%s" % node.name
			)
		for child: Node in node.get_children():
			nodes.append(child)


func _expect_payload_guardrails(payload: Dictionary) -> void:
	_expect(
		not payload.has("score")
		and not payload.has("damage")
		and not payload.has("rank")
		and not payload.has("relationship_delta")
		and not payload.has("permanent_relationship_loss"),
		"完全静音结果混入评分、伤害、排名或永久关系变化"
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


func _settle() -> void:
	for _frame: int in range(4):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N13_COMPLETE_SILENCE_OK: "
			+ "4 companions, haptic + visual only, C11 entry"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
