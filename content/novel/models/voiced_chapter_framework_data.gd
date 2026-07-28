extends ChapterFrameworkData
class_name VoicedChapterFrameworkData

const VALID_VOICING_STAGES: Array[StringName] = [
	&"G",
	&"Z",
	&"D",
	&"B_P",
	&"COMPREHENSIVE",
	&"SENTENCE_REVIEW",
]

@export var voicing_stage: StringName = &""
@export var voiced_kana: PackedStringArray = []
var deletion_state: GlobalDeletionState


static func from_dictionary(
	data: Dictionary
) -> VoicedChapterFrameworkData:
	var model := VoicedChapterFrameworkData.new()
	model.load_dictionary(data)
	model.voicing_stage = StringName(
		data.get("voicing_stage", "")
	)
	var kana_value: Variant = data.get("voiced_kana", [])
	if kana_value is Array:
		for entry: Variant in kana_value:
			model.voiced_kana.append(str(entry))
	var deletion_value: Variant = data.get(
		"white_bell_deletion",
		{}
	)
	if deletion_value is Dictionary:
		model.deletion_state = GlobalDeletionState.from_dictionary(
			model.chapter_id,
			deletion_value as Dictionary
		)
	return model


func validation_errors() -> Array[String]:
	var errors := super.validation_errors()
	if not scene_path.begins_with(
		"res://features/story/scenes/voiced/"
	):
		errors.append("%s 的场景不在众声篇目录" % chapter_id)
	if voicing_stage not in VALID_VOICING_STAGES:
		errors.append("%s 的浊音阶段无效" % chapter_id)
	if voiced_kana.is_empty():
		errors.append("%s 缺少浊音或句子复习数据" % chapter_id)
	var seen: Dictionary = {}
	for kana: String in voiced_kana:
		if kana.strip_edges().is_empty():
			errors.append("%s 包含空浊音数据" % chapter_id)
		elif seen.has(kana):
			errors.append("%s 包含重复浊音数据 %s" % [chapter_id, kana])
		seen[kana] = true
	if deletion_state == null:
		errors.append("%s 缺少白钟删除状态" % chapter_id)
	else:
		for error: String in deletion_state.validation_errors():
			errors.append(error)
	return errors
