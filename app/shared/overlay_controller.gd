extends RefCounted
class_name OverlayController

signal modal_state_changed(stack: Array)
signal toast_pushed(entry: Dictionary)
signal toast_dismissed(toast_id: int)
signal global_lock_changed(locked: bool)

const MAX_TOASTS: int = 3

var _modal_stack: Array[Dictionary] = []
var _toast_queue: Array[Dictionary] = []
var _active_locks: Dictionary = {}
var _next_toast_id: int = 1
var _next_lock_token: int = 1


func push_modal(kind: StringName, payload: Dictionary = {}) -> void:
	_modal_stack.append({
		"kind": kind,
		"payload": payload.duplicate(true),
	})
	modal_state_changed.emit(modal_stack())


func pop_modal() -> Dictionary:
	if _modal_stack.is_empty():
		return {}
	var popped: Dictionary = _modal_stack.pop_back()
	modal_state_changed.emit(modal_stack())
	return popped


func clear_modals() -> void:
	if _modal_stack.is_empty():
		return
	_modal_stack.clear()
	modal_state_changed.emit([])


func modal_depth() -> int:
	return _modal_stack.size()


func modal_stack() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in _modal_stack:
		result.append(entry.duplicate(true))
	return result


func active_modal() -> Dictionary:
	if _modal_stack.is_empty():
		return {}
	return _modal_stack.back().duplicate(true)


func push_toast(
	message: String,
	tone: StringName = &"info",
	duration_seconds: float = 2.8
) -> int:
	var normalized_message := message.strip_edges()
	if normalized_message.is_empty():
		return -1

	while _toast_queue.size() >= MAX_TOASTS:
		var evicted: Dictionary = _toast_queue.pop_front()
		toast_dismissed.emit(int(evicted.get("id", -1)))

	var toast_id := _next_toast_id
	_next_toast_id += 1
	var entry := {
		"id": toast_id,
		"message": normalized_message,
		"tone": _normalize_tone(tone),
		"duration": maxf(duration_seconds, 0.1),
	}
	_toast_queue.append(entry)
	toast_pushed.emit(entry.duplicate(true))
	return toast_id


func dismiss_toast(toast_id: int) -> bool:
	for index: int in range(_toast_queue.size()):
		if int(_toast_queue[index].get("id", -1)) == toast_id:
			_toast_queue.remove_at(index)
			toast_dismissed.emit(toast_id)
			return true
	return false


func toast_count() -> int:
	return _toast_queue.size()


func toast_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in _toast_queue:
		result.append(entry.duplicate(true))
	return result


func acquire_global_lock(reason: StringName = &"operation") -> int:
	var was_locked := is_global_locked()
	var token := _next_lock_token
	_next_lock_token += 1
	_active_locks[token] = reason
	if not was_locked:
		global_lock_changed.emit(true)
	return token


func release_global_lock(token: int) -> bool:
	if not _active_locks.erase(token):
		return false
	if _active_locks.is_empty():
		global_lock_changed.emit(false)
	return true


func is_global_locked() -> bool:
	return not _active_locks.is_empty()


func active_lock_count() -> int:
	return _active_locks.size()


func _normalize_tone(tone: StringName) -> StringName:
	if tone in [&"info", &"success", &"warning", &"error"]:
		return tone
	return &"info"
