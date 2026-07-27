extends ScreenBase

const VOCABULARY_VIEW_SCENE := preload(
	"res://features/vocabulary/vocabulary_view.tscn"
)

var view: VocabularyView
var controller: VocabularyController

# Compatibility accessors for the existing vertical-slice flow.
var detail_kana: Label
var detail_word: Label
var detail_meaning: Label
var familiarity_button: V6Button
var selected_index: int = 0


func _background_variant() -> int:
	return 2


func _exit_tree() -> void:
	if controller != null:
		controller.dispose()


func _focus_default() -> void:
	if view != null:
		view.focus_default()
		return
	super._focus_default()


func _build(root: Control) -> void:
	var payload: Dictionary = get_meta("route_payload", {})
	view = VOCABULARY_VIEW_SCENE.instantiate() as VocabularyView
	root.add_child(view)
	UIFactory.full_rect(view)
	controller = VocabularyController.new(payload)
	controller.view_model_changed.connect(_on_view_model_changed)
	controller.navigation_requested.connect(_on_navigation_requested)
	controller.toast_requested.connect(_on_toast_requested)
	view.back_requested.connect(controller.request_back)
	view.search_changed.connect(controller.set_search_query)
	view.filter_changed.connect(controller.select_filter)
	view.vocabulary_selected.connect(controller.select_word)
	view.audio_requested.connect(controller.request_audio)
	view.queue_review_requested.connect(
		controller.queue_selected_for_review
	)
	view.familiarity_requested.connect(
		controller.toggle_familiarity
	)
	view.start_review_requested.connect(
		controller.request_start_review
	)
	_bind_compatibility_accessors()
	_on_view_model_changed(controller.current_view_model)


func _bind_compatibility_accessors() -> void:
	detail_kana = view.detail_kana
	detail_word = view.detail_word
	detail_meaning = view.detail_meaning
	familiarity_button = view.familiarity_button


func _on_view_model_changed(
	view_model: VocabularyViewModel
) -> void:
	view.apply_view_model(view_model)
	selected_index = 0
	for index: int in range(view_model.words.size()):
		if StringName(
			view_model.words[index].get("id", &"")
		) == view_model.selected_word_id:
			selected_index = index
			break


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	emit_navigation(route, payload)


func _on_toast_requested(
	message: String,
	tone: StringName
) -> void:
	emit_toast(message, tone)
