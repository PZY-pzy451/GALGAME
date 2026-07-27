extends Control

const NARRATIVE_SCENE := preload(
	"res://features/narrative/narrative_screen.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"NarrativeBackground": Rect2(0.0, 0.0, 1920.0, 1080.0),
	"LeftCharacter": Rect2(72.0, 118.0, 540.0, 742.0),
	"CenterCharacter": Rect2(690.0, 82.0, 540.0, 778.0),
	"RightCharacter": Rect2(1308.0, 118.0, 540.0, 742.0),
	"NarrativeTopControls": Rect2(1470.0, 24.0, 402.0, 60.0),
	"DialoguePanel": Rect2(90.0, 790.0, 1740.0, 240.0),
	"ChoiceContainer": Rect2(530.0, 352.0, 860.0, 378.0),
	"ContinuePrompt": Rect2(1740.0, 954.0, 50.0, 50.0),
	"NarrativeInputLock": Rect2(0.0, 0.0, 1920.0, 1080.0),
}

var failures: Array[String] = []
var routes: Array[Dictionary] = []
var overlays: Array[Dictionary] = []
var screen: Control


func _ready() -> void:
	screen = NARRATIVE_SCENE.instantiate()
	screen.set_meta(
		"route_payload",
		{"narrative_index": 1}
	)
	screen.navigate_requested.connect(_on_navigation_requested)
	screen.overlay_requested.connect(_on_overlay_requested)
	add_child(screen)
	await _settle()

	_check_layout_and_architecture()
	await _check_typewriter_and_choices()
	_check_return_node()
	_check_after_battle()
	_finish()


func _check_layout_and_architecture() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := screen.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少剧情节点：%s" % node_name)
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
	_expect(screen.view is NarrativeView, "剧情页缺少 View")
	_expect(
		screen.controller is NarrativeController,
		"剧情页缺少 Controller"
	)
	_expect(
		screen.controller.current_view_model is NarrativeViewModel,
		"剧情页缺少 ViewModel"
	)
	_expect(
		screen.dialogue_index == 1
		and screen.speaker_label.text == "旅者",
		"路由 Payload 没有恢复指定剧情节点"
	)


func _check_typewriter_and_choices() -> void:
	var view: NarrativeView = screen.view
	var controller: NarrativeController = screen.controller
	var before := controller.current_view_model.visible_characters
	controller.tick(0.25)
	var after := controller.current_view_model.visible_characters
	_expect(
		after > before
		and after < controller.current_view_model.total_characters,
		"打字机没有按时间增量显示真实文本"
	)
	await _click_control(view.continue_button, "AdvanceButton")
	_expect(
		controller.line_index == 1
		and not controller.current_view_model.is_typing,
		"打字期间点击没有只执行完整显示"
	)
	await _click_control(view.continue_button, "AdvanceButton")
	_expect(
		controller.line_index == 2
		and controller.current_view_model.is_typing,
		"完整显示后没有推进到下一剧情节点"
	)

	while not controller.current_view_model.choices_visible:
		controller.request_fast_forward()
		controller.request_advance()
	await get_tree().process_frame
	_expect(
		view.choice_container.visible
		and view.choice_buttons.size() == 2,
		"最后一行结束后没有显示剧情选择"
	)
	var battle_choice := view.choice_buttons[
		&"answer_echo"
	] as V6Button
	battle_choice.grab_focus()
	_expect(
		get_viewport().gui_get_focus_owner() == battle_choice,
		"剧情选择没有获得默认可操作焦点"
	)
	await _click_control(battle_choice, "ChoiceListenButton")
	_expect(routes.size() == 1, "剧情选择没有唯一发出导航")
	if not routes.is_empty():
		var route: Dictionary = routes[0]
		var payload: Dictionary = route.get("payload", {})
		_expect(
			StringName(route.get("route", &"")) == &"battle"
			and bool(payload.get("from_story", false))
			and int(payload.get("resume_node", -1))
			== NarrativeController.LINES.size(),
			"battle 标签没有进入带恢复节点的 Mock 战斗"
		)
	_expect(
		controller.is_locked()
		and view.input_lock.visible
		and battle_choice.disabled,
		"剧情选择提交后没有立即锁定输入"
	)
	controller.submit_choice(&"answer_echo")
	_expect(routes.size() == 1, "剧情选择锁没有阻止重复提交")


func _check_return_node() -> void:
	var controller := NarrativeController.new(
		{"narrative_index": 2}
	)
	var back_routes: Array[Dictionary] = []
	controller.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			back_routes.append({
				"route": route,
				"payload": payload.duplicate(true),
			})
	)
	controller.request_back()
	_expect(
		back_routes.size() == 1
		and StringName(back_routes[0].get("route", &"")) == &"back"
		and int(
			(back_routes[0].get("payload", {}) as Dictionary).get(
				"narrative_index",
				-1
			)
		) == 2,
		"剧情返回请求没有保留当前节点"
	)
	var restored := NarrativeController.new(
		back_routes[0].get("payload", {})
	)
	_expect(
		restored.line_index == 2,
		"保存的剧情节点不能恢复"
	)


func _check_after_battle() -> void:
	var controller := NarrativeController.new(
		{
			"after_battle": true,
			"narrative_index": 4,
		}
	)
	var home_routes: Array[Dictionary] = []
	controller.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			home_routes.append({
				"route": route,
				"payload": payload.duplicate(true),
			})
	)
	controller.request_fast_forward()
	controller.request_advance()
	controller.request_advance()
	_expect(
		home_routes.size() == 1
		and StringName(home_routes[0].get("route", &"")) == &"home"
		and bool(
			(home_routes[0].get("payload", {}) as Dictionary).get(
				"replace",
				false
			)
		),
		"战后剧情没有唯一返回旅途首页"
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


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	routes.append({
		"route": route,
		"payload": payload.duplicate(true),
	})


func _on_overlay_requested(
	kind: StringName,
	payload: Dictionary
) -> void:
	overlays.append({
		"kind": kind,
		"payload": payload.duplicate(true),
	})


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C09_NARRATIVE_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
