extends RefCounted
class_name ChapterSelectController

signal view_model_changed(view_model: ChapterSelectViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)

var current_view_model: ChapterSelectViewModel

var _selected_index: int = 0
var _save_progress: int = 34
var _locked: bool = false


func _init(
	save_summary: Dictionary = {},
	initial_index: int = 0
) -> void:
	_selected_index = initial_index
	var progress_value := float(save_summary.get("progress", 34.0))
	if progress_value > 0.0 and progress_value <= 1.0:
		progress_value *= 100.0
	_save_progress = clampi(int(round(progress_value)), 0, 100)
	current_view_model = _build_view_model()


func select_chapter(index: int) -> void:
	if _locked:
		return
	var chapters := current_view_model.chapters
	if index < 0 or index >= chapters.size():
		return
	if index == _selected_index:
		return
	_selected_index = index
	_publish()


func request_enter_selected() -> void:
	if _locked:
		return
	var selected := current_view_model.selected_chapter
	if not bool(selected.get("unlocked", false)):
		overlay_requested.emit(
			&"message",
			{
				"title": "这段回声尚未开放",
				"body": str(
					selected.get("lock_reason", "继续当前主线后开放。")
				),
			}
		)
		return
	_locked = true
	_publish()
	navigation_requested.emit(
		&"narrative",
		{
			"chapter_id": StringName(selected.get("id", &"prologue")),
			"chapter_index": _selected_index,
			"narrative_index": 0,
		}
	)


func request_back() -> void:
	if not _locked:
		navigation_requested.emit(&"back", {})


func request_help() -> void:
	if not _locked:
		overlay_requested.emit(&"help", {})


func is_locked() -> bool:
	return _locked


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _build_view_model() -> ChapterSelectViewModel:
	return ChapterSelectViewModel.new(
		_selected_index,
		_save_progress,
		_locked
	)
