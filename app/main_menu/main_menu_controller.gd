extends RefCounted
class_name MainMenuController

signal view_model_changed(view_model: MainMenuViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)

var current_view_model: MainMenuViewModel

var _has_valid_save: bool
var _recent_echo: Dictionary
var _resume_target: Dictionary
var _selected_kana_index: int = 0
var _locked: bool = false


func _init(
	has_valid_save_value: bool = false,
	save_summary: Dictionary = {},
	resume_target: Dictionary = {}
) -> void:
	_has_valid_save = has_valid_save_value
	_recent_echo = _normalize_summary(has_valid_save_value, save_summary)
	_resume_target = _normalize_resume_target(
		has_valid_save_value,
		resume_target
	)
	current_view_model = _build_view_model()


func refresh_save_state(
	has_valid_save: bool,
	save_summary: Dictionary,
	resume_target: Dictionary = {}
) -> void:
	_has_valid_save = has_valid_save
	_recent_echo = _normalize_summary(has_valid_save, save_summary)
	_resume_target = _normalize_resume_target(
		has_valid_save,
		resume_target
	)
	_publish()


func request_new_journey() -> void:
	if _locked:
		return
	_set_locked(true)
	navigation_requested.emit(&"home", {"new_game": true})


func request_continue() -> void:
	if _locked or not _has_valid_save:
		return
	_set_locked(true)
	var route := StringName(
		_resume_target.get("route", &"home")
	)
	var payload_value: Variant = _resume_target.get("payload", {})
	var payload: Dictionary = (
		(payload_value as Dictionary).duplicate(true)
		if payload_value is Dictionary
		else {}
	)
	payload["save_summary"] = _recent_echo.duplicate(true)
	navigation_requested.emit(
		route,
		payload
	)


func request_settings() -> void:
	if not _locked:
		overlay_requested.emit(&"settings", {})


func request_guide() -> void:
	if not _locked:
		overlay_requested.emit(&"help", {})


func request_announcement() -> void:
	if not _locked:
		overlay_requested.emit(&"announcement", {})


func request_help() -> void:
	if not _locked:
		overlay_requested.emit(&"help", {})


func request_save_summary() -> void:
	if _locked or not _has_valid_save:
		return
	overlay_requested.emit(
		&"message",
		{
			"title": "最近的回声",
			"body": "%s\n进度 %d%% · 已学习 %d 词 · %s" % [
				str(_recent_echo.get("chapter", "序章 · 失落的声音")),
				int(_recent_echo.get("progress", 0)),
				int(_recent_echo.get("learned", 0)),
				str(_recent_echo.get("updated_at", "刚刚")),
			],
		}
	)


func select_kana_preview(index: int) -> void:
	if _locked:
		return
	var rows_value: Variant = current_view_model.theme_preview.get(
		"kana_rows",
		[]
	)
	if not rows_value is Array:
		return
	var rows: Array = rows_value
	if index < 0 or index >= rows.size() or index == _selected_kana_index:
		return
	_selected_kana_index = index
	_publish()


func is_locked() -> bool:
	return _locked


func set_navigation_locked(locked: bool) -> void:
	_set_locked(locked)


func _set_locked(value: bool) -> void:
	if _locked == value:
		return
	_locked = value
	_publish()


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _build_view_model() -> MainMenuViewModel:
	return MainMenuViewModel.new(
		_has_valid_save,
		_recent_echo,
		_selected_kana_index,
		_locked
	)


func _normalize_summary(
	has_valid_save: bool,
	save_summary: Dictionary
) -> Dictionary:
	if not has_valid_save or save_summary.is_empty():
		return {}
	var progress_value := float(save_summary.get("progress", 0.0))
	if progress_value > 0.0 and progress_value <= 1.0:
		progress_value *= 100.0
	return {
		"chapter": str(
			save_summary.get("chapter", "序章 · 失落的声音")
		),
		"progress": clampi(int(round(progress_value)), 0, 100),
		"learned": maxi(int(save_summary.get("learned", 0)), 0),
		"updated_at": str(save_summary.get("updated_at", "刚刚")),
	}


func _normalize_resume_target(
	has_valid_save: bool,
	resume_target: Dictionary
) -> Dictionary:
	if not has_valid_save or resume_target.is_empty():
		return {
			"route": &"home",
			"payload": {"resume": true},
		}
	var route := StringName(resume_target.get("route", &"home"))
	if route not in ChapterSaveState.ALLOWED_SAFE_ROUTES:
		route = &"home"
	var payload_value: Variant = resume_target.get("payload", {})
	return {
		"route": route,
		"payload": (
			(payload_value as Dictionary).duplicate(true)
			if payload_value is Dictionary
			else {"resume": true}
		),
	}
