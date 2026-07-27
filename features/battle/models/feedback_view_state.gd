extends RefCounted
class_name FeedbackViewState

var correct: bool
var title: String
var selected_answer: String
var correct_answer: String
var distinction_hint: String
var replay_available: bool
var animation_locked: bool
var completed: bool
var resource_changes: Array[Dictionary]


func _init(
	correct_value: bool = true,
	title_value: String = "",
	selected_answer_value: String = "",
	correct_answer_value: String = "あ",
	distinction_hint_value: String = "",
	replay_available_value: bool = false,
	animation_locked_value: bool = false,
	completed_value: bool = false,
	resource_changes_value: Array[Dictionary] = []
) -> void:
	correct = correct_value
	title = title_value
	selected_answer = selected_answer_value
	correct_answer = correct_answer_value
	distinction_hint = distinction_hint_value
	replay_available = replay_available_value
	animation_locked = animation_locked_value
	completed = completed_value
	resource_changes = resource_changes_value.duplicate(true)
