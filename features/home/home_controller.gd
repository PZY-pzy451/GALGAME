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


func _init(
	save_summary: Dictionary = {},
	save_status: StringName = &"IDLE",
	save_error_message: String = ""
) -> void:
	_save_summary = save_summary.duplicate(true)
	_save_status = save_status
	_save_error_message = save_error_message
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
		&"message",
		{
			"title": "希音的回声",
			"body": str(
				current_view_model.companion.get("line", "")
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
		_locked
	)
