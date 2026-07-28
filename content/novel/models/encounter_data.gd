extends Resource
class_name EncounterData

@export var encounter_id: StringName = &""
@export var display_name: String = ""
@export var chapter_id: StringName = &""
@export_multiline var goal: String = ""
@export_multiline var mechanics: String = ""
@export var phases: Array[EncounterPhaseData] = []
@export_multiline var resolution_rule: String = ""
@export var settlement_requests: PackedStringArray = []


static func from_dictionary(data: Dictionary) -> EncounterData:
	var model := EncounterData.new()
	model.encounter_id = StringName(data.get("id", ""))
	model.display_name = str(data.get("name", "")).strip_edges()
	model.chapter_id = StringName(data.get("chapter_id", ""))
	model.goal = str(data.get("goal", "")).strip_edges()
	model.mechanics = str(data.get("mechanics", "")).strip_edges()
	var phases_value: Variant = data.get("phases", [])
	if phases_value is Array:
		for phase_value: Variant in phases_value:
			if phase_value is Dictionary:
				model.phases.append(
					EncounterPhaseData.from_dictionary(
						phase_value as Dictionary
					)
				)
	model.resolution_rule = str(
		data.get("resolution_rule", "")
	).strip_edges()
	model.settlement_requests = _packed_strings(
		data.get("settlement_requests", [])
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if encounter_id == &"":
		errors.append("encounter_id 不能为空")
	if display_name.is_empty() or chapter_id == &"":
		errors.append("%s 缺少名称或章节引用" % encounter_id)
	if goal.is_empty():
		errors.append("%s 缺少遭遇目标" % encounter_id)
	if mechanics.is_empty():
		errors.append("%s 缺少机制摘要" % encounter_id)
	if phases.is_empty():
		errors.append("%s 缺少遭遇阶段" % encounter_id)
	var seen_phases: Dictionary = {}
	for phase: EncounterPhaseData in phases:
		for error: String in phase.validation_errors():
			errors.append("%s: %s" % [encounter_id, error])
		if seen_phases.has(phase.phase_id):
			errors.append(
				"%s 重复阶段 ID %s"
				% [encounter_id, phase.phase_id]
			)
		seen_phases[phase.phase_id] = true
	if resolution_rule.is_empty():
		errors.append("%s 缺少结算规则" % encounter_id)
	if settlement_requests.is_empty():
		errors.append("%s 缺少结算演出请求" % encounter_id)
	var seen_settlement_requests: Dictionary = {}
	for request: String in settlement_requests:
		if request.is_empty():
			errors.append("%s 的结算演出请求不能为空" % encounter_id)
		elif seen_settlement_requests.has(request):
			errors.append(
				"%s 重复结算演出请求 %s"
				% [encounter_id, request]
			)
		seen_settlement_requests[request] = true
	return errors


func flattened_presentation_requests() -> PackedStringArray:
	var result := PackedStringArray()
	for phase: EncounterPhaseData in phases:
		for request: String in phase.presentation_requests:
			if request not in result:
				result.append(request)
	return result


static func _packed_strings(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry).strip_edges())
	return result
