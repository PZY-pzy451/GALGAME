extends Control

const NARRATIVE_SCENE := preload(
	"res://features/narrative/narrative_screen.tscn"
)

var failures: Array[String] = []
var routes: Array[Dictionary] = []
var screen: Control


func _ready() -> void:
	_check_story_document()
	await _check_complete_prologue_flow()
	_finish()


func _check_story_document() -> void:
	var loader := PrologueStoryLoader.new()
	var payload := loader.load_story()
	var nodes := _story_nodes(payload.get("nodes", []))
	_expect(
		bool(payload.get("ok", false)),
		"P00 剧情数据加载失败：%s" % [payload.get("errors", [])]
	)
	_expect(nodes.size() == 15, "P00 数据节点数量不是 15")
	var required_types: Dictionary = {}
	var ids: Dictionary = {}
	for node: StoryNodeData in nodes:
		ids[node.node_id] = true
		required_types[node.node_type] = true
		_expect(
			not node.text_key.is_empty(),
			"%s 的剧情文字不在数据中" % node.node_id
		)
	for node_type: StringName in [
		&"narrative",
		&"choice",
		&"tap",
		&"checklist",
		&"question",
		&"transition",
	]:
		_expect(
			required_types.has(node_type),
			"P00 缺少 %s 节点" % node_type
		)
	for required_id: StringName in [
		&"P00_WAIT_SIGNAL",
		&"P00_LIBRARY_CLUES",
		&"P00_WHITE_BOOK_QUESTION",
		&"P00_ENTER_WORD_WORLD",
	]:
		_expect(ids.has(required_id), "P00 缺少节点 %s" % required_id)
	var duplicate_document := {
		"chapter_id": "P00",
		"start_node_id": "P00_DUPLICATE",
		"nodes": [
			{
				"node_id": "P00_DUPLICATE",
				"node_type": "narrative",
				"text": "A",
			},
			{
				"node_id": "P00_DUPLICATE",
				"node_type": "narrative",
				"text": "B",
			},
		],
	}
	_expect(
		not bool(
			loader.validate_document(duplicate_document).get(
				"ok",
				true
			)
		),
		"重复 P00 节点 ID 未被拒绝"
	)


