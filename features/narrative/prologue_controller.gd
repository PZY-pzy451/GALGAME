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
			"save_chapter_state": true,
			"chapter_state_update": {
				"story_progress": {
					"chapter_id": "P00",
					"node_id": str(current_node_id),
				},
				"choice_flags": story_flags.duplicate(true),
				"learning_progress": {
					"learned_count": 3,
					"units": {
						"P00_LEARN": {
							"completed_steps": 1,
							"total_steps": 1,
						},
					},
				},
				"safe_checkpoint": {
					"route": "c01_story",
					"chapter_id": "C01",
					"story_node_id": "C01_FOREST_LANDING",
					"after_battle": false,
					"narrative_index": 0,
				},
				"display_summary": {
					"chapter": "第一章 · 第一声",
					"progress": 0,
					"updated_at": "刚刚",
				},
			},
			"save_prologue": true,
			"replace": true,
		}
	)
	return true
