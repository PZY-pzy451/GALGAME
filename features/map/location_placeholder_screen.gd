extends ScreenBase
class_name LocationPlaceholderScreen

@export var location_id: StringName = &"LOC-START"

var view: LocationPlaceholderView
var controller: LocationPlaceholderController


func _background_variant() -> int:
	return 1


func _focus_default() -> void:
	if view != null:
		view.focus_default()
		return
	super._focus_default()


func _build(root: Control) -> void:
	var payload_value: Variant = get_meta(
		"route_payload",
		{}
	)
	var payload: Dictionary = (
		(payload_value as Dictionary).duplicate(true)
		if payload_value is Dictionary
		else {}
	)
	if not payload.has("location_id"):
		payload["location_id"] = location_id
	view = LocationPlaceholderView.new()
	view.name = "LocationPlaceholderView"
	root.add_child(view)
	UIFactory.full_rect(view)
	controller = LocationPlaceholderController.new(payload)
	controller.view_model_changed.connect(
		_on_view_model_changed
	)
	view.back_requested.connect(
		func() -> void: emit_navigation(&"back")
	)
	view.map_requested.connect(_request_map)
	view.chapter_selected.connect(
		controller.select_chapter
	)
	retry_requested.connect(controller.retry_load)
	_on_view_model_changed(controller.current_view_model)


func _on_view_model_changed(
	view_model: LocationPlaceholderViewModel
) -> void:
	view.apply_view_model(view_model)
	set_ui_state(
		view_model.state,
		view_model.status_message
	)


func _request_map() -> void:
	emit_overlay(
		&"location_map",
		{
			"selected_location_id": StringName(
				controller.current_view_model.location.get(
					"id",
					location_id
				)
			),
		}
	)
