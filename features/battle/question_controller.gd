extends RefCounted
class_name QuestionController

signal view_state_changed(view_state: QuestionViewState)
signal answer_submitted(answer: Dictionary)
signal play_audio_requested(audio_key: StringName, slow: bool)

const VALID_MODES: Array[StringName] = [
	&"SELECT",
	&"AUDIO_SELECT",
	&"INPUT",
	&"SORT",
	&"GESTURE",
	&"EVIDENCE",
]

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
var last_configuration_errors: Array[String] = []

var _question: Dictionary
var _selected_option: StringName = &""
var _input_text: String = ""
var _sort_tokens: Array[String] = []
var _selected_evidence_ids: Array[StringName] = []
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


func reset(question: Dictionary = {}) -> bool:
	var candidate := DEFAULT_QUESTION.duplicate(true)
	for key: Variant in question:
		candidate[key] = question[key]
	last_configuration_errors = question_errors(candidate)
	_question = (
		DEFAULT_QUESTION.duplicate(true)
		if not last_configuration_errors.is_empty()
		else candidate
	)
	_selected_option = &""
	_input_text = ""
	_sort_tokens = _typed_strings(
		_question.get("sort_tokens", [])
	)
	_selected_evidence_ids.clear()
	_assist_used = false
	_submitted = false
	_publish()
	return last_configuration_errors.is_empty()


func select_option(option_id: StringName) -> bool:
	if _submitted or not _is_single_choice_mode():
		return false
	for option: Dictionary in _options():
		if StringName(option.get("id", &"")) == option_id:
			_selected_option = option_id
			_publish()
			return true
	return false


func toggle_evidence(option_id: StringName) -> bool:
	if _submitted or _mode() != &"EVIDENCE":
		return false
	var known := false
	for option: Dictionary in _options():
		if StringName(option.get("id", &"")) == option_id:
			known = true
			break
	if not known:
		return false
	if option_id in _selected_evidence_ids:
		_selected_evidence_ids.erase(option_id)
	elif _selected_evidence_ids.size() < _max_selections():
		_selected_evidence_ids.append(option_id)
	else:
		return false
	_publish()
	return true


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
		&"EVIDENCE":
			value = _selected_evidence_ids.duplicate()
	return {
		"expression_id": StringName(
			_question.get("expression_id", &"")
		),
		"chapter_id": StringName(
			_question.get("chapter_id", &"")
		),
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
		&"EVIDENCE":
			return (
				_selected_evidence_ids.size()
				>= _min_selections()
				and _selected_evidence_ids.size()
				<= _max_selections()
			)
	return _selected_option != &""


func _mode() -> StringName:
	var mode := StringName(_question.get("mode", &"SELECT"))
	if mode not in VALID_MODES:
		return &"SELECT"
	return mode


func _is_single_choice_mode() -> bool:
	return _mode() in [
		&"SELECT",
		&"AUDIO_SELECT",
		&"GESTURE",
	]


func _min_selections() -> int:
	return maxi(int(_question.get("min_selections", 1)), 1)


func _max_selections() -> int:
	return maxi(
		int(_question.get("max_selections", 1)),
		_min_selections()
	)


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
		_selected_evidence_ids,
		_min_selections(),
		_max_selections(),
		_assist_used,
		_voice_playing,
		_voice_slow,
		_submitted,
		_can_submit() and not _submitted
	)


func _publish() -> void:
	current_view_state = _build_view_state()
	view_state_changed.emit(current_view_state)


static func question_errors(
	question: Dictionary
) -> Array[String]:
	var errors: Array[String] = []
	var mode := StringName(question.get("mode", &"SELECT"))
	if mode not in VALID_MODES:
		errors.append("未知题目模式：%s" % mode)
	if str(question.get("prompt", "")).strip_edges().is_empty():
		errors.append("题目缺少 prompt")
	if str(
		question.get("target_text", "")
	).strip_edges().is_empty():
		errors.append("题目缺少 target_text")
	var options := _option_dictionaries(
		question.get("options", [])
	)
	if mode in [
		&"SELECT",
		&"AUDIO_SELECT",
		&"GESTURE",
		&"EVIDENCE",
	]:
		if options.size() < 2:
			errors.append("%s 至少需要两个选项" % mode)
		_validate_option_ids(options, errors)
	if (
		mode == &"AUDIO_SELECT"
		and StringName(question.get("audio_key", &"")) == &""
	):
		errors.append("AUDIO_SELECT 缺少 audio_key")
	if mode == &"GESTURE":
		for option: Dictionary in options:
			if str(option.get("icon", "")).strip_edges().is_empty():
				errors.append("GESTURE 选项缺少 icon")
	if mode == &"SORT":
		var tokens := _typed_string_values(
			question.get("sort_tokens", [])
		)
		if tokens.size() < 2:
			errors.append("SORT 至少需要两个 Token")
		var seen_tokens: Dictionary = {}
		for token: String in tokens:
			if token.is_empty():
				errors.append("SORT Token 不能为空")
			elif seen_tokens.has(token):
				errors.append("SORT Token 重复：%s" % token)
			seen_tokens[token] = true
	if mode == &"EVIDENCE":
		for option: Dictionary in options:
			if str(
				option.get("evidence_type", "")
			).strip_edges().is_empty():
				errors.append("EVIDENCE 选项缺少 evidence_type")
		var minimum := int(question.get("min_selections", 1))
		var maximum := int(question.get("max_selections", 1))
		if (
			minimum < 1
			or maximum < minimum
			or maximum > options.size()
		):
			errors.append("EVIDENCE 选择数量范围无效")
	return errors


static func _option_dictionaries(
	value: Variant
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(entry as Dictionary)
	return result


static func _typed_string_values(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry).strip_edges())
	return result


static func _validate_option_ids(
	options: Array[Dictionary],
	errors: Array[String]
) -> void:
	var seen: Dictionary = {}
	for option: Dictionary in options:
		var option_id := StringName(option.get("id", &""))
		if (
			option_id == &""
			or str(option.get("text", "")).strip_edges().is_empty()
		):
			errors.append("选项缺少 ID 或文字")
		if seen.has(option_id):
			errors.append("重复选项 ID：%s" % option_id)
		seen[option_id] = true
