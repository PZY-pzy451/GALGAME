extends ScreenBase

const MAIN_MENU_VIEW_SCENE := preload(
	"res://app/main_menu/main_menu_view.tscn"
)

var view: MainMenuView
var controller: MainMenuController


func _background_variant() -> int:
	return 1


func _build(root: Control) -> void:
	view = MAIN_MENU_VIEW_SCENE.instantiate() as MainMenuView
	root.add_child(view)
	UIFactory.full_rect(view)

	controller = MainMenuController.new(
		SaveService.has_save(),
		SaveService.summary(),
		SaveService.resume_target()
	)
	controller.view_model_changed.connect(view.apply_view_model)
	controller.navigation_requested.connect(_on_navigation_requested)
	controller.overlay_requested.connect(_on_overlay_requested)

	view.new_journey_requested.connect(controller.request_new_journey)
	view.continue_requested.connect(controller.request_continue)
	view.settings_requested.connect(controller.request_settings)
	view.guide_requested.connect(controller.request_guide)
	view.announcement_requested.connect(controller.request_announcement)
	view.help_requested.connect(controller.request_help)
	view.save_summary_opened.connect(controller.request_save_summary)
	view.kana_preview_selected.connect(controller.select_kana_preview)
	SaveService.save_state_changed.connect(
		func(has_save: bool, summary: Dictionary) -> void:
			controller.refresh_save_state(
				has_save,
				summary,
				SaveService.resume_target()
			)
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


func set_save_operation_locked(locked: bool) -> void:
	controller.set_navigation_locked(locked)
