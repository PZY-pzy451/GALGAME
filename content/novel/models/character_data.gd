extends Resource
class_name CharacterData

@export var character_id: StringName = &""
@export var display_name: String = ""
@export var tier: String = ""
@export_multiline var source_role: String = ""
@export_multiline var gameplay_role: String = ""
@export_multiline var character_arc: String = ""
@export_multiline var visual_motif: String = ""
@export_multiline var guardrail: String = ""
@export_multiline var godot_interfaces: String = ""
@export_multiline var relationships: String = ""


static func from_dictionary(data: Dictionary) -> CharacterData:
	var model := CharacterData.new()
	model.character_id = StringName(data.get("id", ""))
	model.display_name = str(data.get("name", "")).strip_edges()
	model.tier = str(data.get("tier", "")).strip_edges()
	model.source_role = str(data.get("source", "")).strip_edges()
	model.gameplay_role = str(data.get("game", "")).strip_edges()
	model.character_arc = str(data.get("arc", "")).strip_edges()
	model.visual_motif = str(data.get("visual", "")).strip_edges()
	model.guardrail = str(data.get("guardrail", "")).strip_edges()
	model.godot_interfaces = str(data.get("godot", "")).strip_edges()
	model.relationships = str(data.get("relations", "")).strip_edges()
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if character_id == &"":
		errors.append("character_id 不能为空")
	if display_name.is_empty():
		errors.append("%s 缺少角色名称" % character_id)
	if character_arc.is_empty():
		errors.append("%s 缺少角色弧" % character_id)
	if visual_motif.is_empty():
		errors.append("%s 缺少视觉母题" % character_id)
	if gameplay_role.is_empty() or godot_interfaces.is_empty():
		errors.append("%s 缺少玩法接口" % character_id)
	if relationships.is_empty():
		errors.append("%s 缺少关系说明" % character_id)
	return errors
