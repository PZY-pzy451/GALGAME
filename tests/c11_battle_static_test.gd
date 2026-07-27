extends Control

const BATTLE_SCENE := preload(
	"res://features/battle/scenes/battle_screen.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"PlayerHUD": Rect2(24.0, 18.0, 500.0, 88.0),
	"PlayerStatusPanel": Rect2(24.0, 126.0, 280.0, 230.0),
	"ResonanceMeter": Rect2(760.0, 16.0, 400.0, 72.0),
	"BattleTopFunctions": Rect2(1608.0, 18.0, 264.0, 64.0),
	"PlayerVisualRoot": Rect2(92.0, 276.0, 520.0, 430.0),
	"CompanionVisualRoot": Rect2(32.0, 604.0, 230.0, 132.0),
	"EnemyHUD": Rect2(1240.0, 112.0, 610.0, 96.0),
	"EnemyVisualRoot": Rect2(1290.0, 246.0, 520.0, 370.0),
	"EnemyIntentPanel": Rect2(1390.0, 576.0, 420.0, 126.0),
	"EnergyWidget": Rect2(32.0, 820.0, 152.0, 152.0),
}

var failures: Array[String] = []
var battle: Control


func _ready() -> void:
	battle = BATTLE_SCENE.instantiate()
	add_child(battle)
	await _settle()

	_check_layout()
	_check_mock_view_model()
	_check_controller_updates()
	await _check_system_button()
	_finish()


func _check_layout() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := battle.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少战斗节点：%s" % node_name)
		if control == null:
			continue
		var expected: Rect2 = EXPECTED_RECTS[node_name]
		var actual := control.get_global_rect()
		var error := maxf(
			actual.position.distance_to(expected.position),
			actual.size.distance_to(expected.size)
		)
		_expect(
			error <= 8.0,
			"%s 坐标误差 %.2fpx，期望 %s，实际 %s"
			% [node_name, error, expected, actual]
		)


func _check_mock_view_model() -> void:
	_expect(
		battle.controller is BattleScreenController,
		"战斗静态框架缺少 Controller"
	)
	_expect(
		battle.battle_view_model is BattleViewModel,
		"战斗静态框架缺少 ViewModel"
	)
	var view_model: BattleViewModel = battle.battle_view_model
	_expect(
		str(view_model.player.get("name", "")) == "旅者"
		and int(view_model.player.get("hp", 0)) == 100
		and str(view_model.enemy.get("name", "")).contains("失真回声")
		and str(view_model.enemy_intent.get("title", ""))
		== "噪声冲击",
		"战斗 HUD 或意图没有由完整 Mock 驱动"
	)
	_expect(
		view_model.player_statuses.size() == 2
		and view_model.player_statuses.size() <= 5
		and battle.player_status_list.get_child_count() == 2,
		"玩家状态列没有按最多五项渲染"
	)
	for item: Dictionary in battle.HAND_ITEMS:
		_expect(
			item.has("item_id")
			and item.has("display_name")
			and item.has("cost")
			and item.has("short_description")
			and item.size() == 4,
			"行动项 Mock 含有超出通用行动对象的字段"
		)


func _check_controller_updates() -> void:
	battle.controller.set_enemy_hp(67)
	_expect(
		battle.enemy_hp == 67
		and int(battle.enemy_hp_bar.value) == 67
		and battle.enemy_hp_label.text.contains("67 / 100"),
		"Controller 敌方生命更新没有同源刷新 HUD"
	)
	battle.controller.set_action_resource(1)
	_expect(
		battle.energy_label.text.begins_with("1 / 3"),
		"Controller 行动资源更新没有刷新资源组件"
	)
	battle.controller.set_phase(&"QUESTION", "回应声音")
	_expect(
		battle.phase_label.text == "QUESTION · 回应声音",
		"Controller 阶段状态没有刷新阶段显示"
	)
	battle.controller.restart()
	_expect(
		battle.enemy_hp == 100
		and battle.energy_label.text.begins_with("3 / 3")
		and battle.phase_label.text == "PLANNING · 规划阶段",
		"静态 Mock 不能安全恢复初始状态"
	)


func _check_system_button() -> void:
	var pause := battle.find_child(
		"PauseButton",
		true,
		false
	) as Control
	await _click_control(pause, "PauseButton")
	_expect(
		battle.pause_overlay.visible,
		"暂停系统按钮没有打开暂停覆盖层"
	)
	battle.pause_overlay.close_pause()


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
		print("C11_BATTLE_STATIC_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
