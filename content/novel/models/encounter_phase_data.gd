extends Resource
class_name EncounterPhaseData

@export var phase_id: StringName = &""
@export var display_name: String = ""
@export_multiline var objective: String = ""
@export var presentation_requests: PackedStringArray = []
@export_multiline var completion_condition: String = ""


static func from_dictionary(data: Dictionary) -> EncounterPhaseData:
	var model := EncounterPhaseData.new()
	model.phase_id = StringName(data.get("phase_id", ""))
	model.display_name = str(
		data.get("name", "")
	).strip_edges()
	model.objective = str(
		data.get("objective", "")
	).strip_edges()
	model.presentation_requests = _packed_strings(
		data.get("presentation_requests", [])
	)
	model.completion_condition = str(
		data.get("completion_condition", "")
	).strip_edges()
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if phase_id == &"":
		errors.append("phase_id 不能为空")
	if display_name.is_empty():
		errors.append("%s 缺少阶段名称" % phase_id)
	if objective.is_empty():
		errors.append("%s 缺少阶段目标" % phase_id)
	if presentation_requests.is_empty():
		errors.append("%s 缺少演出请求" % phase_id)
	if completion_condition.is_empty():
		errors.append("%s 缺少完成条件" % phase_id)
	var seen_requests: Dictionary = {}
	for request: String in presentation_requests:
		if request.is_empty():
			errors.append("%s 的演出请求不能为空" % phase_id)
		elif seen_requests.has(request):
			errors.append(
				"%s 重复演出请求 %s" % [phase_id, request]
			)
		seen_requests[request] = true
	return errors


static func _packed_strings(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry).strip_edges())
	return result
