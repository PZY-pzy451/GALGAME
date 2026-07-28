extends RefCounted
class_name ChapterSelectViewModel

var chapters: Array[Dictionary]
var selected_index: int
var selected_chapter: Dictionary
var locked: bool
var replay_mode: bool


func _init(
	chapters_value: Array[Dictionary] = [],
	selected_index_value: int = 0,
	locked_value: bool = false,
	replay_mode_value: bool = false
) -> void:
	chapters = _duplicate_chapters(chapters_value)
	if chapters.is_empty():
		selected_index = 0
		selected_chapter = {}
	else:
		selected_index = clampi(
			selected_index_value,
			0,
			chapters.size() - 1
		)
		selected_chapter = chapters[selected_index].duplicate(
			true
		)
	locked = locked_value
	replay_mode = replay_mode_value


func _duplicate_chapters(
	source: Array[Dictionary]
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for chapter: Dictionary in source:
		result.append(chapter.duplicate(true))
	return result
