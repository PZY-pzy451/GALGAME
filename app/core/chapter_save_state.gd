extends RefCounted
class_name ChapterSaveState

const SCHEMA_VERSION: int = 4
const DEFAULT_CHAPTER_ID: StringName = &"P00"
const DEFAULT_STORY_NODE_ID: StringName = &"P00_MIRROR_BREATHING"
const ALLOWED_SAFE_ROUTES: Array[StringName] = [
	&"home",
	&"narrative",
	&"c01_story",
]


static func new_game_snapshot() -> Dictionary:
	return {
		"_schema_version": SCHEMA_VERSION,
		"story_progress": {
			"chapter_id": str(DEFAULT_CHAPTER_ID),
			"node_id": str(DEFAULT_STORY_NODE_ID),
		},
		"choice_flags": {},
		"learning_progress": {
			"learned_count": 3,
			"units": {},
		},
		"relationship_state": RelationshipState.empty_state(),
		"failure_record_state": FailureRecordState.empty_state(),
		"ending_state": EndingState.empty_state(),
		"safe_checkpoint": {
			"route": "home",
			"chapter_id": str(DEFAULT_CHAPTER_ID),
			"story_node_id": str(DEFAULT_STORY_NODE_ID),
			"after_battle": false,
			"narrative_index": 0,
		},
		"display_summary": {
			"chapter": "序章 · 失落的声音",
			"progress": 8,
			"updated_at": "刚刚",
		},
	}


static func new_game_plus_snapshot(snapshot: Dictionary) -> Dictionary:
	var current := normalize_snapshot(snapshot)
	if current.is_empty():
		return {}
	var ending := EndingState.normalize(
		current.get("ending_state", {})
	)
	if (
		ending.is_empty()
		or not EndingState.epilogue_complete(ending)
		or not bool(
			ending.get("new_game_plus_unlocked", false)
		)
	):
		return {}
	var advanced_ending := EndingState.merge(
		ending,
		{
			"run_number": (
				EndingState.run_number(ending) + 1
			),
		}
	)
	if advanced_ending.is_empty():
		return {}
	var result := new_game_snapshot()
	for preserved_key: StringName in [
		&"learning_progress",
		&"relationship_state",
		&"failure_record_state",
	]:
		result[preserved_key] = current.get(
			preserved_key,
			{}
		).duplicate(true)
	result["ending_state"] = advanced_ending
	return normalize_snapshot(result)


static func normalize_snapshot(snapshot: Dictionary) -> Dictionary:
	if snapshot.is_empty():
		return {}
	var candidate := snapshot.duplicate(true)
	var version_value: Variant = candidate.get("_schema_version", 1)
	if (
		not _is_number(version_value)
		or int(version_value) < 1
		or int(version_value) > SCHEMA_VERSION
	):
		return {}
	var version := int(version_value)
	var has_structured_core := (
		candidate.has("story_progress")
		and candidate.has("choice_flags")
		and candidate.has("learning_progress")
		and candidate.has("safe_checkpoint")
		and candidate.has("display_summary")
	)
	if version == 1 or not has_structured_core:
		candidate = _migrate_legacy_snapshot(candidate)
		if candidate.is_empty():
			return {}
	elif version == 2:
		candidate["failure_record_state"] = (
			FailureRecordState.empty_state()
		)
		candidate["ending_state"] = EndingState.empty_state()
		candidate["_schema_version"] = SCHEMA_VERSION
	elif version == 3:
		candidate["ending_state"] = EndingState.empty_state()
		candidate["_schema_version"] = SCHEMA_VERSION
	elif (
		not candidate.has("failure_record_state")
		or not candidate.has("ending_state")
	):
		return {}

	var story := _normalize_story_progress(
		candidate.get("story_progress", {})
	)
	var flags := _normalize_choice_flags(
		candidate.get("choice_flags", {})
	)
	var learning := _normalize_learning_progress(
		candidate.get("learning_progress", {})
	)
	var relationships := RelationshipState.normalize(
		candidate.get(
			"relationship_state",
			RelationshipState.empty_state()
		)
	)
	var failure_records := FailureRecordState.normalize(
		candidate.get("failure_record_state", {})
	)
	var ending := EndingState.normalize(
		candidate.get("ending_state", {})
	)
	var checkpoint := _normalize_safe_checkpoint(
		candidate.get("safe_checkpoint", {})
	)
	var display := _normalize_display_summary(
		candidate.get("display_summary", {})
	)
	var flags_input: Variant = candidate.get("choice_flags", {})
	var flags_invalid := (
		not flags_input is Dictionary
		or (
			flags.is_empty()
			and not (flags_input as Dictionary).is_empty()
		)
	)
	if (
		story.is_empty()
		or flags_invalid
		or learning.is_empty()
		or relationships.is_empty()
		or failure_records.is_empty()
		or ending.is_empty()
		or checkpoint.is_empty()
		or display.is_empty()
	):
		return {}
	return {
		"_schema_version": SCHEMA_VERSION,
		"story_progress": story,
		"choice_flags": flags,
		"learning_progress": learning,
		"relationship_state": relationships,
		"failure_record_state": failure_records,
		"ending_state": ending,
		"safe_checkpoint": checkpoint,
		"display_summary": display,
	}


