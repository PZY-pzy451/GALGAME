extends ChapterStoryController
class_name ChapterOneController


func _init(
	payload: Dictionary = {},
	typing_speed: float = DEFAULT_TYPING_SPEED
) -> void:
	super(
		payload,
		typing_speed,
		&"C01",
		ChapterOneStoryLoader.new(),
		&"chapter"
	)


func _handle_special_effects(effects: Dictionary) -> bool:
	if bool(effects.get("start_c01_battle", false)):
		if not _lock_for_navigation():
			return true
		navigation_requested.emit(
			&"battle",
			{
				"chapter_id": &"C01",
				"encounter_id": &"ENC-01",
				"story_node_id": &"C01_AFTER_BATTLE",
				"story_flags": story_flags.duplicate(true),
				"replace": true,
			}
		)
		return true
	if bool(effects.get("complete_c01", false)):
		if not _lock_for_navigation():
			return true
		toast_requested.emit("第一章纵向切片完成", &"success")
		navigation_requested.emit(
			&"home",
			{
				"chapter_id": &"C01",
				"story_node_id": &"C01_COMPLETE",
				"story_flags": story_flags.duplicate(true),
				"replace": true,
			}
		)
		return true
	return false
