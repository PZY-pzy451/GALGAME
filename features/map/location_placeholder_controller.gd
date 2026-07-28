extends RefCounted
class_name LocationPlaceholderController

signal view_model_changed(
	view_model: LocationPlaceholderViewModel
)

var current_view_model := LocationPlaceholderViewModel.new()

var _requested_location_id: StringName
var _selected_chapter_id: StringName
var _location: Dictionary = {}
var _state: StringName = &"LOADING"
var _status_message: String = "正在抵达地点…"
var _locked: bool = false


func _init(payload: Dictionary = {}) -> void:
	_requested_location_id = StringName(
		payload.get("location_id", &"LOC-START")
	)
	_selected_chapter_id = StringName(
		payload.get("chapter_id", &"")
	)
	_load_location()


func retry_load() -> void:
	if _locked or _state != &"ERROR":
		return
	_state = &"LOADING"
	_status_message = "正在重新读取地点…"
	_publish()
	_load_location()


func select_chapter(chapter_id: StringName) -> void:
	if _locked or _state != &"NORMAL":
		return
	var chapter_ids_value: Variant = _location.get(
		"chapter_ids",
		[]
	)
	if (
		not chapter_ids_value is Array
		or chapter_id not in (chapter_ids_value as Array)
		or chapter_id == _selected_chapter_id
	):
		return
	_selected_chapter_id = chapter_id
	_publish()


func _load_location() -> void:
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		_set_error(payload.get("errors", []))
		return
	var chapter_labels := _chapter_labels(
		payload.get("chapters", [])
	)
	var locations_value: Variant = payload.get("locations", [])
	if locations_value is Array:
		for location_value: Variant in locations_value:
			if not location_value is LocationData:
				continue
			var location := location_value as LocationData
			if location.location_id != _requested_location_id:
				continue
			_location = _entry_dictionary(
				location,
				chapter_labels
			)
			if (
				_selected_chapter_id
				not in location.chapter_ids
			):
				_selected_chapter_id = location.chapter_ids[0]
			_state = &"NORMAL"
			_status_message = "地点占位场景已就绪"
			_publish()
			return
	_state = &"ERROR"
	_status_message = (
		"未知地点：%s" % _requested_location_id
	)
	_publish()


func _entry_dictionary(
	location: LocationData,
	chapter_labels: Dictionary
) -> Dictionary:
	var labels: Dictionary = {}
	for chapter_id: StringName in location.chapter_ids:
		labels[chapter_id] = str(
			chapter_labels.get(chapter_id, chapter_id)
		)
	return {
		"id": location.location_id,
		"name": location.display_name,
		"chapter_reference": location.chapter_reference,
		"chapter_ids": location.chapter_ids.duplicate(),
		"chapter_labels": labels,
		"role": location.narrative_role,
		"scene_path": location.placeholder_scene_path,
	}


func _chapter_labels(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if value is Array:
		for chapter_value: Variant in value:
			if chapter_value is ChapterContentData:
				var chapter := (
					chapter_value as ChapterContentData
				)
				result[chapter.chapter_id] = (
					chapter.source_chapter
				)
	return result


func _set_error(errors_value: Variant) -> void:
	_location.clear()
	_state = &"ERROR"
	var first_error := "未知内容错误"
	if errors_value is Array and not errors_value.is_empty():
		first_error = str(errors_value[0])
	_status_message = "地点读取失败：%s" % first_error
	_publish()


func _publish() -> void:
	current_view_model = LocationPlaceholderViewModel.new(
		_state,
		_status_message,
		_location,
		_selected_chapter_id,
		_locked
	)
	view_model_changed.emit(current_view_model)
