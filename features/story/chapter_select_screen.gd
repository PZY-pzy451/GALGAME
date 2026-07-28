extends ScreenBase

const CHAPTER_VIEW_SCENE := preload(
	"res://features/story/chapter_select_view.tscn"
)

var view: ChapterSelectView
var controller: ChapterSelectController


func _background_variant() -> int:
	return 0


func _focus_default() -> void:
	if view != null:
		view.focus_selected_chapter()
		return
	super._focus_default()


func _build(root: Control) -> void:
	var payload: Dictionary = get_meta("route_payload", {})
	view = CHAPTER_VIEW_SCENE.instantiate() as ChapterSelectView
	root.add_child(view)
	UIFactory.full_rect(view)
	controller = ChapterSelectController.new(
		SaveService.summary(),
		int(payload.get("chapter_index", 0)),
		bool(payload.get("replay_mode", false)),
		SaveService.ending_state()
	)
	controller.view_model_changed.connect(view.apply_view_model)
	controller.navigation_requested.connect(_on_navigation_requested)
	controller.overlay_requested.connect(_on_overlay_requested)
	view.back_requested.connect(controller.request_back)
	view.help_requested.connect(controller.request_help)
	view.chapter_selected.connect(controller.select_chapter)
	view.enter_chapter_requested.connect(
		controller.request_enter_selected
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
