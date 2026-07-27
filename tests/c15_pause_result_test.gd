extends Control

const BATTLE_SCENE := preload(
	"res://features/battle/scenes/battle_screen.tscn"
)
const RESULT_SCENE := preload(
	"res://features/battle/ui/battle_result_screen.tscn"
)

const RESULT_RECTS: Dictionary = {
	"ResultBackground": Rect2(0.0, 0.0, 1920.0, 1080.0),
	"ResultTitle": Rect2(620.0, 72.0, 680.0, 86.0),
	"LearningSummaryPanel": Rect2(240.0, 218.0, 640.0, 492.0),
	"BattleSummaryPanel": Rect2(1040.0, 218.0, 640.0, 492.0),
	"FocusWordsPanel": Rect2(240.0, 748.0, 1440.0, 126.0),
	"ReviewMistakesButton": Rect2(760.0, 916.0, 400.0, 76.0),
	"ContinueStoryButton": Rect2(1240.0, 916.0, 440.0, 76.0),
	"SaveStatus": Rect2(1450.0, 174.0, 230.0, 36.0),
}

var failures: Array[String] = []
var overlay_requests: Array[StringName] = []
var result_routes: Array[Dictionary] = []
var battle: Control
var result: Control


func _ready() -> void:
	battle = BATTLE_SCENE.instantiate()
	battle.overlay_requested.connect(
		func(kind: StringName, _payload: Dictionary) -> void:
			overlay_requests.append(kind)
	)
	add_child(battle)
	await _settle()
	await _check_pause_settings_persistence()
	battle.queue_free()
	await get_tree().process_frame

	result = RESULT_SCENE.instantiate()
	result.navigate_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			result_routes.append({
				"route": route,
				"payload": payload.duplicate(true),
			})
	)
	add_child(result)
	await _settle()
	_check_result_layout_and_content()
	await _check_result_save_gate()
	_finish()


func _check_pause_settings_persistence() -> void:
	battle.pause_overlay.open_pause(2, "PLANNING")
	await get_tree().process_frame
	_expect(
		battle.pause_overlay.is_paused
		and battle.pause_overlay.visible,
		"打开暂停后没有进入暂停状态"
	)
	var mask := battle.pause_overlay.find_child(
		"PauseMask",
		true,
		false
	) as Control
	var panel := battle.pause_overlay.find_child(
		"PauseMainPanel",
		true,
		false
	) as Control
	_expect_rect(mask, Rect2(0.0, 0.0, 1920.0, 1080.0))
	_expect_rect(panel, Rect2(600.0, 170.0, 720.0, 740.0))
	var settings := battle.pause_overlay.find_child(
		"SettingsButton",
		true,
		false
	) as Control
	await _click_control(settings, "SettingsButton")
	_expect(
		overlay_requests == [&"settings"]
		and battle.pause_overlay.visible
		and battle.pause_overlay.is_paused,
		"打开设置错误解除战斗暂停"
	)
	# CommonOverlay 关闭只移除设置模态，暂停层本身不收到关闭命令。
	_expect(
		battle.pause_overlay.visible,
		"关闭设置后暂停层不能保持"
	)
	var resume := battle.pause_overlay.find_child(
		"ResumeButton",
		true,
		false
	) as Control
	await _click_control(resume, "ResumeButton")
	_expect(
		not battle.pause_overlay.visible
		and not battle.pause_overlay.is_paused,
		"继续战斗没有显式解除暂停"
	)


func _check_result_layout_and_content() -> void:
	for node_name: String in RESULT_RECTS:
		var control := result.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少结算节点：%s" % node_name)
		if control != null:
			_expect_rect(control, RESULT_RECTS[node_name])
	_expect(
		result.controller is BattleResultController
		and result.result_view_model is BattleResultViewModel,
		"结算页缺少 Controller 或 ViewModel"
	)
	_expect(
		result.result_view_model.learning_summary.size() == 4
		and result.result_view_model.battle_summary.size() == 4
		and result.result_view_model.focus_words.size() <= 3,
		"学习、战斗或重点词摘要 Mock 不完整"
	)
	var forbidden_labels := ["S级", "A级", "B级", "C级"]
	for label_text: String in forbidden_labels:
		_expect(
			not result.title_label.text.contains(label_text),
			"结算标题出现了评级：%s" % label_text
		)


func _check_result_save_gate() -> void:
	_expect(
		result.result_view_model.save_state == &"SAVED"
		and not result.continue_story_button.disabled,
		"已保存结算没有开放继续剧情"
	)
	await _click_control(
		result.continue_story_button,
		"ContinueStoryButton"
	)
	_expect(
		result_routes.size() == 1
		and StringName(result_routes[0].get("route", &""))
		== &"narrative"
		and bool(
			(result_routes[0].get("payload", {}) as Dictionary).get(
				"save_result",
				false
			)
		),
		"继续剧情没有请求保存门控导航"
	)
	_expect(
		result.result_view_model.save_state == &"SAVING"
		and result.continue_story_button.disabled
		and result.input_lock.visible,
		"请求继续后没有显示保存中并锁定重复输入"
	)
	result.controller.request_continue()
	_expect(result_routes.size() == 1, "保存中仍发出重复继续导航")
	result.set_save_operation_locked(false)
	_expect(
		result.result_view_model.save_state == &"ERROR"
		and result.save_status_label.text.begins_with("!")
		and not result.continue_story_button.disabled,
		"保存失败没有留在结算并恢复可重试状态"
	)
	await _click_control(
		result.continue_story_button,
		"ContinueStoryButton"
	)
	_expect(
		result_routes.size() == 2
		and result.result_view_model.save_state == &"SAVING",
		"保存失败后的重试没有重新进入保存门控"
	)


func _expect_rect(control: Control, expected: Rect2) -> void:
	if control == null:
		return
	var actual := control.get_global_rect()
	var error := maxf(
		actual.position.distance_to(expected.position),
		actual.size.distance_to(expected.size)
	)
	_expect(
		error <= 8.0,
		"%s 坐标误差 %.2fpx，期望 %s，实际 %s"
		% [control.name, error, expected, actual]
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
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C15_PAUSE_RESULT_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