static func apply_update(
	snapshot: Dictionary,
	update: Dictionary
) -> Dictionary:
	if update.is_empty():
		return {}
	var candidate := (
		normalize_snapshot(snapshot)
		if not snapshot.is_empty()
		else new_game_snapshot()
	)
	if candidate.is_empty():
		return {}

	if update.has("story_progress"):
		var story_value: Variant = update.get("story_progress")
		if not story_value is Dictionary:
			return {}
		candidate["story_progress"] = (
			story_value as Dictionary
		).duplicate(true)

	if update.has("choice_flags"):
		var flags_value: Variant = update.get("choice_flags")
		if not flags_value is Dictionary:
			return {}
		var merged_flags: Dictionary = candidate.get(
			"choice_flags",
			{}
		).duplicate(true)
		merged_flags.merge(
			(flags_value as Dictionary).duplicate(true),
			true
		)
		candidate["choice_flags"] = merged_flags

	if update.has("learning_progress"):
		var learning_value: Variant = update.get(
			"learning_progress"
		)
		if not learning_value is Dictionary:
			return {}
		candidate["learning_progress"] = _merge_learning_progress(
			candidate.get("learning_progress", {}),
			learning_value as Dictionary
		)

	if update.has("relationship_state"):
		var relationships_value: Variant = update.get(
			"relationship_state"
		)
		var relationships := RelationshipState.normalize(
			relationships_value
		)
		if relationships.is_empty():
			return {}
		candidate["relationship_state"] = relationships

	if update.has("relationship_events"):
		var known_character_ids := _known_character_ids()
		if known_character_ids.is_empty():
			return {}
		var relationships := RelationshipState.apply_events(
			candidate.get(
				"relationship_state",
				RelationshipState.empty_state()
			),
			update.get("relationship_events"),
			known_character_ids
		)
		if relationships.is_empty():
			return {}
		candidate["relationship_state"] = relationships

	if update.has("failure_record_state"):
		var failure_records := FailureRecordState.merge(
			candidate.get(
				"failure_record_state",
				FailureRecordState.empty_state()
			),
			update.get("failure_record_state")
		)
		if failure_records.is_empty():
			return {}
		candidate["failure_record_state"] = failure_records

	if update.has("ending_state"):
		var ending := EndingState.merge(
			candidate.get(
				"ending_state",
				EndingState.empty_state()
			),
			update.get("ending_state")
		)
		if ending.is_empty():
			return {}
		candidate["ending_state"] = ending

	if update.has("safe_checkpoint"):
		var checkpoint_value: Variant = update.get(
			"safe_checkpoint"
		)
		if not checkpoint_value is Dictionary:
			return {}
		candidate["safe_checkpoint"] = (
			checkpoint_value as Dictionary
		).duplicate(true)

	if update.has("display_summary"):
		var display_value: Variant = update.get("display_summary")
		if not display_value is Dictionary:
			return {}
		var merged_display: Dictionary = candidate.get(
			"display_summary",
			{}
		).duplicate(true)
		merged_display.merge(
			(display_value as Dictionary).duplicate(true),
			true
		)
		candidate["display_summary"] = merged_display

	candidate["_schema_version"] = SCHEMA_VERSION
	return normalize_snapshot(candidate)


