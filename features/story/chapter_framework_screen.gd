extends ScreenBase
class_name ChapterFrameworkScreen

@export var chapter_id: StringName = &"C02"

var view: ChapterFrameworkView
var controller: ChapterFrameworkController
var wait_overlay: WaitConsentOverlay


func _background_variant() -> int:
	return 2


func _focus_default() -> void:
	if wait_overlay != null and wait_overlay.visible:
		wait_overlay.call_deferred("_focus_default")
		return
	if view != null:
		view.focus_default()
		return
	super._focus_default()


func _build(root: Control) -> void:
	var payload_value: Variant = get_meta("route_payload", {})
	var payload: Dictionary = (
		(payload_value as Dictionary).duplicate(true)
		if payload_value is Dictionary
		else {}
	)
	if not payload.has("chapter_id"):
		payload["chapter_id"] = chapter_id
	view = ChapterFrameworkView.new()
	view.name = "ChapterFrameworkView"
	root.add_child(view)
	UIFactory.full_rect(view)
	controller = ChapterFrameworkController.new(
		payload,
		chapter_id
	)
	controller.view_model_changed.connect(
		_on_view_model_changed
	)
	controller.navigation_requested.connect(
		_on_navigation_requested
	)
	view.back_requested.connect(controller.request_back)
	view.catalog_requested.connect(controller.request_catalog)
	view.previous_requested.connect(
		controller.request_previous
	)
	view.next_requested.connect(controller.request_next)
	view.wait_interaction_requested.connect(
		controller.request_wait_interaction
	)
	controller.wait_interaction_requested.connect(
		_on_wait_interaction_requested
	)
	wait_overlay = WaitConsentOverlay.new()
	wait_overlay.name = "ChapterWaitConsentOverlay"
	root.add_child(wait_overlay)
	wait_overlay.closed.connect(
		func() -> void: view.focus_default()
	)
	retry_requested.connect(controller.retry_load)
	_on_view_model_changed(controller.current_view_model)


func _on_view_model_changed(
	view_model: ChapterFrameworkViewModel
) -> void:
	view.apply_view_model(view_model)
	set_ui_state(
		view_model.state,
		view_model.status_message
	)


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	emit_navigation(route, payload)


func _on_wait_interaction_requested(
	interaction: Dictionary
) -> void:
	wait_overlay.present_interaction(interaction)
