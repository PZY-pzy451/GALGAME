extends Control

const BATTLE_SCENE := preload(
	"res://features/battle/scenes/battle_screen.tscn"
)
const ACTION_ITEM_SCENE := preload(
	"res://features/battle/ui/action_item_view.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"ActionQueuePanel": Rect2(632.0, 620.0, 656.0, 92.0),
	"EnergyWidget": Rect2(32.0, 820.0, 152.0, 152.0),
	"DrawPileButton": Rect2(202.0, 900.0, 94.0, 132.0),
	"HandPanel": Rect2(304.0, 742.0, 1250.0, 320.0),
	"DiscardPileButton": Rect2(1572.0, 900.0, 94.0, 132.0),
	"ConfirmActionsButton": Rect2(1688.0, 746.0, 184.0, 82.0),
	"EndTurnButton": Rect2(1688.0, 842.0, 184.0, 82.0),
	"RecallButton": Rect2(1688.0, 938.0, 184.0, 60.0),
}

var failures: Array[String] = []
var rejections: Array[String] = []
var battle: Control


func _ready() -> void:
	battle = BATTLE_SCENE.instantiate()
	add_child(battle)
	battle.controller.action_rejected.connect(
		func(reason: String) -> void: rejections.append(reason)
	)
	await _settle()

	_check_layout()
	_check_controller_queue_validation()
	_check_drag_cancel_restore()
	await _check_long_press_detail()
	await _check_hand_zero_to_eight()
	_finish()


func _check_layout() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := battle.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少行动区节点：%s" % node_name)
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
	_expect(
		battle.action_slots.size() == 3,
		"通用行动队列不是三个槽"
	)
	_expect(
		battle.card_views.size() == 5
		and battle.card_views.size() <= HandLayout.MAX_ITEMS,
		"战斗 Mock 没有按 0–8 个 ActionItemView 渲染"
	)
	for value: Variant in battle.card_views.values():
		_expect(
			(value as ActionItemView).view_model
			is ActionItemViewModel,
			"行动项没有仅使用 ActionItemViewModel"
		)


func _check_controller_queue_validation() -> void:
	var controller: BattleScreenController = battle.controller
	controller.restart()
	_expect(
		controller.toggle_action(&"resonance")
		and controller.toggle_action(&"clear_tone"),
		"合法行动项没有进入队列"
	)
	var before := controller.action_queue()
	var accepted := controller.toggle_action(&"echo_step")
	_expect(
		not accepted
		and controller.action_queue() == before
		and not rejections.is_empty()
		and rejections.back().contains("声能"),
		"Controller 没有拒绝资源超限或保持原队列"
	)
	accepted = controller.drop_action(&"resonance", 2)
	_expect(
		accepted
		and controller.action_queue()[0] == &""
		and controller.action_queue()[2] == &"resonance",
		"拖放移动没有从旧槽移除并落入目标槽"
	)
	before = controller.action_queue()
	accepted = controller.drop_action(&"unknown", 0)
	_expect(
		not accepted and controller.action_queue() == before,
		"未知行动项错误改变了队列"
	)
	controller.remove_action_at(1)
	controller.recall_last_action()
	var queue_is_empty := true
	for item_id: StringName in controller.action_queue():
		if item_id != &"":
			queue_is_empty = false
			break
	_expect(
		queue_is_empty and battle.confirm_button.disabled,
		"移除与撤回没有恢复空队列"
	)


func _check_drag_cancel_restore() -> void:
	var item := battle.card_views[&"echo_step"] as ActionItemView
	var original_position := item.position
	var original_rotation := item.rotation
	var payload: Variant = item._get_drag_data(Vector2(40.0, 40.0))
	_expect(
		payload is Dictionary
		and StringName(
			(payload as Dictionary).get("item_id", &"")
		) == &"echo_step"
		and is_equal_approx(item.modulate.a, 0.55),
		"拖拽没有只传递通用行动项 ID 或显示拖拽态"
	)
	item.position += Vector2(80.0, 60.0)
	item.rotation += 0.4
	item._notification(Control.NOTIFICATION_DRAG_END)
	_expect(
		item.position.is_equal_approx(original_position)
		and is_equal_approx(item.rotation, original_rotation)
		and is_equal_approx(item.modulate.a, 1.0),
		"取消拖拽没有回到原手部布局"
	)


func _check_long_press_detail() -> void:
	var item := battle.card_views[&"wind_guard"] as ActionItemView
	var center := item.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.pressed = true
	pressed.position = center
	pressed.global_position = center
	get_viewport().push_input(pressed, true)
	await get_tree().create_timer(0.48).timeout
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.pressed = false
	released.position = center
	released.global_position = center
	get_viewport().push_input(released, true)
	await get_tree().process_frame
	_expect(
		battle.detail_overlay.visible
		and battle.detail_overlay.title_label.text == "风音屏障",
		"长按行动项没有打开同源详情"
	)
	battle.detail_overlay.hide_detail()


func _check_hand_zero_to_eight() -> void:
	var empty_hand := HandLayout.new()
	empty_hand.name = "EmptyHandProbe"
	add_child(empty_hand)
	UIFactory.place(
		empty_hand,
		Vector2(100.0, 100.0),
		Vector2(1250.0, 320.0)
	)
	await get_tree().process_frame
	_expect(
		empty_hand.empty_hint.visible,
		"0 个行动项没有显示明确空态"
	)
	var full_hand := HandLayout.new()
	full_hand.name = "FullHandProbe"
	add_child(full_hand)
	UIFactory.place(
		full_hand,
		Vector2(100.0, 430.0),
		Vector2(1250.0, 320.0)
	)
	for index: int in range(8):
		var item := ACTION_ITEM_SCENE.instantiate() as ActionItemView
		item.setup({
			"item_id": StringName("probe_%d" % index),
			"display_name": "行动 %d" % (index + 1),
			"cost": index % 3,
			"short_description": "用于验证八项布局。",
		})
		full_hand.add_child(item)
	await _settle()
	var visible_count := 0
	for child: Node in full_hand.get_children():
		if child is ActionItemView and child.visible:
			visible_count += 1
			_expect(
				(full_hand.get_global_rect().grow(2.0)).encloses(
					(child as Control).get_global_rect()
				),
				"八项 HandLayout 有行动项超出容器：hand=%s item=%s"
				% [
					full_hand.get_global_rect(),
					(child as Control).get_global_rect(),
				]
			)
	_expect(
		visible_count == 8 and not full_hand.empty_hint.visible,
		"HandLayout 不能完整容纳八个行动项"
	)
	empty_hand.queue_free()
	full_hand.queue_free()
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
		print("C12_ACTION_ITEM_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
