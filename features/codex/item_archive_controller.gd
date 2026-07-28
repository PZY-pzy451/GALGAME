extends RefCounted
class_name ItemArchiveController

signal view_model_changed(view_model: ItemArchiveViewModel)

var current_view_model := ItemArchiveViewModel.new()

var _entries: Array[Dictionary] = []
var _selected_item_id: StringName = &""
var _requested_item_id: StringName = &"ITM-BOOK"
var _state: StringName = &"LOADING"
var _status_message: String = "正在展开众声录…"
var _locked: bool = false


func _init(payload: Dictionary = {}) -> void:
	_requested_item_id = StringName(
		payload.get("selected_item_id", &"ITM-BOOK")
	)
	_load_entries()


func retry_load() -> void:
	if _locked or _state != &"ERROR":
		return
	_state = &"LOADING"
	_status_message = "正在重新读取关键物品…"
	_publish()
	_load_entries()


func select_item(item_id: StringName) -> void:
	if _locked or _state != &"NORMAL":
		return
	for entry: Dictionary in _entries:
		if StringName(entry.get("id", &"")) == item_id:
			if _selected_item_id == item_id:
				return
			_selected_item_id = item_id
			_publish()
			return


func _load_entries() -> void:
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		_set_load_error(payload.get("errors", []))
		return
	var chapter_labels := _chapter_labels(
		payload.get("chapters", [])
	)
	_entries.clear()
	var items_value: Variant = payload.get("items", [])
	if items_value is Array:
		for item_value: Variant in items_value:
			if not item_value is ItemData:
				continue
			var item := item_value as ItemData
			if (
				item.sellable
				or item.dismantlable
				or item.extractable
				or item.related_chapter_ids.is_empty()
			):
				_state = &"ERROR"
				_status_message = (
					"关键物品规则校验失败：%s"
					% item.item_id
				)
				_publish()
				return
			var entry := ItemCodexEntryViewModel.new(
				item,
				chapter_labels
			)
			_entries.append(entry.to_dictionary())
	if _entries.is_empty():
		_state = &"ERROR"
		_status_message = "众声录中没有可显示的关键物品。"
		_publish()
		return
	_selected_item_id = (
		_requested_item_id
		if _has_entry(_requested_item_id)
		else StringName(_entries[0].get("id", &""))
	)
	_state = &"NORMAL"
	_status_message = "共 %d 件不可交易关键物品" % (
		_entries.size()
	)
	_publish()


func _set_load_error(errors_value: Variant) -> void:
	_entries.clear()
	_selected_item_id = &""
	_state = &"ERROR"
	var first_error := "未知内容错误"
	if errors_value is Array and not errors_value.is_empty():
		first_error = str(errors_value[0])
	_status_message = "众声录读取失败：%s" % first_error
	_publish()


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


func _has_entry(item_id: StringName) -> bool:
	for entry: Dictionary in _entries:
		if StringName(entry.get("id", &"")) == item_id:
			return true
	return false


func _selected_entry() -> Dictionary:
	for entry: Dictionary in _entries:
		if (
			StringName(entry.get("id", &""))
			== _selected_item_id
		):
			return entry.duplicate(true)
	return {}


func _publish() -> void:
	current_view_model = ItemArchiveViewModel.new(
		_state,
		_status_message,
		_entries,
		_selected_item_id,
		_selected_entry(),
		_locked
	)
	view_model_changed.emit(current_view_model)
