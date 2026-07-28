extends RefCounted
class_name RelationshipState

const PROTECTED_EVENT_TYPES: Array[StringName] = [
	&"refusal",
	&"rest",
	&"not_forgiven",
	&"wrong_answer",
]


static func empty_state() -> Dictionary:
	return {"characters": {}}


static func normalize(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var root := value as Dictionary
	var characters_value: Variant = root.get("characters", {})
	if not characters_value is Dictionary:
		return {}
	var characters: Dictionary = {}
	for character_key_value: Variant in characters_value:
		var character_id := str(character_key_value).strip_edges()
		var state_value: Variant = characters_value[character_key_value]
		if (
			not _is_identifier(character_id)
			or not state_value is Dictionary
		):
			return {}
		var normalized_character := _normalize_character_state(
			state_value as Dictionary
		)
		if normalized_character.is_empty():
			return {}
		characters[character_id] = normalized_character
	return {"characters": characters}


static func apply_events(
	current_state: Variant,
	event_values: Variant,
	known_character_ids: Array[StringName] = []
) -> Dictionary:
	var normalized := normalize(current_state)
	if normalized.is_empty() or not event_values is Array:
		return {}
	var result := normalized.duplicate(true)
	var characters: Dictionary = result.get("characters", {})
	var seen_event_ids := _collect_event_ids(characters)
	for event_value: Variant in event_values:
		if (
			not event_value is Dictionary
			or not _is_event_command_well_formed(
				event_value as Dictionary
			)
		):
			return {}
		var event := RelationshipEventData.from_dictionary(
			event_value as Dictionary
		)
		if not event.validation_errors(known_character_ids).is_empty():
			return {}
		var event_key := str(event.event_id)
		if seen_event_ids.has(event_key):
			continue
		seen_event_ids[event_key] = true
		var character_key := str(event.character_id)
		var character_state: Dictionary = characters.get(
			character_key,
			_default_character_state()
		).duplicate(true)
		var effective_delta := event.permanent_delta
		if event.event_type in PROTECTED_EVENT_TYPES:
			effective_delta = maxi(effective_delta, 0)
		character_state["permanent_bond"] = (
			int(character_state.get("permanent_bond", 0))
			+ effective_delta
		)
		if event.event_type in PROTECTED_EVENT_TYPES:
			character_state["boundary_event_count"] = (
				int(
					character_state.get(
						"boundary_event_count",
						0
					)
				)
				+ 1
			)
		var events: Array = (
			character_state.get("events", []) as Array
		).duplicate(true)
		events.append(
			{
				"event_id": event_key,
				"event_type": str(event.event_type),
				"permanent_delta": effective_delta,
				"source_chapter_id": str(
					event.source_chapter_id
				),
				"description": event.description,
			}
		)
		character_state["events"] = events
		characters[character_key] = character_state
	result["characters"] = characters
	return normalize(result)


static func character_state(
	state: Variant,
	character_id: StringName
) -> Dictionary:
	var normalized := normalize(state)
	if normalized.is_empty():
		return {}
	var characters: Dictionary = normalized.get("characters", {})
	return (
		(characters.get(str(character_id), {}) as Dictionary)
		.duplicate(true)
	)


static func permanent_bond(
	state: Variant,
	character_id: StringName
) -> int:
	return int(
		character_state(state, character_id).get(
			"permanent_bond",
			0
		)
	)


static func event_count(
	state: Variant,
	character_id: StringName
) -> int:
	var events_value: Variant = character_state(
		state,
		character_id
	).get("events", [])
	return (events_value as Array).size() if events_value is Array else 0


static func _default_character_state() -> Dictionary:
	return {
		"permanent_bond": 0,
		"boundary_event_count": 0,
		"events": [],
	}


static func _normalize_character_state(
	value: Dictionary
) -> Dictionary:
	var bond_value: Variant = value.get("permanent_bond", null)
	var boundary_value: Variant = value.get(
		"boundary_event_count",
		null
	)
	var events_value: Variant = value.get("events", null)
	if (
		not _is_integer_number(bond_value)
		or not _is_integer_number(boundary_value)
		or int(boundary_value) < 0
		or not events_value is Array
	):
		return {}
	var events: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	for event_value: Variant in events_value:
		if not event_value is Dictionary:
			return {}
		var event := event_value as Dictionary
		var event_id := str(event.get("event_id", "")).strip_edges()
		var event_type := StringName(event.get("event_type", &""))
		var delta_value: Variant = event.get(
			"permanent_delta",
			null
		)
		var source_chapter_id := str(
			event.get("source_chapter_id", "")
		).strip_edges()
		var description := str(
			event.get("description", "")
		).strip_edges()
		if (
			not _is_identifier(event_id)
			or seen_ids.has(event_id)
			or event_type
			not in RelationshipEventData.ALLOWED_EVENT_TYPES
			or not _is_integer_number(delta_value)
			or (
				not source_chapter_id.is_empty()
				and not _is_identifier(source_chapter_id)
			)
			or description.is_empty()
		):
			return {}
		var delta := int(delta_value)
		if event_type in PROTECTED_EVENT_TYPES and delta < 0:
			return {}
		seen_ids[event_id] = true
		events.append(
			{
				"event_id": event_id,
				"event_type": str(event_type),
				"permanent_delta": delta,
				"source_chapter_id": source_chapter_id,
				"description": description,
			}
		)
	return {
		"permanent_bond": int(bond_value),
		"boundary_event_count": int(boundary_value),
		"events": events,
	}


static func _collect_event_ids(characters: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for state_value: Variant in characters.values():
		if not state_value is Dictionary:
			continue
		var events_value: Variant = (
			state_value as Dictionary
		).get("events", [])
		if not events_value is Array:
			continue
		for event_value: Variant in events_value:
			if event_value is Dictionary:
				result[str(event_value.get("event_id", ""))] = true
	return result


static func _is_event_command_well_formed(
	event: Dictionary
) -> bool:
	for key: String in [
		"event_id",
		"character_id",
		"event_type",
		"source_chapter_id",
		"description",
	]:
		var value: Variant = event.get(key, null)
		if not value is String and not value is StringName:
			return false
	return _is_integer_number(event.get("permanent_delta", null))


static func _is_integer_number(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		return is_equal_approx(value, floorf(value))
	return false


static func _is_identifier(value: String) -> bool:
	if value.is_empty() or value.length() > 96:
		return false
	for index: int in range(value.length()):
		var code := value.unicode_at(index)
		var allowed := (
			(code >= 48 and code <= 57)
			or (code >= 65 and code <= 90)
			or (code >= 97 and code <= 122)
			or code == 45
			or code == 95
		)
		if not allowed:
			return false
	return true
