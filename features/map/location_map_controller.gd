extends RefCounted
class_name LocationMapController

signal view_model_changed(view_model: LocationMapViewModel)
signal chapter_entry_requested(payload: Dictionary)

var current_view_model := LocationMapViewModel.new()

var _entries: Array[Dictionary] = []
var _selected_location_id: StringName = &""
var _requested_location_id: StringName = &"LOC-START"
var _state: StringName = &"LOADING"
var _status_message: String = "正在展开地点地图…"
var _locked: bool = false


func _init(payload: Dictionary = {}) -> void:
	_requested_location_id = StringName(
		payload.get("selected_location_id", &"LOC-START")
	)
	_load_entries()


func retry_load() -> void:
	if _locked or _state != &"ERROR":
		return
	_state = &"LOADING"
	_status_message = "正在重新读取地点与章节入口…"
	_publish()
	_load_entries()


func select_location(location_id: StringName) -> void:
	if _locked or _state != &"NORMAL":
		return
	if location_id == _selected_location_id:
		return
	if not _has_location(location_id):
		return
	_selected_location_id = location_id
	_publish()


func request_chapter_entry(
	location_id: StringName,
	chapter_id: StringName
) -> void:
	if _locked or _state != &"NORMAL":
		return
	var entry := _entry_for(location_id)
	if entry.is_empty():
		return
	var chapter_ids_value: Variant = entry.get(
		"chapter_ids",
		[]
	)
	if not chapter_ids_value is Array:
		return
	if chapter_id not in (chapter_ids_value as Array):
		return
	chapter_entry_requested.emit(
		{
			"location_id": location_id,
			"chapter_id": chapter_id,
			"scene_path": str(
				entry.get("scene_path", "")
			),
			"source": &"location_map",
		}
	)


func _load_entries() -> void:
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		_set_load_error(payload.get("errors", []))
		return
	var chapter_labels := _chapter_labels(
		payload.get("chapters", [])
	)
	_entries.clear()
	var locations_value: Variant = payload.get("locations", [])
	if locations_value is Array:
		for location_value: Variant in locations_value:
			if not location_value is LocationData:
				continue
			var location := location_value as LocationData
			if (
				location.chapter_ids.is_empty()
				or location.placeholder_scene_path.is_empty()
			):
				_state = &"ERROR"
				_status_message = (
					"地点关联校验失败：%s"
					% location.location_id
				)
				_publish()
				return
			_entries.append(
				_entry_dictionary(location, chapter_labels)
			)
	if _entries.is_empty():
		_state = &"ERROR"
		_status_message = "地点地图中没有可显示的区域。"
		_publish()
		return
	_selected_location_id = (
		_requested_location_id
		if _has_location(_requested_location_id)
		else StringName(_entries[0].get("id", &""))
	)
	_state = &"NORMAL"
	_status_message = (
		"共 %d 个地点 · 章节入口可重复抵达"
		% _entries.size()
	)
	_publish()


func _entry_dictionary(
	location: LocationData,
	chapter_labels: Dictionary
) -> Dictionary:
	var labels: Array[String] = []
	for chapter_id: StringName in location.chapter_ids:
		labels.append(
			"%s · %s"
			% [
				chapter_id,
				str(chapter_labels.get(chapter_id, chapter_id)),
			]
		)
	return {
		"id": location.location_id,
		"name": location.display_name,
		"chapter_reference": location.chapter_reference,
		"chapter_ids": location.chapter_ids.duplicate(),
		"chapter_labels": labels,
		"role": location.narrative_role,
		"scene_path": location.placeholder_scene_path,
		"entry_count": location.chapter_ids.size(),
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


func _set_load_error(errors_value: Variant) -> void:
	_entries.clear()
	_selected_location_id = &""
	_state = &"ERROR"
	var first_error := "未知内容错误"
	if errors_value is Array and not errors_value.is_empty():
		first_error = str(errors_value[0])
	_status_message = "地点地图读取失败：%s" % first_error
	_publish()


func _has_location(location_id: StringName) -> bool:
	return not _entry_for(location_id).is_empty()


func _entry_for(location_id: StringName) -> Dictionary:
	for entry: Dictionary in _entries:
		if StringName(entry.get("id", &"")) == location_id:
			return entry.duplicate(true)
	return {}


func _publish() -> void:
	current_view_model = LocationMapViewModel.new(
		_state,
		_status_message,
		_entries,
		_selected_location_id,
		_entry_for(_selected_location_id),
		_locked
	)
	view_model_changed.emit(current_view_model)
