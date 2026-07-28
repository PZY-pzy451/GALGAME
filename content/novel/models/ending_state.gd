extends RefCounted
class_name EndingState

const MAX_LABEL_LENGTH: int = 24
const MAX_RUN_NUMBER: int = 2
const ALLOWED_KEYS: Array[StringName] = [
	&"run_number",
	&"c16_completed",
	&"codex_renamed",
	&"blank_label_unlocked",
	&"blank_label_text",
	&"waited_at_final_light",
	&"epilogue_completed",
	&"chapter_replay_unlocked",
	&"free_review_unlocked",
	&"new_game_plus_unlocked",
]


static func empty_state() -> Dictionary:
	return {
		"run_number": 1,
		"c16_completed": false,
		"codex_renamed": false,
		"blank_label_unlocked": false,
		"blank_label_text": "",
		"waited_at_final_light": false,
		"epilogue_completed": false,
		"chapter_replay_unlocked": false,
		"free_review_unlocked": false,
		"new_game_plus_unlocked": false,
	}


static func normalize(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var state := value as Dictionary
	for key_value: Variant in state:
		if StringName(key_value) not in ALLOWED_KEYS:
			return {}
	for required_key: StringName in ALLOWED_KEYS:
		if not state.has(required_key):
			return {}
	var run_value: Variant = state.get("run_number")
	if not run_value is int and not run_value is float:
		return {}
	var run_number := int(run_value)
	if run_number < 1 or run_number > MAX_RUN_NUMBER:
		return {}
	var bool_keys: Array[StringName] = [
		&"c16_completed",
		&"codex_renamed",
		&"blank_label_unlocked",
		&"waited_at_final_light",
		&"epilogue_completed",
		&"chapter_replay_unlocked",
		&"free_review_unlocked",
		&"new_game_plus_unlocked",
	]
	for key: StringName in bool_keys:
		if not state.get(key) is bool:
			return {}
	var label_value: Variant = state.get("blank_label_text")
	if not label_value is String:
		return {}
	var label := str(label_value).strip_edges()
	if not _valid_label(label, true):
		return {}
	var c16_completed := bool(state.get("c16_completed"))
	var codex_renamed := bool(state.get("codex_renamed"))
	var blank_unlocked := bool(
		state.get("blank_label_unlocked")
	)
	var epilogue_completed := bool(
		state.get("epilogue_completed")
	)
	var replay_unlocked := bool(
		state.get("chapter_replay_unlocked")
	)
	var review_unlocked := bool(
		state.get("free_review_unlocked")
	)
	var plus_unlocked := bool(
		state.get("new_game_plus_unlocked")
	)
	if (
		c16_completed != codex_renamed
		or c16_completed != blank_unlocked
		or bool(state.get("waited_at_final_light"))
		and not c16_completed
		or epilogue_completed and not c16_completed
		or replay_unlocked != epilogue_completed
		or review_unlocked != epilogue_completed
		or plus_unlocked != epilogue_completed
		or not label.is_empty()
		and (run_number < 2 or not blank_unlocked)
	):
		return {}
	return {
		"run_number": run_number,
		"c16_completed": c16_completed,
		"codex_renamed": codex_renamed,
		"blank_label_unlocked": blank_unlocked,
		"blank_label_text": label,
		"waited_at_final_light": bool(
			state.get("waited_at_final_light")
		),
		"epilogue_completed": epilogue_completed,
		"chapter_replay_unlocked": replay_unlocked,
		"free_review_unlocked": review_unlocked,
		"new_game_plus_unlocked": plus_unlocked,
	}


static func merge(
	current_value: Variant,
	update_value: Variant
) -> Dictionary:
	var current := normalize(current_value)
	if current.is_empty() or not update_value is Dictionary:
		return {}
	var update := update_value as Dictionary
	if update.is_empty():
		return {}
	for key_value: Variant in update:
		if StringName(key_value) not in ALLOWED_KEYS:
			return {}
	var candidate := current.duplicate(true)
	for key_value: Variant in update:
		candidate[key_value] = update[key_value]
	var current_run := int(current.get("run_number", 1))
	var next_run_value: Variant = candidate.get("run_number")
	if (
		not next_run_value is int
		and not next_run_value is float
	):
		return {}
	var next_run := int(next_run_value)
	if (
		next_run < current_run
		or next_run > current_run + 1
		or (
			next_run == current_run + 1
			and not bool(
				current.get("new_game_plus_unlocked", false)
			)
		)
	):
		return {}
	for bool_key: StringName in [
		&"c16_completed",
		&"codex_renamed",
		&"blank_label_unlocked",
		&"waited_at_final_light",
		&"epilogue_completed",
		&"chapter_replay_unlocked",
		&"free_review_unlocked",
		&"new_game_plus_unlocked",
	]:
		if (
			bool(current.get(bool_key, false))
			and not bool(candidate.get(bool_key, false))
		):
			return {}
	var normalized := normalize(candidate)
	if normalized.is_empty():
		return {}
	return normalized


static func c16_complete(state_value: Variant) -> bool:
	var state := normalize(state_value)
	return (
		not state.is_empty()
		and bool(state.get("c16_completed", false))
	)


static func epilogue_complete(state_value: Variant) -> bool:
	var state := normalize(state_value)
	return (
		not state.is_empty()
		and bool(state.get("epilogue_completed", false))
	)


static func run_number(state_value: Variant) -> int:
	var state := normalize(state_value)
	return (
		int(state.get("run_number", 1))
		if not state.is_empty()
		else 0
	)


static func valid_custom_label(
	value: String,
	minimum_length: int = 1,
	maximum_length: int = MAX_LABEL_LENGTH
) -> bool:
	var label := value.strip_edges()
	return (
		label.length() >= minimum_length
		and label.length() <= maximum_length
		and _valid_label(label, false)
	)


static func _valid_label(
	label: String,
	allow_empty: bool
) -> bool:
	if label.is_empty():
		return allow_empty
	if label.length() > MAX_LABEL_LENGTH:
		return false
	for character: String in label:
		if character in ["\n", "\r", "\t"]:
			return false
	return true
