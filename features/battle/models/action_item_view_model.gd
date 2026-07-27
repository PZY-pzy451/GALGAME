extends RefCounted
class_name ActionItemViewModel

var item_id: StringName
var display_name: String
var icon: Texture2D
var cost := 0
var short_description: String
var is_enabled := true
var disabled_reason: String
var is_selected := false
var queue_index := -1
var detail_payload: Variant


static func from_dictionary(data: Dictionary) -> ActionItemViewModel:
	var model := ActionItemViewModel.new()
	model.item_id = StringName(data.get("item_id", ""))
	model.display_name = data.get("display_name", "未命名行动")
	model.cost = int(data.get("cost", 0))
	model.short_description = data.get("short_description", "")
	model.is_enabled = bool(data.get("is_enabled", true))
	model.disabled_reason = data.get("disabled_reason", "")
	model.is_selected = bool(data.get("is_selected", false))
	model.queue_index = int(data.get("queue_index", -1))
	model.detail_payload = data.get("detail_payload", {})
	return model
