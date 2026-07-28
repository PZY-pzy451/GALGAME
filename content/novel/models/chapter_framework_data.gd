extends Resource
class_name ChapterFrameworkData

@export var chapter_id: StringName = &""
@export var scene_path: String = ""
@export var previous_chapter_id: StringName = &""
@export var next_chapter_id: StringName = &""
@export var mock_status: StringName = &"FRAMEWORK_READY"
@export var mock_checkpoint_id: StringName = &""
@export_range(0, 100, 1) var mock_story_progress: int = 0
@export var mock_encounter_state: StringName = &"CONFIGURED"
@export var mock_learning_state: StringName = &"CONFIGURED"


static func from_dictionary(data: Dictionary) -> ChapterFrameworkData:
	var model := ChapterFrameworkData.new()
	model.load_dictionary(data)
	return model


func load_dictionary(data: Dictionary) -> void:
	chapter_id = StringName(data.get("chapter_id", ""))
	scene_path = str(data.get("scene_path", "")).strip_edges()
	previous_chapter_id = StringName(
		data.get("previous_chapter_id", "")
	)
	next_chapter_id = StringName(
		data.get("next_chapter_id", "")
	)
	mock_status = StringName(
		data.get("mock_status", "FRAMEWORK_READY")
	)
	mock_checkpoint_id = StringName(
		data.get("mock_checkpoint_id", "")
	)
	mock_story_progress = int(
		data.get("mock_story_progress", 0)
	)
	mock_encounter_state = StringName(
		data.get("mock_encounter_state", "CONFIGURED")
	)
	mock_learning_state = StringName(
		data.get("mock_learning_state", "CONFIGURED")
	)


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if chapter_id == &"":
		errors.append("chapter_id 不能为空")
	if scene_path.is_empty():
		errors.append("%s 缺少 scene_path" % chapter_id)
	elif (
		not scene_path.begins_with(
			"res://features/story/scenes/seion/"
		)
		and not scene_path.begins_with(
			"res://features/story/scenes/voiced/"
		)
	):
		errors.append("%s 的场景不在章节框架目录" % chapter_id)
	if mock_status != &"FRAMEWORK_READY":
		errors.append("%s 的 Mock 状态必须为 FRAMEWORK_READY" % chapter_id)
	if mock_checkpoint_id == &"":
		errors.append("%s 缺少 Mock 起始检查点" % chapter_id)
	if mock_story_progress < 0 or mock_story_progress > 100:
		errors.append("%s 的 Mock 剧情进度越界" % chapter_id)
	if mock_encounter_state not in [
		&"CONFIGURED",
		&"NOT_APPLICABLE",
	]:
		errors.append(
			"%s 的遭遇配置状态无效" % chapter_id
		)
	if mock_learning_state != &"CONFIGURED":
		errors.append("%s 的学习映射必须为 CONFIGURED" % chapter_id)
	return errors
