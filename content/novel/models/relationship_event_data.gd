extends Resource
class_name RelationshipEventData

const ALLOWED_EVENT_TYPES: Array[StringName] = [
	&"support",
	&"refusal",
	&"rest",
	&"not_forgiven",
	&"wrong_answer",
]

@export var event_id: StringName = &""
@export var character_id: StringName = &""
@export var event_type: StringName = &"support"
@export var permanent_delta: int = 0
@export var source_chapter_id: StringName = &""
@export_multiline var description: String = ""


static func from_dictionary(data: Dictionary) -> RelationshipEventData:
	var model := RelationshipEventData.new()
	model.event_id = StringName(data.get("event_id", &""))
	model.character_id = StringName(data.get("character_id", &""))
	model.event_type = StringName(data.get("event_type", &""))
	model.permanent_delta = int(data.get("permanent_delta", 0))
	model.source_chapter_id = StringName(
		data.get("source_chapter_id", &"")
	)
	model.description = str(data.get("description", "")).strip_edges()
	return model


func validation_errors(
	known_character_ids: Array[StringName] = []
) -> Array[String]:
	var errors: Array[String] = []
	if not _is_identifier(event_id):
		errors.append("关系事件 event_id 非法：%s" % event_id)
	if not _is_identifier(character_id):
		errors.append("关系事件 character_id 非法：%s" % character_id)
	elif (
		not known_character_ids.is_empty()
		and character_id not in known_character_ids
	):
		errors.append("关系事件引用未知角色：%s" % character_id)
	if event_type not in ALLOWED_EVENT_TYPES:
		errors.append("关系事件类型不受支持：%s" % event_type)
	if (
		source_chapter_id != &""
		and not _is_identifier(source_chapter_id)
	):
		errors.append(
			"关系事件章节 ID 非法：%s" % source_chapter_id
		)
	if description.is_empty():
		errors.append("关系事件缺少说明：%s" % event_id)
	return errors


func to_dictionary() -> Dictionary:
	return {
		"event_id": str(event_id),
		"character_id": str(character_id),
		"event_type": str(event_type),
		"permanent_delta": permanent_delta,
		"source_chapter_id": str(source_chapter_id),
		"description": description,
	}


static func _is_identifier(value: StringName) -> bool:
	var text := str(value).strip_edges()
	if text.is_empty() or text.length() > 96:
		return false
	for index: int in range(text.length()):
		var code := text.unicode_at(index)
		var allowed := (
			(code >= 48 and code <= 57)
			or (code >= 65 and code <= 90)
			or (code >= 97 and code <= 122)
			or code == 45
			or code == 95
		)
		if not allowed:
			return false
	return true
