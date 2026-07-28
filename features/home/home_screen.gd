extends ScreenBase

const HOME_VIEW_SCENE := preload(
	"res://features/home/home_view.tscn"
)

var view: HomeView
var controller: HomeController


func _background_variant() -> int:
	return 2


func _focus_default() -> void:
	if view != null and view.continue_story_button != null:
		view.continue_story_button.grab_focus()
		return
	super._focus_default()


func _build(root: Control) -> void:
	view = HOME_VIEW_SCENE.instantiate() as HomeView
	root.add_child(view)
	UIFactory.full_rect(view)

	controller = HomeController.new(
		SaveService.summary(),
		SaveService.current_status,
		SaveService.last_error_message,
		SaveService.relationship_state()
	)
	controller.view_model_changed.connect(view.apply_view_model)
	controller.navigation_requested.connect(_on_navigation_requested)
	controller.overlay_requested.connect(_on_overlay_requested)
	controller.save_retry_requested.connect(
		func() -> void: retry_requested.emit()
	)

	view.profile_requested.connect(controller.request_profile)
	view.announcement_requested.connect(
		controller.request_overlay.bind(&"announcement")
	)
	view.help_requested.connect(
		controller.request_overlay.bind(&"help")
	)
	view.settings_requested.connect(
		controller.request_overlay.bind(&"settings")
	)
	view.return_title_requested.connect(
		controller.request_return_title
	)
	view.continue_story_requested.connect(
		controller.request_continue_story
	)
	view.start_review_requested.connect(controller.request_review)
	view.vocabulary_requested.connect(
		controller.request_vocabulary
	)
	view.character_interaction_requested.connect(
		controller.request_companion
	)
	view.status_detail_requested.connect(
		controller.request_status_detail
	)
	view.home_tab_requested.connect(controller.request_tab)
	view.save_retry_requested.connect(
		controller.request_save_retry
	)

	SaveService.save_state_changed.connect(
		controller.refresh_save_state
	)
	SaveService.save_status_changed.connect(
		_on_save_status_changed
	)
	view.apply_view_model(controller.current_view_model)


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	emit_navigation(route, payload)


func _on_overlay_requested(
	kind: StringName,
	payload: Dictionary
) -> void:
	emit_overlay(kind, payload)


func _on_save_status_changed(status: StringName) -> void:
	controller.refresh_save_status(
		status,
		SaveService.last_error_message
	)
