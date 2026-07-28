extends Resource
class_name EncounterData

@export var encounter_id: StringName = &""
@export var display_name: String = ""
@export var chapter_id: StringName = &""
@export_multiline var mechanics: String = ""
@export_multiline var resolution_rule: String = ""


static func from_row(row: Array) -> EncounterData:
	var model := EncounterData.new()
	if row.size() >= 5:
		model.encounter_id = StringName(row[0])
		model.display_name = str(row[1]).strip_edges()
		model.chapter_id = StringName(row[2])
		model.mechanics = str(row[3]).strip_edges()
		model.resolution_rule = str(row[4]).strip_edges()
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if encounter_id == &"":
		errors.append("encounter_id 不能为空")
	if display_name.is_empty() or chapter_id == &"":
		errors.append("%s 缺少名称或章节引用" % encounter_id)
	if mechanics.is_empty() or resolution_rule.is_empty():
		errors.append("%s 缺少机制或结算规则" % encounter_id)
	return errors
