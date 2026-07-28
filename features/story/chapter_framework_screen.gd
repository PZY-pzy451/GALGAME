extends ScreenBase
class_name ChapterFrameworkScreen

@export var chapter_id: StringName = &"C02"

var view: ChapterFrameworkView
var controller: ChapterFrameworkController
var wait_overlay: WaitConsentOverlay
var silent_overlay: SilentModeOverlay


func _background_variant() -> int:
	return 2


func _focus_default() -> void:
	if silent_overlay != null and silent_overlay.visible:
		silent_overlay.call_deferred("_focus_default")
		return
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
	view.silent_mode_requested.connect(
		controller.request_silent_mode
	)
	view.failure_record_save_requested.connect(
		controller.request_save_failure_record
	)
	view.failure_records_read_requested.connect(
		controller.request_read_failure_records
	)
	view.failure_record_retry_requested.connect(
		controller.retry_failure_record_save
	)
	view.ending_complete_c16_requested.connect(
		controller.request_complete_c16_ending
	)
	view.ending_wait_requested.connect(
		controller.request_wait_at_final_light
	)
	view.ending_close_book_requested.connect(
		controller.request_close_book
	)
	view.ending_chapter_replay_requested.connect(
		controller.request_chapter_replay
	)
	view.ending_free_review_requested.connect(
		controller.request_free_review
	)
	view.ending_new_game_plus_requested.connect(
		controller.request_new_game_plus
	)
	view.ending_blank_label_submitted.connect(
		controller.request_save_blank_label
	)
	view.ending_retry_requested.connect(
		controller.retry_ending_save
	)
	controller.silent_mode_requested.connect(
		_on_silent_mode_requested
	)
	wait_overlay = WaitConsentOverlay.new()
	wait_overlay.name = "ChapterWaitConsentOverlay"
	root.add_child(wait_overlay)
	wait_overlay.closed.connect(
		func() -> void: view.focus_default()
	)
	silent_overlay = SilentModeOverlay.new()
	silent_overlay.name = "ChapterSilentModeOverlay"
	root.add_child(silent_overlay)
	silent_overlay.dismissed.connect(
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


func _on_silent_mode_requested(mode: Dictionary) -> void:
	silent_overlay.present(mode)
