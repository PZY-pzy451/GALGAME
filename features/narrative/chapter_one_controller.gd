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
				"save_chapter_state": true,
				"chapter_state_update": {
					"story_progress": {
						"chapter_id": "C01",
						"node_id": "C01_COMPLETE",
					},
					"choice_flags": story_flags.duplicate(true),
					"safe_checkpoint": {
						"route": "home",
						"chapter_id": "C01",
						"story_node_id": "C01_COMPLETE",
						"after_battle": false,
						"narrative_index": 0,
					},
					"display_summary": {
						"chapter": "第一章 · 第一声",
						"progress": 100,
						"updated_at": "刚刚",
					},
				},
				"replace": true,
			}
		)
		return true
	return false
