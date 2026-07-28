extends RefCounted
class_name ChapterStoryController

signal view_model_changed(view_model: NarrativeViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)
signal toast_requested(message: String, tone: StringName)

const DEFAULT_TYPING_SPEED := 38.0

var current_view_model := NarrativeViewModel.new()
var current_node_id: StringName = &""
var chapter_id: StringName
var story_flags: Dictionary = {}

var _story_payload: Dictionary = {}
var _node_order: Dictionary = {}
var _visible_characters: int = 0
var _typing_remainder: float = 0.0
var _typing_speed: float = DEFAULT_TYPING_SPEED
var _locked: bool = false
var _load_errors: Array[String] = []
var _tap_count: int = 0
var _checklist_complete: bool = false
var _selected_checklist_choices: Dictionary = {}
var _interaction_status: String = ""
var _developer_mode: bool = false
var _source_trace_text: String = ""
var _story_loader: Variant
var _story_mode: StringName
var _after_battle: bool = false


func _init(
	payload: Dictionary = {},
	typing_speed: float = DEFAULT_TYPING_SPEED,
	chapter_id_value: StringName = &"",
	story_loader_value: Variant = null,
	story_mode_value: StringName = &"chapter"
) -> void:
	chapter_id = chapter_id_value
	_story_loader = story_loader_value
	_story_mode = story_mode_value
	_after_battle = bool(payload.get("after_battle", false))
	_typing_speed = maxf(typing_speed, 1.0)
	_developer_mode = bool(
		payload.get("developer_mode", OS.is_debug_build())
	)
	_source_trace_text = _resolve_source_trace_text()
	story_flags = _dictionary_value(
		payload.get("story_flags", {})
	)
	_load_story(
		StringName(payload.get("story_node_id", &""))
	)


func tick(delta: float) -> void:
	if _locked or not _load_errors.is_empty():
		return
	var node := _current_node()
	if node == null:
		return
	var total := node.text_key.length()
	if _visible_characters >= total:
		return
	_typing_remainder += maxf(delta, 0.0) * _typing_speed
	var increment := int(floor(_typing_remainder))
	if increment <= 0:
		return
	_typing_remainder -= float(increment)
	_visible_characters = mini(
		_visible_characters + increment,
		total
	)
	_publish()


func request_advance() -> void:
	if _locked or not _load_errors.is_empty():
		return
	if current_view_model.is_typing:
		request_fast_forward()
		return
	var node := _current_node()
	if node == null or current_view_model.choices_visible:
		return
	if node.node_type == &"checklist" and not _checklist_complete:
		return
	if node.next_node_id != &"":
		_go_to_node(node.next_node_id)


func request_fast_forward() -> void:
	if _locked or not _load_errors.is_empty():
		return
	var node := _current_node()
	if node == null:
		return
	_visible_characters = node.text_key.length()
	_typing_remainder = 0.0
	_publish()


func submit_choice(choice_id: StringName) -> void:
	if _locked:
		return
	if not _load_errors.is_empty():
		if choice_id == &"retry_content":
			_load_story()
		return
	if not current_view_model.choices_visible:
		return
	var node := _current_node()
	if node == null:
		return
	var choice := _find_choice(node, choice_id)
	if choice == null:
		return
	match node.node_type:
		&"tap":
			_handle_tap(node, choice)
		&"checklist":
			_handle_checklist(node, choice)
		&"question":
			_handle_question(choice)
		_:
			_apply_choice_and_continue(choice)


func request_action(action: StringName) -> void:
	if _locked:
		return
	match action:
		&"settings":
			overlay_requested.emit(&"settings", {})
		&"history":
			overlay_requested.emit(
				&"message",
				{
					"title": "剧情履历",
					"body": "当前数据节点：%s" % current_node_id,
				}
			)
		&"auto":
			toast_requested.emit("自动播放已准备", &"info")
		&"skip":
			request_fast_forward()


func request_back() -> void:
	if _locked:
		return
	navigation_requested.emit(
		&"back",
		{
			"chapter_id": chapter_id,
			"story_node_id": current_node_id,
			"story_flags": story_flags.duplicate(true),
		}
	)


func set_external_lock(locked: bool) -> void:
	if _locked == locked:
		return
	_locked = locked
	_publish()


func is_locked() -> bool:
	return _locked


func _load_story(
	restore_node_id: StringName = &""
) -> void:
	_story_payload = _story_loader.load_story()
	_load_errors = _string_array(
		_story_payload.get("errors", [])
	)
	_node_order.clear()
	var nodes_value: Variant = _story_payload.get("nodes", [])
	if nodes_value is Array:
		var nodes := nodes_value as Array
		for index: int in range(nodes.size()):
			var node_value: Variant = nodes[index]
			if node_value is StoryNodeData:
				var node := node_value as StoryNodeData
				_node_order[node.node_id] = index
	if _load_errors.is_empty():
		var start_id := StringName(
			_story_payload.get("start_node_id", &"")
		)
		current_node_id = (
			restore_node_id
			if _story_loader.find_node(
				_story_payload,
				restore_node_id
			) != null
			else start_id
		)
		_reset_node_interaction()
	_publish()


func _current_node() -> StoryNodeData:
	return _story_loader.find_node(
		_story_payload,
		current_node_id
	)


