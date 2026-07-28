extends Resource
class_name StoryNodeData

@export var node_id: StringName = &""
@export var node_type: StringName = &"narrative"
@export var speaker_id: StringName = &""
@export_multiline var text_key: String = ""
@export var choices: Array[Dictionary] = []
@export var next_node_id: StringName = &""
@export var save_checkpoint: bool = false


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


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if node_id == &"":
		errors.append("node_id 不能为空")
	if node_type == &"":
		errors.append("%s 缺少 node_type" % node_id)
	if text_key.is_empty():
		errors.append("%s 缺少数据驱动文本" % node_id)
	return errors
