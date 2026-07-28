extends ScreenBase

const NARRATIVE_VIEW_SCENE := preload(
	"res://features/narrative/narrative_view.tscn"
)

var view: NarrativeView
var controller: Variant

# Compatibility accessors retained for the vertical-slice integration tests.
var speaker_label: Label
var dialogue_text: RichTextLabel
var continue_button: V6Button
var choice_container: Control
var dialogue_index: int = 0
var input_locked: bool = false
var after_battle: bool = false


func _background_variant() -> int:
	return 1


func _process(delta: float) -> void:
	if controller != null:
		controller.tick(delta)


func _focus_default() -> void:
	if view != null:
		view.focus_default()
		return
	super._focus_default()


func _build(root: Control) -> void:
	var payload: Dictionary = get_meta("route_payload", {})
	view = NARRATIVE_VIEW_SCENE.instantiate() as NarrativeView
	root.add_child(view)
	UIFactory.full_rect(view)
	var requested_chapter_id := StringName(
		payload.get("chapter_id", &"")
	)
	match requested_chapter_id:
		&"P00":
			controller = PrologueController.new(payload)
		&"C01":
			controller = ChapterOneController.new(payload)
		_:
			controller = NarrativeController.new(payload)
	controller.view_model_changed.connect(_on_view_model_changed)
	controller.navigation_requested.connect(_on_navigation_requested)
	controller.overlay_requested.connect(_on_overlay_requested)
	controller.toast_requested.connect(_on_toast_requested)
	view.narrative_action_requested.connect(controller.request_action)
	view.advance_requested.connect(controller.request_advance)
	view.text_fast_forward_requested.connect(
		controller.request_fast_forward
	)
	view.choice_submitted.connect(controller.submit_choice)
	_bind_compatibility_accessors()
	_on_view_model_changed(controller.current_view_model)


func handle_back() -> bool:
	if controller == null:
		return false
	controller.request_back()
	return true


func set_save_operation_locked(locked: bool) -> void:
	if controller != null:
		controller.set_external_lock(locked)


func _bind_compatibility_accessors() -> void:
	speaker_label = view.speaker_label
	dialogue_text = view.dialogue_text
	continue_button = view.continue_button
	choice_container = view.choice_container


func _on_view_model_changed(
	view_model: NarrativeViewModel
) -> void:
	view.apply_view_model(view_model)
	dialogue_index = view_model.line_index
	input_locked = view_model.input_locked
	after_battle = view_model.after_battle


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


func _on_toast_requested(
	message: String,
	tone: StringName
) -> void:
	emit_toast(message, tone)