func _go_to_node(node_id: StringName) -> void:
	var next_node: StoryNodeData = _story_loader.find_node(
		_story_payload,
		node_id
	)
	if next_node == null:
		_load_errors = [
			"%s 无法进入节点：%s" % [chapter_id, node_id],
		]
		_publish()
		return
	current_node_id = node_id
	_reset_node_interaction()
	_publish()


func _reset_node_interaction() -> void:
	_visible_characters = 0
	_typing_remainder = 0.0
	_tap_count = 0
	_checklist_complete = false
	_selected_checklist_choices.clear()
	_interaction_status = ""
	var node := _current_node()
	if node == null:
		return
	if node.node_type == &"tap":
		_interaction_status = "敲击进度 0 / %d" % node.required_count
	elif node.node_type == &"checklist":
		_interaction_status = (
			"已完成 0 / %d" % node.required_count
		)


func _handle_tap(
	node: StoryNodeData,
	choice: ChoiceData
) -> void:
	_tap_count = mini(_tap_count + 1, node.required_count)
	_interaction_status = (
		"敲击进度 %d / %d" % [_tap_count, node.required_count]
	)
	if _tap_count < node.required_count:
		_publish()
		return
	_apply_effects(choice.effects)
	if node.next_node_id != &"":
		_go_to_node(node.next_node_id)


func _handle_checklist(
	node: StoryNodeData,
	choice: ChoiceData
) -> void:
	if _selected_checklist_choices.has(choice.choice_id):
		return
	_selected_checklist_choices[choice.choice_id] = true
	_apply_effects(choice.effects)
	_interaction_status = choice.feedback
	var selected_count := _selected_checklist_choices.size()
	if selected_count >= node.required_count:
		_checklist_complete = true
		_interaction_status += (
			"\n全部项目已完成，可以继续。"
		)
	else:
		_interaction_status += (
			"\n已完成 %d / %d" % [
				selected_count,
				node.required_count,
			]
		)
	_publish()


func _handle_question(choice: ChoiceData) -> void:
	_interaction_status = choice.feedback
	if not choice.correct:
		_publish()
		return
	_apply_effects(choice.effects)
	if choice.next_node_id != &"":
		_go_to_node(choice.next_node_id)


func _apply_choice_and_continue(choice: ChoiceData) -> void:
	_apply_effects(choice.effects)
	if _handle_special_effects(choice.effects):
		return
	if choice.next_node_id != &"":
		_go_to_node(choice.next_node_id)


func _handle_special_effects(_effects: Dictionary) -> bool:
	return false


func _lock_for_navigation() -> bool:
	if _locked:
		return false
	_locked = true
	_publish()
	return true


func _apply_effects(effects: Dictionary) -> void:
	for key: Variant in effects:
		story_flags[key] = effects[key]


func _find_choice(
	node: StoryNodeData,
	choice_id: StringName
) -> ChoiceData:
	for choice: ChoiceData in node.choices:
		if choice.choice_id == choice_id:
			if (
				node.node_type == &"checklist"
				and _selected_checklist_choices.has(choice_id)
			):
				return null
			return choice
	return null


func _available_choices(
	node: StoryNodeData
) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	if node.node_type == &"checklist" and _checklist_complete:
		return choices
	for choice: ChoiceData in node.choices:
		if (
			node.node_type == &"checklist"
			and _selected_checklist_choices.has(choice.choice_id)
		):
			continue
		var view_choice := choice.to_view_dictionary()
		if node.node_type == &"tap":
			view_choice["text"] = "%s（%d/%d）" % [
				choice.text,
				_tap_count,
				node.required_count,
			]
		choices.append(view_choice)
	return choices


func _build_view_model() -> NarrativeViewModel:
	if not _load_errors.is_empty():
		return NarrativeViewModel.new(
			0,
			"内容加载",
			"%s 内容加载失败：%s" % [
				chapter_id,
				_load_errors[0],
			],
			0,
			true,
			[
				{
					"id": &"retry_content",
					"text": "重试加载剧情",
					"tone": &"primary",
					"node_name": "RetryContentButton",
				},
			],
			_locked,
			false,
			&"library",
			&"center",
			chapter_id,
			_developer_mode,
			_source_trace_text,
			_story_mode,
			StringName("%s_LOAD_ERROR" % chapter_id),
			"%s 内容错误" % chapter_id,
			"重新读取本地剧情数据",
			""
		)
	var node := _current_node()
	if node == null:
		_load_errors = ["%s 当前节点不可用" % chapter_id]
		return _build_view_model()
	var choices := _available_choices(node)
	var typing := _visible_characters < node.text_key.length()
	var show_choices := (
		not typing
		and not choices.is_empty()
		and not _locked
	)
	return NarrativeViewModel.new(
		int(_node_order.get(node.node_id, 0)),
		str(node.speaker_id),
		node.text_key,
		_visible_characters,
		show_choices,
		choices,
		_locked,
		_after_battle,
		node.background_key,
		node.active_portrait,
		chapter_id,
		_developer_mode,
		_source_trace_text,
		_story_mode,
		node.node_id,
		node.title,
		node.choice_prompt,
		_interaction_status,
		node.scene_label,
		node.artifact_text
	)


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _resolve_source_trace_text() -> String:
	if not _developer_mode:
		return ""
	var loader := SourceTraceabilityLoader.new()
	var payload := loader.load_all()
	var trace := loader.find_trace(payload, chapter_id)
	if trace != null:
		return trace.developer_label()
	return "DEV SOURCE · 未找到章节映射：%s" % chapter_id


func _dictionary_value(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry))
	return result