static func apply_legacy_progress_update(
	snapshot: Dictionary,
	chapter_title: String,
	progress: int,
	learned: int,
	safe_node: StringName
) -> Dictionary:
	var current := (
		normalize_snapshot(snapshot)
		if not snapshot.is_empty()
		else new_game_snapshot()
	)
	if current.is_empty():
		return {}
	var chapter_id := _infer_chapter_id(chapter_title)
	var route := StringName(str(safe_node))
	if route not in ALLOWED_SAFE_ROUTES:
		route = &"home"
	var story: Dictionary = current.get(
		"story_progress",
		{}
	).duplicate(true)
	if chapter_id != &"legacy":
		story["chapter_id"] = str(chapter_id)
		if chapter_id == &"C01":
			story["node_id"] = (
				"C01_AFTER_BATTLE"
				if progress >= 34
				else "C01_FOREST_LANDING"
			)
	var checkpoint := {
		"route": str(route),
		"chapter_id": str(story.get("chapter_id", chapter_id)),
		"story_node_id": str(
			story.get("node_id", "LEGACY_NARRATIVE_000")
		),
		"after_battle": (
			chapter_id == &"C01"
			and progress >= 34
			and route == &"narrative"
		),
		"narrative_index": maxi(
			int(
				current.get(
					"safe_checkpoint",
					{}
				).get("narrative_index", 0)
			),
			0
		),
	}
	return apply_update(
		current,
		{
			"story_progress": story,
			"learning_progress": {
				"learned_count": maxi(
					learned,
					learned_count(current)
				),
				"units": {},
			},
			"safe_checkpoint": checkpoint,
			"display_summary": {
				"chapter": chapter_title.strip_edges(),
				"progress": clampi(progress, 0, 100),
				"updated_at": "刚刚",
			},
		}
	)


