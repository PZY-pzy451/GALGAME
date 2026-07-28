extends RefCounted
class_name FeedbackController

signal view_state_changed(view_state: FeedbackViewState)
signal replay_requested
signal feedback_completed

var current_view_state: FeedbackViewState

var _correct: bool = true
var _selected_answer: String = ""
var _correct_answer: String = "あ"
var _hint: String = ""
var _title: String = ""
var _animation_locked: bool = false
var _completed: bool = false
var _resource_changes: Array[Dictionary] = []


func _init() -> void:
	present(true)


func present(
	correct: bool,
	selected_answer: String = "",
	correct_answer: String = "あ",
	hint: String = "注意开口自然放松，声音从胸口升起。",
	resource_changes: Array[Dictionary] = [],
	correct_title: String = "声音回应了你",
	incorrect_title: String = "无害的错位魔法"
) -> void:
	_correct = correct
	_selected_answer = selected_answer
	_correct_answer = correct_answer
	_hint = hint
	_title = correct_title if correct else incorrect_title
	_resource_changes.clear()
	if resource_changes.is_empty():
		_resource_changes.append({
			"symbol": "−",
			"label": "敌方生命",
			"value": 40,
		})
	else:
		for change: Dictionary in resource_changes:
			_resource_changes.append(change.duplicate(true))
	_animation_locked = true
	_completed = false
	_publish()


func finish_animation() -> void:
	if not _animation_locked:
		return
	_animation_locked = false
	_publish()


func request_replay() -> bool:
	if _completed or _correct:
		return false
	replay_requested.emit()
	return true


func request_complete() -> bool:
	if _completed:
		return false
	_completed = true
	_publish()
	feedback_completed.emit()
	return true


func _build_view_state() -> FeedbackViewState:
	return FeedbackViewState.new(
		_correct,
		_title,
		_selected_answer,
		_correct_answer,
		_hint,
		not _correct,
		_animation_locked,
		_completed,
		_resource_changes
	)


func _publish() -> void:
	current_view_state = _build_view_state()
	view_state_changed.emit(current_view_state)
