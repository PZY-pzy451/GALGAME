extends ChapterStoryController
class_name PrologueController


func _init(
	payload: Dictionary = {},
	typing_speed: float = DEFAULT_TYPING_SPEED
) -> void:
	super(
		payload,
		typing_speed,
		&"P00",
		PrologueStoryLoader.new(),
		&"prologue"
	)


func _handle_special_effects(effects: Dictionary) -> bool:
	if not bool(effects.get("complete_prologue", false)):
		return false
	if not _lock_for_navigation():
		return true
	toast_requested.emit("序章安全节点正在保存", &"success")
	navigation_requested.emit(
		&"c01_story",
		{
			"chapter_id": &"C01",
			"source_chapter_id": chapter_id,
			"story_node_id": &"C01_FOREST_LANDING",
			"safe_node": &"C01_FOREST_LANDING",
			"story_flags": story_flags.duplicate(true),
			"save_prologue": true,
			"replace": true,
		}
	)
	return true
