extends Node

signal navigation_requested(
	route: StringName,
	payload: Dictionary,
	replace_current: bool
)
signal back_requested
signal route_changed(route: StringName, payload: Dictionary)
signal transition_state_changed(
	active: bool,
	from_route: StringName,
	to_route: StringName
)
signal navigation_rejected(route: StringName, reason: StringName)

const REASON_BUSY: StringName = &"busy"
const REASON_DUPLICATE: StringName = &"duplicate"
const REASON_UNKNOWN_ROUTE: StringName = &"unknown_route"
const REASON_NO_REQUEST: StringName = &"no_request"
const REASON_REQUEST_MISMATCH: StringName = &"request_mismatch"

var _valid_routes: Dictionary = {}
var _current_entry: Dictionary = {
	"route": &"bootstrap",
	"payload": {},
}
var _history: Array[Dictionary] = []
var _pending_request: Dictionary = {}
var _back_request_pending: bool = false
var _transition: Dictionary = {}


func configure_routes(
	routes: Array,
	initial_route: StringName = &"bootstrap",
	initial_payload: Dictionary = {}
) -> void:
	_valid_routes.clear()
	for value: Variant in routes:
		var route := StringName(value)
		if not route.is_empty():
			_valid_routes[route] = true
	_current_entry = _make_entry(initial_route, initial_payload)
	_history.clear()
	_pending_request.clear()
	_back_request_pending = false
	_transition.clear()


func go(
	route: StringName,
	payload: Dictionary = {},
	replace_current: bool = false
) -> bool:
	if not _is_known_route(route):
		_reject(route, REASON_UNKNOWN_ROUTE)
		return false
	if is_busy():
		_reject(route, REASON_BUSY)
		return false
	if (
		route == current_route()
		and not bool(payload.get("allow_same_route", false))
	):
		_reject(route, REASON_DUPLICATE)
		return false

	_pending_request = _make_entry(route, payload)
	_pending_request["replace_current"] = replace_current
	navigation_requested.emit(
		route,
		current_pending_payload(),
		replace_current
	)
	return true


func back() -> bool:
	if is_busy():
		_reject(current_route(), REASON_BUSY)
		return false
	_back_request_pending = true
	back_requested.emit()
	return true


func begin_transition(
	route: StringName,
	payload: Dictionary = {},
	replace_current: bool = false,
	back_navigation: bool = false,
	allow_unrequested: bool = false
) -> bool:
	if not _is_known_route(route):
		_reject(route, REASON_UNKNOWN_ROUTE)
		return false
	if not _transition.is_empty():
		_reject(route, REASON_BUSY)
		return false
	if (
		route == current_route()
		and not bool(payload.get("allow_same_route", false))
	):
		cancel_pending_request(REASON_DUPLICATE)
		return false

	var canonical_payload := payload.duplicate(true)
	if back_navigation:
		if not _back_request_pending and not allow_unrequested:
			_reject(route, REASON_NO_REQUEST)
			return false
		if not _history.is_empty():
			var expected: Dictionary = _history.back()
			if StringName(expected.get("route", &"")) != route:
				cancel_pending_request(REASON_REQUEST_MISMATCH)
				return false
			canonical_payload = _entry_payload(expected)
	elif not _pending_request.is_empty():
		if StringName(_pending_request.get("route", &"")) != route:
			cancel_pending_request(REASON_REQUEST_MISMATCH)
			return false
		canonical_payload = current_pending_payload()
		replace_current = bool(
			_pending_request.get("replace_current", replace_current)
		)
	elif not allow_unrequested:
		_reject(route, REASON_NO_REQUEST)
		return false

	_transition = _make_entry(route, canonical_payload)
	_transition["from_route"] = current_route()
	_transition["replace_current"] = replace_current
	_transition["back_navigation"] = back_navigation
	_pending_request.clear()
	_back_request_pending = false
	transition_state_changed.emit(true, current_route(), route)
	return true


func complete_transition() -> bool:
	if _transition.is_empty():
		return false

	var target := _make_entry(
		StringName(_transition.get("route", &"")),
		_entry_payload(_transition)
	)
	var from_route := current_route()
	var is_back := bool(_transition.get("back_navigation", false))
	var replace_current := bool(
		_transition.get("replace_current", false)
	)

	if is_back:
		if not _history.is_empty():
			_history.pop_back()
	elif replace_current:
		_compact_history_for_replace(
			StringName(target.get("route", &""))
		)
	elif (
		not from_route.is_empty()
		and from_route != &"bootstrap"
		and from_route != StringName(target.get("route", &""))
	):
		_history.append(_duplicate_entry(_current_entry))

	_current_entry = target
	_transition.clear()
	var committed_route := current_route()
	var committed_payload := current_payload()
	route_changed.emit(committed_route, committed_payload)
	transition_state_changed.emit(
		false,
		from_route,
		committed_route
	)
	return true


func cancel_transition(reason: StringName = &"cancelled") -> bool:
	if _transition.is_empty():
		return false
	var rejected_route := StringName(
		_transition.get("route", current_route())
	)
	var from_route := StringName(
		_transition.get("from_route", current_route())
	)
	_transition.clear()
	navigation_rejected.emit(rejected_route, reason)
	transition_state_changed.emit(
		false,
		from_route,
		from_route
	)
	return true


func cancel_pending_request(
	reason: StringName = &"cancelled"
) -> bool:
	if _pending_request.is_empty() and not _back_request_pending:
		return false
	var rejected_route := current_route()
	if not _pending_request.is_empty():
		rejected_route = StringName(
			_pending_request.get("route", current_route())
		)
	_pending_request.clear()
	_back_request_pending = false
	navigation_rejected.emit(rejected_route, reason)
	return true


func current_route() -> StringName:
	return StringName(_current_entry.get("route", &""))


func current_payload() -> Dictionary:
	return _entry_payload(_current_entry)


func current_pending_payload() -> Dictionary:
	return _entry_payload(_pending_request)


func history_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in _history:
		result.append(_duplicate_entry(entry))
	return result


func history_routes() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry: Dictionary in _history:
		result.append(StringName(entry.get("route", &"")))
	return result


func history_size() -> int:
	return _history.size()


func peek_back_entry() -> Dictionary:
	if _history.is_empty():
		return {}
	return _duplicate_entry(_history.back())


func is_busy() -> bool:
	return (
		not _transition.is_empty()
		or not _pending_request.is_empty()
		or _back_request_pending
	)


func is_transitioning() -> bool:
	return not _transition.is_empty()


func has_pending_request() -> bool:
	return not _pending_request.is_empty() or _back_request_pending


func _compact_history_for_replace(route: StringName) -> void:
	for index: int in range(_history.size() - 1, -1, -1):
		if StringName(_history[index].get("route", &"")) != route:
			continue
		while _history.size() > index:
			_history.pop_back()
		return


func _is_known_route(route: StringName) -> bool:
	return not route.is_empty() and _valid_routes.has(route)


func _make_entry(
	route: StringName,
	payload: Dictionary
) -> Dictionary:
	return {
		"route": route,
		"payload": payload.duplicate(true),
	}


func _duplicate_entry(entry: Dictionary) -> Dictionary:
	return _make_entry(
		StringName(entry.get("route", &"")),
		_entry_payload(entry)
	)


func _entry_payload(entry: Dictionary) -> Dictionary:
	var value: Variant = entry.get("payload", {})
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


func _reject(route: StringName, reason: StringName) -> void:
	navigation_rejected.emit(route, reason)