static func summary(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	if normalized.is_empty():
		return {}
	var display: Dictionary = normalized.get(
		"display_summary",
		{}
	)
	var checkpoint: Dictionary = normalized.get(
		"safe_checkpoint",
		{}
	)
	return {
		"chapter": display.get(
			"chapter",
			"序章 · 失落的声音"
		),
		"progress": display.get("progress", 0),
		"learned": learned_count(normalized),
		"updated_at": display.get("updated_at", "刚刚"),
		"safe_node": checkpoint.get("route", "home"),
	}


static func resume_target(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	if normalized.is_empty():
		return {}
	var checkpoint: Dictionary = normalized.get(
		"safe_checkpoint",
		{}
	)
	var route := StringName(checkpoint.get("route", &"home"))
	if route not in ALLOWED_SAFE_ROUTES:
		return {}
	var payload: Dictionary = {
		"resume": true,
		"story_flags": normalized.get(
			"choice_flags",
			{}
		).duplicate(true),
		"relationship_state": normalized.get(
			"relationship_state",
			RelationshipState.empty_state()
		).duplicate(true),
	}
	var chapter_id := StringName(
		checkpoint.get("chapter_id", &"")
	)
	var story_node_id := StringName(
		checkpoint.get("story_node_id", &"")
	)
	if route in [&"narrative", &"c01_story"]:
		payload["chapter_id"] = chapter_id
		payload["story_node_id"] = story_node_id
		payload["after_battle"] = bool(
			checkpoint.get("after_battle", false)
		)
		payload["narrative_index"] = maxi(
			int(checkpoint.get("narrative_index", 0)),
			0
		)
	return {
		"route": route,
		"payload": payload,
	}


static func story_progress(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get("story_progress", {}).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func choice_flags(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get("choice_flags", {}).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func learning_progress(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get("learning_progress", {}).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func relationship_state(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get(
			"relationship_state",
			RelationshipState.empty_state()
		).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func failure_record_state(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get(
			"failure_record_state",
			FailureRecordState.empty_state()
		).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func ending_state(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get(
			"ending_state",
			EndingState.empty_state()
		).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func safe_checkpoint(snapshot: Dictionary) -> Dictionary:
	var normalized := normalize_snapshot(snapshot)
	return (
		normalized.get("safe_checkpoint", {}).duplicate(true)
		if not normalized.is_empty()
		else {}
	)


static func learned_count(snapshot: Dictionary) -> int:
	var learning_value: Variant = snapshot.get(
		"learning_progress",
		{}
	)
	if not learning_value is Dictionary:
		return 0
	return maxi(
		int((learning_value as Dictionary).get("learned_count", 0)),
		0
	)


static func _migrate_legacy_snapshot(snapshot: Dictionary) -> Dictionary:
	var chapter_value: Variant = snapshot.get("chapter", null)
	var progress_value: Variant = snapshot.get("progress", null)
	var learned_value: Variant = snapshot.get("learned", null)
	var updated_value: Variant = snapshot.get("updated_at", null)
	if (
		not chapter_value is String
		or str(chapter_value).strip_edges().is_empty()
		or not _is_number(progress_value)
		or not _is_number(learned_value)
		or not updated_value is String
	):
		return {}
	var progress_number := float(progress_value)
	if progress_number > 0.0 and progress_number <= 1.0:
		progress_number *= 100.0
	var progress := int(round(progress_number))
	var learned := int(learned_value)
	if progress < 0 or progress > 100 or learned < 0:
		return {}

	var chapter_title := str(chapter_value).strip_edges()
	var chapter_id := _infer_chapter_id(chapter_title)
	var legacy_index := maxi(
		int(snapshot.get("narrative_index", 0)),
		0
	)
	var safe_value := str(
		snapshot.get("safe_node", "home")
	).strip_edges()
	var route: StringName = &"home"
	var story_node_id := str(
		snapshot.get("story_node_id", "")
	).strip_edges()
	var after_battle := false
	if safe_value in ["narrative", "c01_story"]:
		route = StringName(safe_value)
	elif safe_value.begins_with("C01_"):
		route = &"c01_story"
		story_node_id = safe_value
	if chapter_id == &"C01":
		if story_node_id.is_empty():
			story_node_id = (
				"C01_AFTER_BATTLE"
				if progress >= 34
				else "C01_FOREST_LANDING"
			)
		if route == &"narrative":
			after_battle = progress >= 34
	elif story_node_id.is_empty():
		story_node_id = (
			str(DEFAULT_STORY_NODE_ID)
			if chapter_id == &"P00"
			else "LEGACY_NARRATIVE_%03d" % legacy_index
		)

	var flags_value: Variant = snapshot.get("story_flags", {})
	var flags: Dictionary = (
		(flags_value as Dictionary).duplicate(true)
		if flags_value is Dictionary
		else {}
	)
	return {
		"_schema_version": SCHEMA_VERSION,
		"story_progress": {
			"chapter_id": str(chapter_id),
			"node_id": story_node_id,
		},
		"choice_flags": flags,
		"learning_progress": {
			"learned_count": learned,
			"units": {},
		},
		"relationship_state": RelationshipState.empty_state(),
		"failure_record_state": FailureRecordState.empty_state(),
		"ending_state": EndingState.empty_state(),
		"safe_checkpoint": {
			"route": str(route),
			"chapter_id": str(chapter_id),
			"story_node_id": story_node_id,
			"after_battle": after_battle,
			"narrative_index": legacy_index,
		},
		"display_summary": {
			"chapter": chapter_title,
			"progress": progress,
			"updated_at": str(updated_value),
		},
	}


static func _normalize_story_progress(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var state := value as Dictionary
	var chapter_id := str(state.get("chapter_id", "")).strip_edges()
	var node_id := str(state.get("node_id", "")).strip_edges()
	if (
		not _is_state_id(chapter_id)
		or not _is_state_id(node_id)
	):
		return {}
	return {
		"chapter_id": chapter_id,
		"node_id": node_id,
	}


static func _normalize_choice_flags(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var result: Dictionary = {}
	for key_value: Variant in value:
		var key := str(key_value).strip_edges()
		var flag_value: Variant = value[key_value]
		if (
			not _is_state_id(key)
			or not _is_json_scalar(flag_value)
		):
			return {}
		result[key] = flag_value
	return result


static func _normalize_learning_progress(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var state := value as Dictionary
	var learned_value: Variant = state.get("learned_count", null)
	var units_value: Variant = state.get("units", null)
	if not _is_number(learned_value) or not units_value is Dictionary:
		return {}
	var learned := int(learned_value)
	if learned < 0:
		return {}
	var units: Dictionary = {}
	for unit_key_value: Variant in units_value:
		var unit_id := str(unit_key_value).strip_edges()
		var unit_value: Variant = units_value[unit_key_value]
		if not _is_state_id(unit_id) or not unit_value is Dictionary:
			return {}
		var unit := unit_value as Dictionary
		var completed_value: Variant = unit.get(
			"completed_steps",
			null
		)
		var total_value: Variant = unit.get("total_steps", null)
		if (
			not _is_number(completed_value)
			or not _is_number(total_value)
		):
			return {}
		var completed := int(completed_value)
		var total := int(total_value)
		if (
			completed < 0
			or total < 0
			or completed > total
		):
			return {}
		units[unit_id] = {
			"completed_steps": completed,
			"total_steps": total,
		}
	return {
		"learned_count": learned,
		"units": units,
	}


static func _normalize_safe_checkpoint(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var state := value as Dictionary
	var route := StringName(state.get("route", &""))
	var chapter_id := str(
		state.get("chapter_id", "")
	).strip_edges()
	var story_node_id := str(
		state.get("story_node_id", "")
	).strip_edges()
	var narrative_index_value: Variant = state.get(
		"narrative_index",
		0
	)
	var after_battle_value: Variant = state.get(
		"after_battle",
		false
	)
	if (
		route not in ALLOWED_SAFE_ROUTES
		or not _is_state_id(chapter_id)
		or not _is_state_id(story_node_id)
		or not _is_number(narrative_index_value)
		or int(narrative_index_value) < 0
		or not after_battle_value is bool
	):
		return {}
	return {
		"route": str(route),
		"chapter_id": chapter_id,
		"story_node_id": story_node_id,
		"after_battle": after_battle_value,
		"narrative_index": int(narrative_index_value),
	}


static func _normalize_display_summary(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var state := value as Dictionary
	var chapter_value: Variant = state.get("chapter", null)
	var progress_value: Variant = state.get("progress", null)
	var updated_value: Variant = state.get("updated_at", null)
	if (
		not chapter_value is String
		or str(chapter_value).strip_edges().is_empty()
		or not _is_number(progress_value)
		or not updated_value is String
	):
		return {}
	var progress := int(progress_value)
	if progress < 0 or progress > 100:
		return {}
	return {
		"chapter": str(chapter_value).strip_edges(),
		"progress": progress,
		"updated_at": str(updated_value),
	}


static func _merge_learning_progress(
	current_value: Variant,
	update: Dictionary
) -> Dictionary:
	if not current_value is Dictionary:
		return {}
	var current := current_value as Dictionary
	var merged: Dictionary = current.duplicate(true)
	if update.has("learned_count"):
		var count_value: Variant = update.get("learned_count")
		if not _is_number(count_value):
			return {}
		merged["learned_count"] = maxi(
			int(count_value),
			int(current.get("learned_count", 0))
		)
	var update_units_value: Variant = update.get("units", {})
	if not update_units_value is Dictionary:
		return {}
	var units: Dictionary = current.get("units", {}).duplicate(true)
	for unit_id: Variant in update_units_value:
		units[unit_id] = (
			update_units_value[unit_id].duplicate(true)
			if update_units_value[unit_id] is Dictionary
			else update_units_value[unit_id]
		)
	merged["units"] = units
	return merged


static func _infer_chapter_id(chapter_title: String) -> StringName:
	var title := chapter_title.strip_edges()
	if title.begins_with("序章"):
		return &"P00"
	if title.begins_with("第一章"):
		return &"C01"
	return &"legacy"


static func _is_state_id(value: String) -> bool:
	if value.is_empty() or value.length() > 96:
		return false
	for character: String in value:
		if (
			not character.to_upper() in "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
			and character not in "0123456789_-"
		):
			return false
	return true


static func _is_json_scalar(value: Variant) -> bool:
	return (
		value is bool
		or value is int
		or value is float
		or value is String
		or value is StringName
	)


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _known_character_ids() -> Array[StringName]:
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		return []
	var result: Array[StringName] = []
	var characters_value: Variant = payload.get("characters", [])
	if not characters_value is Array:
		return result
	for character_value: Variant in characters_value:
		if character_value is CharacterData:
			result.append(
				(character_value as CharacterData).character_id
			)
	return result
