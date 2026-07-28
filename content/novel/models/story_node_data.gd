extends Resource
class_name StoryNodeData

@export var node_id: StringName = &""
@export var node_type: StringName = &"narrative"
@export var speaker_id: StringName = &""
@export_multiline var text_key: String = ""
@export var choices: Array[ChoiceData] = []
@export var next_node_id: StringName = &""
@export var save_checkpoint: bool = false
@export var title: String = ""
@export var scene_label: String = ""
@export var choice_prompt: String = ""
@export var artifact_text: String = ""
@export var background_key: StringName = &"wind_tower"
@export var active_portrait: StringName = &"center"
@export var required_count: int = 0
@export var tags: PackedStringArray = []


static func from_flow(
	chapter_id: StringName,
	index: int,
	text_value: String,
	total_nodes: int
) -> StoryNodeData:
	var model := StoryNodeData.new()
	model.node_id = StringName(
		"%s_%03d" % [str(chapter_id), index]
	)
	model.text_key = text_value.strip_edges()
	if index + 1 < total_nodes:
		model.next_node_id = StringName(
			"%s_%03d" % [str(chapter_id), index + 1]
		)
	return model


static func from_dictionary(data: Dictionary) -> StoryNodeData:
	var model := StoryNodeData.new()
	model.node_id = StringName(data.get("node_id", ""))
	model.node_type = StringName(data.get("node_type", "narrative"))
	model.speaker_id = StringName(data.get("speaker_id", ""))
	model.text_key = str(data.get("text", "")).strip_edges()
	model.next_node_id = StringName(data.get("next_node_id", ""))
	model.save_checkpoint = bool(
		data.get("save_checkpoint", false)
	)
	model.title = str(data.get("title", "")).strip_edges()
	model.scene_label = str(data.get("scene_label", "")).strip_edges()
	model.choice_prompt = str(
		data.get("choice_prompt", "")
	).strip_edges()
	model.artifact_text = str(
		data.get("artifact_text", "")
	).strip_edges()
	model.background_key = StringName(
		data.get("background_key", "wind_tower")
	)
	model.active_portrait = StringName(
		data.get("active_portrait", "center")
	)
	model.required_count = maxi(
		int(data.get("required_count", 0)),
		0
	)
	var tags_value: Variant = data.get("tags", [])
	if tags_value is Array:
		for tag_value: Variant in tags_value:
			model.tags.append(str(tag_value))
	var choices_value: Variant = data.get("choices", [])
	if choices_value is Array:
		for choice_value: Variant in choices_value:
			if choice_value is Dictionary:
				model.choices.append(
					ChoiceData.from_dictionary(
						choice_value as Dictionary
					)
				)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if node_id == &"":
		errors.append("node_id 不能为空")
	if node_type == &"":
		errors.append("%s 缺少 node_type" % node_id)
	if text_key.is_empty():
		errors.append("%s 缺少数据驱动文本" % node_id)
	if title.is_empty() and node_type != &"narrative":
		errors.append("%s 缺少交互标题" % node_id)
	if node_type in [&"choice", &"tap", &"checklist", &"question", &"transition"]:
		if choices.is_empty():
			errors.append("%s 缺少交互选项" % node_id)
	if node_type in [&"tap", &"checklist"] and required_count <= 0:
		errors.append("%s 缺少有效 required_count" % node_id)
	for choice: ChoiceData in choices:
		for message: String in choice.validation_errors():
			errors.append("%s: %s" % [node_id, message])
	return errors
