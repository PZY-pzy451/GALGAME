extends RefCounted
class_name ChapterFrameworkViewModel

var state: StringName
var status_message: String
var chapter: Dictionary
var input_locked: bool


func _init(
	p_state: StringName = &"LOADING",
	p_status_message: String = "正在读取章节框架…",
	p_chapter: Dictionary = {},
	p_input_locked: bool = false
) -> void:
	state = p_state
	status_message = p_status_message
	chapter = p_chapter.duplicate(true)
	input_locked = p_input_locked
