extends RefCounted
class_name QuestionController

signal view_state_changed(view_state: QuestionViewState)
signal answer_submitted(answer: Dictionary)
signal play_audio_requested(audio_key: StringName, slow: bool)

const DEFAULT_QUESTION: Dictionary = {
	"mode": &"SELECT",
	"prompt": "聆听声音，选择对应的假名",
	"target_text": "♪　来自风铃的第一个声音　♪",
	"audio_key": &"question_a",
	"options": [
		{"id": &"a", "text": "あ"},
		{"id": &"i", "text": "い"},
		{"id": &"u", "text": "う"},
		{"id": &"e", "text": "え"},
	],
	"sort_tokens": ["あ", "さ"],
}

var current_view_state: QuestionViewState

var _question: Dictionary
var _selected_option: StringName = &""
var _input_text: String = ""
var _sort_tokens: Array[String] = []
var _assist_used: bool = false
var _voice_playing: bool = false
var _voice_slow: bool = false
var _submitted: bool = false


func _init(question: Dictionary = {}) -> void:
	if not AudioService.voice_state_changed.is_connected(
		_on_voice_state_changed
	):
		AudioService.voice_state_changed.connect(
			_on_voice_state_changed
		)
	reset(question)


func dispose() -> void:
	if AudioService.voice_state_changed.is_connected(
		_on_voice_state_changed
	):
		AudioService.voice_state_changed.disconnect(
			_on_voice_state_changed
		)


func reset(question: Dictionary = {}) -> void:
	_question = DEFAULT_QUESTION.duplicate(true)
	for key: Variant in question:
		_question[key] = question[key]
	_selected_option = &""
	_input_text = ""
	_sort_tokens = _typed_strings(
		_question.get("sort_tokens", [])
	)
	_assist_used = false
	_submitted = false
	_publish()


func select_option(option_id: StringName) -> bool:
	if _submitted or _mode() != &"SELECT":
		return false
	for option: Dictionary in _options():
		if StringName(option.get("id", &"")) == option_id:
			_selected_option = option_id
			_publish()
			return true
	return false


func set_input_text(value: String) -> void:
	if _submitted or _mode() != &"INPUT":
		return
	_input_text = value.strip_edges()
	_publish()


func move_sort_token(from_index: int, to_index: int) -> bool:
	if _submitted or _mode() != &"SORT":
		return false
	if (
		from_index < 0
		or from_index >= _sort_tokens.size()
		or to_index < 0
		or to_index >= _sort_tokens.size()
	):
		return false
	var token := _sort_tokens[from_index]
	_sort_tokens.remove_at(from_index)
	_sort_tokens.insert(to_index, token)
	_publish()
	return true


func request_audio(slow: bool) -> bool:
	if (
		_submitted
		or _voice_playing
		or StringName(_question.get("audio_key", &"")) == &""
	):
		return false
	if slow:
		_assist_used = true
	_publish()
	play_audio_requested.emit(
		StringName(_question.get("audio_key", &"question_a")),
		slow
	)
	return true


func submit() -> bool:
	if _submitted or not _can_submit():
		return false
	_submitted = true
	_publish()
	answer_submitted.emit(_answer_payload())
	return true


func select_and_submit(option_id: StringName) -> bool:
	if not select_option(option_id):
		return false
	return submit()


func _answer_payload() -> Dictionary:
	var value: Variant = _selected_option
	match _mode():
		&"INPUT":
			value = _input_text
		&"SORT":
			value = _sort_tokens.duplicate()
	return {
		"mode": _mode(),
		"value": value,
		"assist_used": _assist_used,
	}


func _can_submit() -> bool:
	match _mode():
		&"INPUT":
			return not _input_text.is_empty()
		&"SORT":
			return not _sort_tokens.is_empty()
	return _selected_option != &""


func _mode() -> StringName:
	var mode := StringName(_question.get("mode", &"SELECT"))
	if mode not in [&"SELECT", &"INPUT", &"SORT"]:
		return &"SELECT"
	return mode


func _options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var value: Variant = _question.get("options", [])
	if value is Array:
		for option: Variant in value:
			if option is Dictionary:
				result.append((option as Dictionary).duplicate(true))
	return result


func _typed_strings(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry))
	return result


func _on_voice_state_changed(
	is_playing: bool,
	audio_key: StringName,
	slow: bool
) -> void:
	var own_key := StringName(
		_question.get("audio_key", &"question_a")
	)
	if is_playing and audio_key != own_key:
		return
	_voice_playing = is_playing
	_voice_slow = slow if is_playing else false
	_publish()


func _build_view_state() -> QuestionViewState:
	return QuestionViewState.new(
		_mode(),
		str(_question.get("prompt", "")),
		str(_question.get("target_text", "")),
		StringName(_question.get("audio_key", &"question_a")),
		_options(),
		_selected_option,
		_input_text,
		_sort_tokens,
		_assist_used,
		_voice_playing,
		_voice_slow,
		_submitted,
		_can_submit() and not _submitted
	)


func _publish() -> void:
	current_view_state = _build_view_state()
	view_state_changed.emit(current_view_state)
