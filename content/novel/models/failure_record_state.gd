extends RefCounted
class_name FailureRecordState

const RECORD_IDS: Array[StringName] = [
	&"REC-FAILURE-PLAN",
	&"REC-WRONG-LYRICS",
	&"REC-ZERO-JOKE",
	&"REC-REVERSED-MAP",
	&"REC-FAILED-PHOTO",
]
const ALLOWED_KEYS: Array[StringName] = [
	&"saved_record_ids",
	&"c16_read_record_ids",
]
const FORBIDDEN_KEYS: Array[StringName] = [
	&"sold_record_ids",
	&"dismantled_record_ids",
	&"extracted_record_ids",
	&"deleted_record_ids",
	&"consumed_record_ids",
]


static func empty_state() -> Dictionary:
	return {
		"saved_record_ids": [],
		"c16_read_record_ids": [],
	}


static func normalize(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var state := value as Dictionary
	for key_value: Variant in state:
		var key := StringName(key_value)
		if key not in ALLOWED_KEYS:
			return {}
	for forbidden_key: StringName in FORBIDDEN_KEYS:
		if state.has(forbidden_key):
			return {}
	var saved_result := _normalized_ids(
		state.get("saved_record_ids", [])
	)
	var read_result := _normalized_ids(
		state.get("c16_read_record_ids", [])
	)
	if (
		not bool(saved_result.get("ok", false))
		or not bool(read_result.get("ok", false))
	):
		return {}
	var saved_ids := _typed_ids(saved_result.get("ids", []))
	var read_ids := _typed_ids(read_result.get("ids", []))
	if not read_ids.is_empty():
		if read_ids != RECORD_IDS or saved_ids != RECORD_IDS:
			return {}
	return {
		"saved_record_ids": saved_ids,
		"c16_read_record_ids": read_ids,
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
		var key := StringName(key_value)
		if key not in ALLOWED_KEYS:
			return {}
	var saved_ids := _typed_ids(
		current.get("saved_record_ids", [])
	)
	if update.has("saved_record_ids"):
		var saved_update := _normalized_ids(
			update.get("saved_record_ids", [])
		)
		if not bool(saved_update.get("ok", false)):
			return {}
		for record_id: StringName in _typed_ids(
			saved_update.get("ids", [])
		):
			if record_id not in saved_ids:
				saved_ids.append(record_id)
		saved_ids = _ordered_ids(saved_ids)
	var read_ids := _typed_ids(
		current.get("c16_read_record_ids", [])
	)
	if update.has("c16_read_record_ids"):
		var read_update := _normalized_ids(
			update.get("c16_read_record_ids", [])
		)
		if not bool(read_update.get("ok", false)):
			return {}
		var requested_read_ids := _typed_ids(
			read_update.get("ids", [])
		)
		if (
			requested_read_ids != RECORD_IDS
			or saved_ids != RECORD_IDS
		):
			return {}
		read_ids = RECORD_IDS.duplicate()
	return normalize(
		{
			"saved_record_ids": saved_ids,
			"c16_read_record_ids": read_ids,
		}
	)


static func has_saved(
	state_value: Variant,
	record_id: StringName
) -> bool:
	var state := normalize(state_value)
	if state.is_empty():
		return false
	return record_id in _typed_ids(
		state.get("saved_record_ids", [])
	)


static func has_all_saved(state_value: Variant) -> bool:
	var state := normalize(state_value)
	return (
		not state.is_empty()
		and _typed_ids(
			state.get("saved_record_ids", [])
		) == RECORD_IDS
	)


static func c16_read_complete(state_value: Variant) -> bool:
	var state := normalize(state_value)
	return (
		not state.is_empty()
		and _typed_ids(
			state.get("c16_read_record_ids", [])
		) == RECORD_IDS
	)


static func _normalized_ids(value: Variant) -> Dictionary:
	if not value is Array:
		return {"ok": false, "ids": []}
	var ids: Array[StringName] = []
	for entry: Variant in value:
		if not entry is String and not entry is StringName:
			return {"ok": false, "ids": []}
		var record_id := StringName(entry)
		if record_id not in RECORD_IDS or record_id in ids:
			return {"ok": false, "ids": []}
		ids.append(record_id)
	return {
		"ok": true,
		"ids": _ordered_ids(ids),
	}


static func _ordered_ids(
	ids: Array[StringName]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for record_id: StringName in RECORD_IDS:
		if record_id in ids:
			result.append(record_id)
	return result


static func _typed_ids(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if value is Array:
		for entry: Variant in value:
			result.append(StringName(entry))
	return result