func _check_complete_prologue_flow() -> void:
	screen = NARRATIVE_SCENE.instantiate()
	screen.set_meta(
		"route_payload",
		{
			"chapter_id": &"P00",
			"developer_mode": false,
		}
	)
	screen.navigate_requested.connect(_on_navigation_requested)
	add_child(screen)
	await _settle()
	_expect(
		screen.controller is PrologueController,
		"P00 没有使用专用数据控制器"
	)
	_expect(
		screen.view.prologue_stage.visible
		and not screen.view.character_layer.visible,
		"P00 没有切换到序章交互舞台"
	)
	_expect(
		screen.view.prologue_stage.get_global_rect().end.y
		< screen.view.choice_container.get_global_rect().position.y,
		"P00 场景信息面板与选择面板发生重叠"
	)
	_expect(
		screen.controller.current_node_id == &"P00_MIRROR",
		"P00 没有从镜前练习开始"
	)

	await _advance_dialogue(&"P00_CLASSROOM_READING")
	await _show_choices()
	await _click_named("UsePhoneVoiceButton")
	_expect(
		screen.controller.story_flags.get("reading_mode", "")
		== "phone",
		"手机发声方式没有记录"
	)
	await _advance_dialogue(&"P00_WAIT_SIGNAL")

	await _show_choices()
	await _click_named("TapDeskButton")
	_expect(
		screen.controller.current_node_id == &"P00_WAIT_SIGNAL"
		and not screen.controller.story_flags.has(
			"xiaoyao_wait_signal"
		),
		"第一次敲击错误完成了两下暗号"
	)
	await _click_named("TapDeskButton")
	_expect(
		screen.controller.current_node_id == &"P00_PERMISSION_NOTE"
		and bool(
			screen.controller.story_flags.get(
				"xiaoyao_wait_signal",
				false
			)
		),
		"两下敲击没有形成等待暗号"
	)

	await _show_choices()
	await _click_named("KeepUnfinishedButton")
	_expect(
		screen.controller.current_node_id
		== &"P00_PERMISSION_DECLINED"
		and bool(
			screen.controller.story_flags.get(
				"permission_decided",
				false
			)
		)
		and not bool(
			screen.controller.story_flags.get(
				"read_permission",
				true
			)
		),
		"暂不允许读后文没有被尊重"
	)
	_expect(
		not screen.controller.story_flags.has(
			"permanent_relationship_loss"
		),
		"拒绝路径错误扣除了永久关系"
	)
	await _advance_dialogue(&"P00_LIBRARY_CLUES")

	await _show_choices()
	await _click_named("PhoneMessageButton")
	_expect(
		"手机消息" in (
			screen.controller.current_view_model.interaction_status
		),
		"手机消息没有真实显示"
	)
	await _click_named("VoiceNotebookButton")
	await _click_named("VoiceWaveformButton")
	_expect(
		bool(
			screen.controller.story_flags.get(
				"checked_phone_message",
				false
			)
		)
		and bool(
			screen.controller.story_flags.get(
				"checked_voice_notebook",
				false
			)
		)
		and bool(
			screen.controller.story_flags.get(
				"checked_voice_waveform",
				false
			)
		),
		"旧图书馆三项现实线索没有全部记录"
	)
	await _click_named("AdvanceButton")
	_expect(
		screen.controller.current_node_id
		== &"P00_WHITE_BOOK_QUESTION",
		"现实线索完成后没有进入白书问答"
	)

	await _show_choices()
	await _click_named("SpeakForMioButton")
	_expect(
		screen.controller.current_node_id
		== &"P00_WHITE_BOOK_QUESTION"
		and not screen.controller.story_flags.has(
			"white_book_answered"
		)
		and "不扣分" in (
			screen.controller.current_view_model.interaction_status
		),
		"白书错误回答没有无惩罚重试"
	)
	await _click_named("WaitForMioButton")
	_expect(
		screen.controller.current_node_id == &"P00_NAME_FADE"
		and bool(
			screen.controller.story_flags.get(
				"white_book_answered",
				false
			)
		),
		"白书正确回答没有进入名字褪色节点"
	)

	await _advance_dialogue(&"P00_ENTER_DECISION")
	await _show_choices()
	await _click_named("CheckRealityButton")
	_expect(
		screen.controller.current_node_id == &"P00_REALITY_RECHECK",
		"进入言界前不能继续检查现实物品"
	)
	await _advance_dialogue(&"P00_ENTER_DECISION")
	await _show_choices()
	await _click_named("EnterDecisionButton")
	_expect(
		screen.controller.current_node_id
		== &"P00_ENTER_WORD_WORLD",
		"回应白书后没有进入最终确认节点"
	)
	await _show_choices()
	await _click_named("EnterWordWorldButton")
	_expect(routes.size() == 1, "进入言界没有唯一发出导航")
	if not routes.is_empty():
		var route := routes[0]
		var payload: Dictionary = route.get("payload", {})
		_expect(
			StringName(route.get("route", &"")) == &"c01_story"
			and StringName(payload.get("chapter_id", &""))
			== &"C01"
			and StringName(payload.get("safe_node", &""))
			== &"C01_FOREST_LANDING"
			and bool(payload.get("save_prologue", false)),
			"进入言界没有携带 C01 森林安全节点保存请求"
		)
	_expect(
		screen.controller.is_locked()
		and screen.view.input_lock.visible,
		"序章完成后没有立即锁定重复输入"
	)
	screen.controller.submit_choice(&"enter_word_world")
	_expect(routes.size() == 1, "序章完成锁没有阻止重复导航")


func _advance_dialogue(expected_node: StringName) -> void:
	if screen.controller.current_view_model.is_typing:
		await _click_named("AdvanceButton")
	await _click_named("AdvanceButton")
	_expect(
		screen.controller.current_node_id == expected_node,
		"剧情没有推进到 %s，当前为 %s"
		% [expected_node, screen.controller.current_node_id]
	)


func _show_choices() -> void:
	if screen.controller.current_view_model.is_typing:
		await _click_named("AdvanceButton")
	await _settle()
	_expect(
		screen.controller.current_view_model.choices_visible
		and screen.view.choice_container.visible,
		"%s 没有显示交互选项"
		% screen.controller.current_node_id
	)


func _click_named(node_name: String) -> void:
	var control := screen.find_child(
		node_name,
		true,
		false
	) as Control
	if control == null:
		failures.append("找不到可点击控件：%s" % node_name)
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
				node_name,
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
	await _settle()


func _story_nodes(value: Variant) -> Array[StoryNodeData]:
	var result: Array[StoryNodeData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is StoryNodeData:
				result.append(entry as StoryNodeData)
	return result


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	routes.append({
		"route": route,
		"payload": payload.duplicate(true),
	})


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N02_PROLOGUE_STORY_OK: "
			+ "15 nodes, complete P00 interaction flow"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
