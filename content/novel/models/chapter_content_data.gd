extends Resource
class_name ChapterContentData

@export var chapter_id: StringName = &""
@export var source_chapter: String = ""
@export var source_pages: String = ""
@export var release_arc: StringName = &""
@export var duration: String = ""
@export var location: String = ""
@export var location_ids: Array[StringName] = []
@export_multiline var core: String = ""
@export_multiline var goal: String = ""
@export_multiline var learning_focus: String = ""
@export var vocabulary: Array[String] = []
@export var cast: Array[String] = []
@export_multiline var encounter_summary: String = ""
@export var story_nodes: Array[StoryNodeData] = []
@export var learning_units: Array[LearningUnitData] = []
@export var encounters: Array[EncounterData] = []
@export var reward_item_ids: Array[StringName] = []
@export var save_checkpoint_ids: Array[StringName] = []
@export var completion_flags: Array[StringName] = []
@export var story_item_names: Array[String] = []
@export var chapter_choices: Array[String] = []
@export var rewards: Array[String] = []
@export_multiline var acceptance: String = ""


static func from_dictionary(data: Dictionary) -> ChapterContentData:
	var model := ChapterContentData.new()
	model.chapter_id = StringName(data.get("id", ""))
	model.source_chapter = str(data.get("title", "")).strip_edges()
	model.source_pages = str(data.get("pages", "")).strip_edges()
	model.release_arc = StringName(data.get("arc", ""))
	model.duration = str(data.get("duration", "")).strip_edges()
	model.location = str(data.get("location", "")).strip_edges()
	model.core = str(data.get("core", "")).strip_edges()
	model.goal = str(data.get("goal", "")).strip_edges()
	model.learning_focus = str(data.get("learn", "")).strip_edges()
	model.vocabulary = _string_array(data.get("vocab", []))
	model.cast = _string_array(data.get("cast", []))
	model.encounter_summary = str(
		data.get("encounter", "")
	).strip_edges()
	model.story_item_names = _string_array(data.get("items", []))
	model.chapter_choices = _string_array(data.get("choices", []))
	model.rewards = _string_array(data.get("rewards", []))
	model.completion_flags = _string_name_array(
		data.get("flags", [])
	)
	model.acceptance = str(data.get("acceptance", "")).strip_edges()
	var flow := _string_array(data.get("flow", []))
	for index: int in range(flow.size()):
		model.story_nodes.append(
			StoryNodeData.from_flow(
				model.chapter_id,
				index,
				flow[index],
				flow.size()
			)
		)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if chapter_id == &"":
		errors.append("chapter_id 不能为空")
	if source_chapter.is_empty():
		errors.append("%s 缺少章节标题" % chapter_id)
	if source_pages.is_empty():
		errors.append("%s 缺少源页码" % chapter_id)
	if release_arc == &"":
		errors.append("%s 缺少发行篇章" % chapter_id)
	if core.is_empty() or goal.is_empty():
		errors.append("%s 缺少核心情节或玩家目标" % chapter_id)
	if story_nodes.is_empty():
		errors.append("%s 没有剧情节点" % chapter_id)
	if completion_flags.is_empty():
		errors.append("%s 没有完成旗标" % chapter_id)
	for node: StoryNodeData in story_nodes:
		for error: String in node.validation_errors():
			errors.append("%s: %s" % [chapter_id, error])
	return errors


static func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry))
	return result


static func _string_name_array(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if value is Array:
		for entry: Variant in value:
			result.append(StringName(entry))
	return result
