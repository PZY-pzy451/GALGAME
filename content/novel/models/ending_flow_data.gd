extends Resource
class_name EndingFlowData

const FIELD_KEYS: Array[StringName] = [
	&"flow_id",
	&"c16_chapter_id",
	&"epilogue_chapter_id",
	&"required_failure_record_ids",
	&"codex_item_id",
	&"blank_label_item_id",
	&"next_visit_item_id",
	&"c16_prompt",
	&"c16_action_label",
	&"c16_complete_message",
	&"epilogue_prompt",
	&"wait_action_label",
	&"wait_complete_message",
	&"close_book_label",
	&"close_book_message",
	&"chapter_replay_label",
	&"free_review_label",
	&"new_game_plus_label",
	&"custom_label_prompt",
	&"custom_label_submit_label",
	&"custom_label_min_length",
	&"custom_label_max_length",
	&"replay_chapter_ids",
	&"reset_state_keys",
	&"preserve_state_keys",
]

@export var flow_id: StringName = &""
@export var c16_chapter_id: StringName = &""
@export var epilogue_chapter_id: StringName = &""
@export var required_failure_record_ids: Array[StringName] = []
@export var codex_item_id: StringName = &""
@export var blank_label_item_id: StringName = &""
@export var next_visit_item_id: StringName = &""
@export_multiline var c16_prompt: String = ""
@export var c16_action_label: String = ""
@export_multiline var c16_complete_message: String = ""
@export_multiline var epilogue_prompt: String = ""
@export var wait_action_label: String = ""
@export_multiline var wait_complete_message: String = ""
@export var close_book_label: String = ""
@export_multiline var close_book_message: String = ""
@export var chapter_replay_label: String = ""
@export var free_review_label: String = ""
@export var new_game_plus_label: String = ""
@export_multiline var custom_label_prompt: String = ""
@export var custom_label_submit_label: String = ""
@export var custom_label_min_length: int = 1
@export var custom_label_max_length: int = 24
@export var replay_chapter_ids: Array[StringName] = []
@export var reset_state_keys: Array[StringName] = []
@export var preserve_state_keys: Array[StringName] = []


static func from_dictionary(data: Dictionary) -> EndingFlowData:
	var model := EndingFlowData.new()
	model.flow_id = StringName(data.get("flow_id", ""))
	model.c16_chapter_id = StringName(
		data.get("c16_chapter_id", "")
	)
	model.epilogue_chapter_id = StringName(
		data.get("epilogue_chapter_id", "")
	)
	model.required_failure_record_ids = _string_name_array(
		data.get("required_failure_record_ids", [])
	)
	model.codex_item_id = StringName(
		data.get("codex_item_id", "")
	)
	model.blank_label_item_id = StringName(
		data.get("blank_label_item_id", "")
	)
	model.next_visit_item_id = StringName(
		data.get("next_visit_item_id", "")
	)
	model.c16_prompt = _text(data, "c16_prompt")
	model.c16_action_label = _text(
		data,
		"c16_action_label"
	)
	model.c16_complete_message = _text(
		data,
		"c16_complete_message"
	)
	model.epilogue_prompt = _text(data, "epilogue_prompt")
	model.wait_action_label = _text(
		data,
		"wait_action_label"
	)
	model.wait_complete_message = _text(
		data,
		"wait_complete_message"
	)
	model.close_book_label = _text(
		data,
		"close_book_label"
	)
	model.close_book_message = _text(
		data,
		"close_book_message"
	)
	model.chapter_replay_label = _text(
		data,
		"chapter_replay_label"
	)
	model.free_review_label = _text(
		data,
		"free_review_label"
	)
	model.new_game_plus_label = _text(
		data,
		"new_game_plus_label"
	)
	model.custom_label_prompt = _text(
		data,
		"custom_label_prompt"
	)
	model.custom_label_submit_label = _text(
		data,
		"custom_label_submit_label"
	)
	model.custom_label_min_length = int(
		data.get("custom_label_min_length", 1)
	)
	model.custom_label_max_length = int(
		data.get("custom_label_max_length", 24)
	)
	model.replay_chapter_ids = _string_name_array(
		data.get("replay_chapter_ids", [])
	)
	model.reset_state_keys = _string_name_array(
		data.get("reset_state_keys", [])
	)
	model.preserve_state_keys = _string_name_array(
		data.get("preserve_state_keys", [])
	)
	return model


static func document_key_errors(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key_value: Variant in data:
		var key := StringName(key_value)
		if key not in FIELD_KEYS:
			errors.append("结局配置包含未知字段：%s" % key)
	for required_key: StringName in FIELD_KEYS:
		if not data.has(required_key):
			errors.append("结局配置缺少字段：%s" % required_key)
	return errors


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if flow_id == &"":
		errors.append("结局 flow_id 不能为空")
	if c16_chapter_id == &"" or epilogue_chapter_id == &"":
		errors.append("%s 缺少 C16 或尾声章节" % flow_id)
	if required_failure_record_ids.is_empty():
		errors.append("%s 缺少失败记录前置条件" % flow_id)
	if (
		codex_item_id == &""
		or blank_label_item_id == &""
		or next_visit_item_id == &""
	):
		errors.append("%s 缺少结局关键物品" % flow_id)
	for field_value: String in [
		c16_prompt,
		c16_action_label,
		c16_complete_message,
		epilogue_prompt,
		wait_action_label,
		wait_complete_message,
		close_book_label,
		close_book_message,
		chapter_replay_label,
		free_review_label,
		new_game_plus_label,
		custom_label_prompt,
		custom_label_submit_label,
	]:
		if field_value.is_empty():
			errors.append("%s 缺少结局功能文字" % flow_id)
			break
	if (
		custom_label_min_length < 1
		or custom_label_max_length < custom_label_min_length
		or custom_label_max_length > EndingState.MAX_LABEL_LENGTH
	):
		errors.append("%s 的空白标签长度边界无效" % flow_id)
	if replay_chapter_ids.is_empty():
		errors.append("%s 缺少章节回看顺序" % flow_id)
	if reset_state_keys.is_empty() or preserve_state_keys.is_empty():
		errors.append("%s 缺少二周目状态策略" % flow_id)
	return errors


func to_view_dictionary() -> Dictionary:
	return {
		"flow_id": flow_id,
		"c16_chapter_id": c16_chapter_id,
		"epilogue_chapter_id": epilogue_chapter_id,
		"required_failure_record_ids": (
			required_failure_record_ids.duplicate()
		),
		"codex_item_id": codex_item_id,
		"blank_label_item_id": blank_label_item_id,
		"next_visit_item_id": next_visit_item_id,
		"c16_prompt": c16_prompt,
		"c16_action_label": c16_action_label,
		"c16_complete_message": c16_complete_message,
		"epilogue_prompt": epilogue_prompt,
		"wait_action_label": wait_action_label,
		"wait_complete_message": wait_complete_message,
		"close_book_label": close_book_label,
		"close_book_message": close_book_message,
		"chapter_replay_label": chapter_replay_label,
		"free_review_label": free_review_label,
		"new_game_plus_label": new_game_plus_label,
		"custom_label_prompt": custom_label_prompt,
		"custom_label_submit_label": custom_label_submit_label,
		"custom_label_min_length": custom_label_min_length,
		"custom_label_max_length": custom_label_max_length,
	}


static func _text(data: Dictionary, key: String) -> String:
	return str(data.get(key, "")).strip_edges()


static func _string_name_array(
	value: Variant
) -> Array[StringName]:
	var result: Array[StringName] = []
	if value is Array:
		for entry: Variant in value:
			result.append(StringName(entry))
	return result
