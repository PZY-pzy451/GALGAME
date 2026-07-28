extends Resource
class_name ChoiceData

@export var choice_id: StringName = &""
@export var text: String = ""
@export var next_node_id: StringName = &""
@export var tone: StringName = &"secondary"
@export var node_name: String = ""
@export var correct: bool = false
@export_multiline var feedback: String = ""
@export var effects: Dictionary = {}


static func from_dictionary(data: Dictionary) -> ChoiceData:
	var model := ChoiceData.new()
	model.choice_id = StringName(data.get("id", ""))
	model.text = str(data.get("text", "")).strip_edges()
	model.next_node_id = StringName(data.get("next_node_id", ""))
	model.tone = StringName(data.get("tone", "secondary"))
	model.node_name = str(data.get("node_name", "")).strip_edges()
	model.correct = bool(data.get("correct", false))
	var feedback_value: Variant = data.get("feedback", "")
	model.feedback = str(feedback_value).strip_edges()
	var effects_value: Variant = data.get("effects", {})
	if effects_value is Dictionary:
		model.effects = (effects_value as Dictionary).duplicate(true)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if choice_id == &"":
		errors.append("choice_id 不能为空")
	if text.is_empty():
		errors.append("%s 缺少显示文字" % choice_id)
	if tone not in [&"primary", &"secondary", &"danger"]:
		errors.append("%s 的 tone 无效" % choice_id)
	return errors


func to_view_dictionary() -> Dictionary:
	return {
		"id": choice_id,
		"text": text,
		"tone": tone,
		"node_name": node_name,
	}
