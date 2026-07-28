extends Resource
class_name GlobalDeletionState

const TARGET_IDS: Array[StringName] = [
	&"VOICED_SOUND",
	&"REFUSAL",
	&"LOW_FREQUENCY",
	&"FAILURE_RECORDS",
	&"SECOND_ANSWERS",
]
const SYSTEM_STATES: Array[StringName] = [
	&"THREATENED",
	&"DELETING",
	&"RESTORED",
]
const TARGET_STATES: Array[StringName] = [
	&"PRESERVED",
	&"THREATENED",
	&"DELETED",
	&"RESTORED",
]
const FORBIDDEN_RECORD_FIELDS: Array[StringName] = [
	&"record_ids",
	&"failure_record_ids",
	&"item_ids",
]

@export var chapter_id: StringName = &""
@export var system_state: StringName = &"THREATENED"
var target_states: Dictionary = {}


static func from_dictionary(
	chapter_id_value: StringName,
	data: Dictionary
) -> GlobalDeletionState:
	var state := GlobalDeletionState.new()
	state.chapter_id = chapter_id_value
	state.system_state = StringName(
		data.get("system_state", "")
	)
	var targets_value: Variant = data.get("target_states", {})
	if targets_value is Dictionary:
		for key: Variant in (targets_value as Dictionary):
			state.target_states[StringName(key)] = StringName(
				(targets_value as Dictionary)[key]
			)
	return state


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if chapter_id == &"":
		errors.append("白钟删除状态缺少章节 ID")
	if system_state not in SYSTEM_STATES:
		errors.append("%s 的白钟系统状态无效" % chapter_id)
	for target_id: StringName in TARGET_IDS:
		if not target_states.has(target_id):
			errors.append(
				"%s 缺少白钟删除目标 %s"
				% [chapter_id, target_id]
			)
			continue
		var target_state := StringName(target_states[target_id])
		if target_state not in TARGET_STATES:
			errors.append(
				"%s 的 %s 状态无效"
				% [chapter_id, target_id]
			)
	for target_value: Variant in target_states:
		var target_id := StringName(target_value)
		if target_id not in TARGET_IDS:
			errors.append(
				"%s 包含未知白钟删除目标 %s"
				% [chapter_id, target_id]
			)
	return errors


func status(target_id: StringName) -> StringName:
	return StringName(
		target_states.get(target_id, &"PRESERVED")
	)


func is_deleted(target_id: StringName) -> bool:
	return status(target_id) == &"DELETED"


func to_dictionary() -> Dictionary:
	return {
		"chapter_id": chapter_id,
		"system_state": system_state,
		"target_states": target_states.duplicate(true),
	}
