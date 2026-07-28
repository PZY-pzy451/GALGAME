extends Resource
class_name LocationData

@export var location_id: StringName = &""
@export var display_name: String = ""
@export var chapter_reference: String = ""
@export var chapter_ids: Array[StringName] = []
@export_multiline var narrative_role: String = ""
@export_file("*.tscn") var placeholder_scene_path: String = ""


static func from_row(row: Array) -> LocationData:
	var model := LocationData.new()
	if row.size() > 0:
		model.location_id = StringName(row[0])
	if row.size() > 1:
		model.display_name = str(row[1]).strip_edges()
	if row.size() > 2:
		model.chapter_reference = str(row[2]).strip_edges()
	if row.size() > 3:
		model.narrative_role = str(row[3]).strip_edges()
	model.placeholder_scene_path = (
		"res://features/map/scenes/locations/%s.tscn"
		% _scene_stem(model.location_id)
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if location_id == &"":
		errors.append("location_id 不能为空")
	if display_name.is_empty():
		errors.append("%s 缺少地点名称" % location_id)
	if chapter_reference.is_empty():
		errors.append("%s 缺少章节引用" % location_id)
	if narrative_role.is_empty():
		errors.append("%s 缺少叙事作用" % location_id)
	if placeholder_scene_path.is_empty():
		errors.append("%s 缺少占位场景路径" % location_id)
	return errors


static func _scene_stem(location_id: StringName) -> String:
	return str(location_id).to_lower().replace("-", "_")
