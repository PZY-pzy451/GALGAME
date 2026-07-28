extends RefCounted
class_name HomeController

signal view_model_changed(view_model: HomeViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)
signal save_retry_requested

var current_view_model: HomeViewModel

var _save_summary: Dictionary
var _save_status: StringName
var _save_error_message: String
var _selected_tab: StringName = &"home"
var _locked: bool = false
var _relationship_state: Dictionary = RelationshipState.empty_state()
var _companion_summary: Dictionary = (
	HomeViewModel.DEFAULT_COMPANION.duplicate(true)
)


func _init(
	save_summary: Dictionary = {},
	save_status: StringName = &"IDLE",
	save_error_message: String = "",
	relationship_state: Dictionary = {}
) -> void:
	_save_summary = save_summary.duplicate(true)
	_save_status = save_status
	_save_error_message = save_error_message
	var normalized_relationships := RelationshipState.normalize(
		relationship_state
	)
	if not normalized_relationships.is_empty():
		_relationship_state = normalized_relationships
	_load_companion_summary()
	current_view_model = _build_view_model()


func refresh_save_state(
	has_save: bool,
	save_summary: Dictionary
) -> void:
	_save_summary = (
		save_summary.duplicate(true)
		if has_save
		else {}
	)
	_publish()


func refresh_save_status(
	status: StringName,
	error_message: String = ""
) -> void:
	_save_status = status
	_save_error_message = error_message
	_publish()


func request_continue_story() -> void:
	_request_navigation(&"chapter", {"source": &"home"})


func request_review() -> void:
	_request_navigation(
		&"battle",
		{"review": true, "source": &"home"}
	)


func request_vocabulary() -> void:
	_request_navigation(
		&"vocabulary",
		{"filter": &"all", "source": &"home"}
	)


func request_tab(tab: StringName) -> void:
	if _locked or tab == _selected_tab:
		return
	match tab:
		&"chapter":
			request_continue_story()
		&"battle":
			request_review()
		&"vocabulary":
			request_vocabulary()
		&"codex":
			request_overlay(
				&"item_archive",
				{"selected_item_id": &"ITM-BOOK"}
			)
		&"map":
			request_overlay(
				&"location_map",
				{"selected_location_id": &"LOC-START"}
			)
		&"settings":
			request_overlay(&"settings")


func request_profile() -> void:
	request_overlay(
		&"profile",
		{
			"name": str(
				current_view_model.player.get("name", "旅者")
			),
			"chapter": str(
				current_view_model.player.get("chapter", "")
			),
		}
	)


func request_companion() -> void:
	request_overlay(
		&"character_archive",
		{
			"selected_character_id": &"CHR-AME",
			"relationship_state": (
				_relationship_state.duplicate(true)
			),
		}
	)


func request_status_detail() -> void:
	request_overlay(&"status")


func request_overlay(
	kind: StringName,
	payload: Dictionary = {}
) -> void:
	if not _locked:
		overlay_requested.emit(kind, payload.duplicate(true))


func request_return_title() -> void:
	_request_navigation(
		&"main_menu",
		{"replace": true, "source": &"home"}
	)


func request_save_retry() -> void:
	if _locked or _save_status != &"ERROR":
		return
	save_retry_requested.emit()


func is_locked() -> bool:
	return _locked


func _request_navigation(
	route: StringName,
	payload: Dictionary
) -> void:
	if _locked:
		return
	_locked = true
	_publish()
	navigation_requested.emit(route, payload.duplicate(true))


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _build_view_model() -> HomeViewModel:
	return HomeViewModel.new(
		_save_summary,
		_save_status,
		_save_error_message,
		_selected_tab,
		_locked,
		_companion_summary
	)


func _load_companion_summary() -> void:
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		return
	var characters_value: Variant = payload.get("characters", [])
	if not characters_value is Array:
		return
	for character_value: Variant in characters_value:
		if (
			character_value is CharacterData
			and (
				character_value as CharacterData
			).character_id == &"CHR-AME"
		):
			var character := character_value as CharacterData
			_companion_summary = {
				"name": character.display_name,
				"role": character.tier,
				"line": character.source_role,
				"next_goal": (
					"玩法接口：%s" % character.gameplay_role
				),
			}
			return
