extends RefCounted
class_name ChapterFrameworkController

signal view_model_changed(view_model: ChapterFrameworkViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal wait_interaction_requested(interaction: Dictionary)
signal silent_mode_requested(mode: Dictionary)

var current_view_model := ChapterFrameworkViewModel.new()

var _requested_chapter_id: StringName = &""
var _expected_scene_chapter_id: StringName = &""
var _frameworks: Array[ChapterFrameworkData] = []
var _chapters: Array[ChapterContentData] = []
var _framework: ChapterFrameworkData
var _chapter: ChapterContentData
var _wait_interactions: Array[WaitConsentInteractionData] = []
var _wait_interaction: WaitConsentInteractionData
var _silent_mode: SilentModeData
var _failure_records: Array[FailureRecordData] = []
var _failure_record_state: Dictionary = (
	FailureRecordState.empty_state()
)
var _failure_record_status: StringName = &"READY"
var _failure_record_message: String = ""
var _pending_failure_operation: StringName = &""
var _chapter_view: Dictionary = {}
var _state: StringName = &"LOADING"
var _status_message: String = "正在读取章节框架…"
var _locked: bool = false
var _loader := ChapterFrameworkLoader.new()
var _voiced_loader := VoicedChapterFrameworkLoader.new()
var _wait_loader := WaitConsentInteractionLoader.new()
var _silent_loader := SilentModeLoader.new()
var _failure_record_loader := FailureRecordLoader.new()


func _init(
	payload: Dictionary = {},
	expected_scene_chapter_id: StringName = &""
) -> void:
	_requested_chapter_id = StringName(
		payload.get("chapter_id", expected_scene_chapter_id)
	)
	_expected_scene_chapter_id = expected_scene_chapter_id
	_load_framework()


func retry_load() -> void:
	if _locked or _state != &"ERROR":
		return
	_state = &"LOADING"
	_status_message = "正在重新读取章节框架…"
	_publish()
	_load_framework()


func request_previous() -> void:
	_request_neighbor(_framework.previous_chapter_id if _framework else &"")


func request_next() -> void:
	_request_neighbor(_framework.next_chapter_id if _framework else &"")


func request_catalog() -> void:
	if _locked or _state != &"NORMAL" or _framework == null:
		return
	var framework_index := (
		_framework_order().find(
			_framework.chapter_id
		)
	)
	if framework_index < 0:
		return
	_lock_navigation()
	navigation_requested.emit(
		&"chapter",
		{
			"chapter_index": framework_index + 2,
			"replace": true,
		}
	)


func request_back() -> void:
	if not _locked and _state == &"NORMAL":
		navigation_requested.emit(&"back", {})


func request_wait_interaction() -> void:
	if (
		_locked
		or _state != &"NORMAL"
		or _wait_interaction == null
	):
		return
	wait_interaction_requested.emit(
		_wait_interaction.to_interaction_dictionary()
	)


func request_silent_mode() -> void:
	if (
		_locked
		or _state != &"NORMAL"
		or _silent_mode == null
		or _requested_chapter_id != &"C11"
	):
		return
	silent_mode_requested.emit(_silent_mode.to_dictionary())


func request_save_failure_record(
	record_id: StringName
) -> bool:
	if (
		_locked
		or _state != &"NORMAL"
		or _failure_record_status == &"ERROR"
	):
		return false
	var record := _failure_record_loader.find_record(
		_failure_records,
		record_id
	)
	if (
		record == null
		or record.source_chapter_id != _requested_chapter_id
		or FailureRecordState.has_saved(
			_failure_record_state,
			record_id
		)
	):
		return false
	_pending_failure_operation = &"SAVE"
	return await _save_failure_record_update(
		{"saved_record_ids": [record_id]},
		"正在永久保存「%s」…" % record.display_name
	)


func request_read_failure_records() -> bool:
	if (
		_locked
		or _state != &"NORMAL"
		or _requested_chapter_id != &"C16"
		or _failure_record_status == &"ERROR"
		or not FailureRecordState.has_all_saved(
			_failure_record_state
		)
		or FailureRecordState.c16_read_complete(
			_failure_record_state
		)
	):
		return false
	_pending_failure_operation = &"READ_C16"
	return await _save_failure_record_update(
		{
			"c16_read_record_ids": (
				FailureRecordState.RECORD_IDS.duplicate()
			),
		},
		"正在让 C16 读取五件失败记录…"
	)


func retry_failure_record_save() -> bool:
	if (
		_locked
		or _state != &"NORMAL"
		or _failure_record_status != &"ERROR"
		or _pending_failure_operation == &""
		or not SaveService.has_pending_retry()
	):
		return false
	_locked = true
	_failure_record_status = &"SAVING"
	_failure_record_message = "正在重试保存失败记录…"
	_rebuild_and_publish()
	var saved: bool = await SaveService.retry_last_operation()
	return _complete_failure_record_save(saved)


func is_locked() -> bool:
	return _locked


func _request_neighbor(chapter_id: StringName) -> void:
	if (
		_locked
		or _state != &"NORMAL"
		or chapter_id == &""
	):
		return
	var target := _loader.find_framework(
		_frameworks,
		chapter_id
	)
	if target == null:
		return
	var payload := _loader.navigation_payload(target, true)
	if payload.is_empty():
		return
	_lock_navigation()
	navigation_requested.emit(&"seion_chapter", payload)


func _lock_navigation() -> void:
	_locked = true
	_status_message = "正在前往下一段回声…"
	_publish()


func _load_framework() -> void:
	if (
		_expected_scene_chapter_id != &""
		and _requested_chapter_id
		!= _expected_scene_chapter_id
	):
		_set_error(
			[
				"场景章节 %s 与请求章节 %s 不一致"
				% [
					_expected_scene_chapter_id,
					_requested_chapter_id,
				],
			]
		)
		return
	var payload := _loader.load_all()
	if not bool(payload.get("ok", false)):
		_set_error(payload.get("errors", []))
		return
	_frameworks = _frameworks_from(
		payload.get("frameworks", [])
	)
	_chapters = _chapters_from(payload.get("chapters", []))
	var voiced_payload := _voiced_loader.load_all()
	if not bool(voiced_payload.get("ok", false)):
		_set_error(voiced_payload.get("errors", []))
		return
	for voiced_framework: VoicedChapterFrameworkData in (
		_voiced_frameworks_from(
			voiced_payload.get("frameworks", [])
		)
	):
		_frameworks.append(voiced_framework)
	var failure_payload := _failure_record_loader.load_all()
	if not bool(failure_payload.get("ok", false)):
		_set_error(failure_payload.get("errors", []))
		return
	_failure_records = _failure_records_from(
		failure_payload.get("records", [])
	)
	_failure_record_state = SaveService.failure_record_state()
	if _failure_record_state.is_empty():
		_failure_record_state = FailureRecordState.empty_state()
	_failure_record_status = &"READY"
	_failure_record_message = ""
	_pending_failure_operation = &""
	var wait_payload := _wait_loader.load_all()
	if not bool(wait_payload.get("ok", false)):
		_set_error(wait_payload.get("errors", []))
		return
	_wait_interactions = _wait_interactions_from(
		wait_payload.get("interactions", [])
	)
	var silent_payload := _silent_loader.load_mode()
	if not bool(silent_payload.get("ok", false)):
		_set_error(silent_payload.get("errors", []))
		return
	var silent_value: Variant = silent_payload.get("mode")
	if not silent_value is SilentModeData:
		_set_error(["完全静音配置未生成有效模型"])
		return
	_silent_mode = silent_value as SilentModeData
	_framework = _loader.find_framework(
		_frameworks,
		_requested_chapter_id
	)
	_chapter = _loader.find_chapter(
		_chapters,
		_requested_chapter_id
	)
	if _framework == null or _chapter == null:
		_set_error(
			["未知章节框架：%s" % _requested_chapter_id]
		)
		return
	var chapter_wait_interactions := _wait_loader.find_for_chapter(
		_wait_interactions,
		_requested_chapter_id
	)
	_wait_interaction = (
		chapter_wait_interactions[0]
		if not chapter_wait_interactions.is_empty()
		else null
	)
	if _requested_chapter_id != _silent_mode.chapter_id:
		_silent_mode = null
	_chapter_view = _build_chapter_view()
	_state = &"NORMAL"
	_status_message = "章节框架已就绪"
	_locked = false
	_publish()


func _build_chapter_view() -> Dictionary:
	var index := _framework_order().find(
		_framework.chapter_id
	)
	var learning_unit := (
		_chapter.learning_units[0]
		as LearningUnitData
	)
	var learning_view := _learning_view(learning_unit)
	var encounter: EncounterData = (
		_chapter.encounters[0] as EncounterData
		if not _chapter.encounters.is_empty()
		else null
	)
	var encounter_view := _encounter_view(encounter)
	var voiced_view := _voiced_framework_view(_framework)
	var failure_record_view := _failure_record_view()
	return {
		"id": _chapter.chapter_id,
		"release_arc": _chapter.release_arc,
		"title": _chapter.source_chapter,
		"duration": _chapter.duration,
		"location": _chapter.location,
		"core": _chapter.core,
		"goal": _chapter.goal,
		"learning": learning_unit.focus,
		"learning_unit_id": learning_view.get("unit_id", &""),
		"learning_kana": learning_view.get("kana", PackedStringArray()),
		"learning_vocabulary": learning_view.get(
			"vocabulary",
			PackedStringArray()
		),
		"learning_question_modes": learning_view.get(
			"question_modes",
			[]
		),
		"learning_question_labels": learning_view.get(
			"question_labels",
			PackedStringArray()
		),
		"learning_review_direction": learning_view.get(
			"review_direction",
			""
		),
		"learning_review_ids": learning_view.get(
			"review_unit_ids",
			[]
		),
		"learning_safety": learning_view.get(
			"emotional_safety",
			&"normal"
		),
		"encounter": _chapter.encounter_summary,
		"encounter_configured": encounter_view.get(
			"configured",
			false
		),
		"encounter_id": encounter_view.get(
			"encounter_id",
			&""
		),
		"encounter_name": encounter_view.get("name", ""),
		"encounter_goal": encounter_view.get("goal", ""),
		"encounter_mechanics": encounter_view.get(
			"mechanics",
			""
		),
		"encounter_phases": encounter_view.get("phases", []),
		"encounter_phase_labels": encounter_view.get(
			"phase_labels",
			PackedStringArray()
		),
		"encounter_presentation_requests": encounter_view.get(
			"presentation_requests",
			PackedStringArray()
		),
		"encounter_resolution": encounter_view.get(
			"resolution",
			""
		),
		"encounter_settlement_requests": encounter_view.get(
			"settlement_requests",
			PackedStringArray()
		),
		"wait_interaction_configured": (
			_wait_interaction != null
		),
		"wait_interaction": (
			_wait_interaction.to_interaction_dictionary()
			if _wait_interaction != null
			else {}
		),
		"silent_mode_configured": _silent_mode != null,
		"silent_mode": (
			_silent_mode.to_dictionary()
			if _silent_mode != null
			else {}
		),
		"voiced_framework_configured": voiced_view.get(
			"configured",
			false
		),
		"voicing_stage": voiced_view.get(
			"voicing_stage",
			&""
		),
		"voiced_kana": voiced_view.get(
			"voiced_kana",
			PackedStringArray()
		),
		"white_bell_deletion": voiced_view.get(
			"white_bell_deletion",
			{}
		),
		"failure_records_configured": failure_record_view.get(
			"configured",
			false
		),
		"failure_records": failure_record_view.get(
			"records",
			[]
		),
		"failure_record_status": failure_record_view.get(
			"status",
			&"READY"
		),
		"failure_record_message": failure_record_view.get(
			"message",
			""
		),
		"failure_record_saved_count": failure_record_view.get(
			"saved_count",
			0
		),
		"failure_record_total": failure_record_view.get(
			"total",
			FailureRecordState.RECORD_IDS.size()
		),
		"failure_records_c16_mode": failure_record_view.get(
			"c16_mode",
			false
		),
		"failure_records_c16_can_read": failure_record_view.get(
			"c16_can_read",
			false
		),
		"failure_records_c16_read_complete": (
			failure_record_view.get(
				"c16_read_complete",
				false
			)
		),
		"acceptance": _chapter.acceptance,
		"rewards": " · ".join(
			PackedStringArray(_chapter.rewards)
		),
		"scene_path": _framework.scene_path,
		"previous_id": _framework.previous_chapter_id,
		"previous_title": _neighbor_title(
			_framework.previous_chapter_id
		),
		"next_id": _framework.next_chapter_id,
		"next_title": _neighbor_title(
			_framework.next_chapter_id
		),
		"mock_status": _framework.mock_status,
		"mock_checkpoint_id": _framework.mock_checkpoint_id,
		"mock_story_progress": _framework.mock_story_progress,
		"mock_encounter_state": (
			_framework.mock_encounter_state
		),
		"mock_learning_state": _framework.mock_learning_state,
		"navigation_index": index,
		"navigation_total": (
			_framework_order().size()
		),
	}


func _failure_record_view() -> Dictionary:
	var visible_records: Array[FailureRecordData] = (
		_failure_records
		if _requested_chapter_id == &"C16"
		else _failure_record_loader.records_for_source(
			_failure_records,
			_requested_chapter_id
		)
	)
	if visible_records.is_empty():
		return {"configured": false}
	var saved_ids := _failure_state_ids("saved_record_ids")
	var read_ids := _failure_state_ids(
		"c16_read_record_ids"
	)
	var record_views: Array[Dictionary] = []
	for record: FailureRecordData in visible_records:
		var saved := record.record_id in saved_ids
		record_views.append(
			record.to_view_dictionary(
				saved,
				record.record_id in read_ids,
				(
					record.source_chapter_id
					== _requested_chapter_id
					and not saved
					and _failure_record_status == &"READY"
				)
			)
		)
	var all_saved := FailureRecordState.has_all_saved(
		_failure_record_state
	)
	var read_complete := (
		FailureRecordState.c16_read_complete(
			_failure_record_state
		)
	)
	var message := _failure_record_message
	if message.is_empty():
		if _requested_chapter_id == &"C16":
			if read_complete:
				message = "C16 已按原貌读取五件失败记录。"
			elif all_saved:
				message = "五件失败记录已保存，可以贴回白钟。"
			else:
				message = "C16 等待失败记录：%d / %d" % [
					saved_ids.size(),
					FailureRecordState.RECORD_IDS.size(),
				]
		else:
			var local_saved := 0
			for record: FailureRecordData in visible_records:
				if record.record_id in saved_ids:
					local_saved += 1
			message = (
				"本章失败记录已永久保存。"
				if local_saved == visible_records.size()
				else "保存失败本身，不把它改写成正确答案。"
			)
	return {
		"configured": true,
		"records": record_views,
		"status": _failure_record_status,
		"message": message,
		"saved_count": saved_ids.size(),
		"total": FailureRecordState.RECORD_IDS.size(),
		"c16_mode": _requested_chapter_id == &"C16",
		"c16_can_read": (
			_requested_chapter_id == &"C16"
			and all_saved
			and not read_complete
			and _failure_record_status == &"READY"
		),
		"c16_read_complete": read_complete,
	}


func _voiced_framework_view(
	framework: ChapterFrameworkData
) -> Dictionary:
	if not framework is VoicedChapterFrameworkData:
		return {"configured": false}
	var voiced := framework as VoicedChapterFrameworkData
	return {
		"configured": true,
		"voicing_stage": voiced.voicing_stage,
		"voiced_kana": voiced.voiced_kana.duplicate(),
		"white_bell_deletion": (
			voiced.deletion_state.to_dictionary()
			if voiced.deletion_state != null
			else {}
		),
	}


func _learning_view(unit: LearningUnitData) -> Dictionary:
	var question_labels := PackedStringArray()
	for mode: StringName in unit.allowed_question_modes:
		question_labels.append(_question_mode_label(mode))
	return {
		"unit_id": unit.unit_id,
		"kana": unit.kana.duplicate(),
		"vocabulary": unit.vocabulary_ids.duplicate(),
		"question_modes": unit.allowed_question_modes.duplicate(),
		"question_labels": question_labels,
		"review_direction": unit.review_direction,
		"review_unit_ids": unit.review_unit_ids.duplicate(),
		"emotional_safety": unit.emotional_safety_tag,
	}


func _encounter_view(encounter: EncounterData) -> Dictionary:
	if encounter == null:
		return {
			"configured": false,
			"name": "无独立遭遇配置",
			"goal": _chapter.encounter_summary,
		}
	var phase_views: Array[Dictionary] = []
	var phase_labels := PackedStringArray()
	for index: int in range(encounter.phases.size()):
		var phase := encounter.phases[index]
		phase_views.append(
			{
				"phase_id": phase.phase_id,
				"name": phase.display_name,
				"objective": phase.objective,
				"presentation_requests": (
					phase.presentation_requests.duplicate()
				),
				"completion_condition": (
					phase.completion_condition
				),
			}
		)
		phase_labels.append(
			"%02d %s" % [index + 1, phase.display_name]
		)
	return {
		"configured": true,
		"encounter_id": encounter.encounter_id,
		"name": encounter.display_name,
		"goal": encounter.goal,
		"mechanics": encounter.mechanics,
		"phases": phase_views,
		"phase_labels": phase_labels,
		"presentation_requests": (
			encounter.flattened_presentation_requests()
		),
		"resolution": encounter.resolution_rule,
		"settlement_requests": (
			encounter.settlement_requests.duplicate()
		),
	}


func _question_mode_label(mode: StringName) -> String:
	match mode:
		&"SELECT":
			return "选择"
		&"INPUT":
			return "输入"
		&"SORT":
			return "排序"
	return str(mode)


func _save_failure_record_update(
	update: Dictionary,
	message: String
) -> bool:
	_locked = true
	_failure_record_status = &"SAVING"
	_failure_record_message = message
	_rebuild_and_publish()
	var saved: bool = await SaveService.update_chapter_state(
		{"failure_record_state": update}
	)
	return _complete_failure_record_save(saved)


func _complete_failure_record_save(saved: bool) -> bool:
	_locked = false
	if saved:
		_failure_record_state = SaveService.failure_record_state()
		_failure_record_status = &"READY"
		_failure_record_message = ""
		_pending_failure_operation = &""
	else:
		_failure_record_status = &"ERROR"
		_failure_record_message = (
			"失败记录尚未保存：%s"
			% SaveService.last_error_message
		)
	_rebuild_and_publish()
	return saved


func _rebuild_and_publish() -> void:
	if _framework != null and _chapter != null:
		_chapter_view = _build_chapter_view()
	_publish()


func _failure_state_ids(key: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	var value: Variant = _failure_record_state.get(key, [])
	if value is Array:
		for entry: Variant in value:
			result.append(StringName(entry))
	return result


func _neighbor_title(chapter_id: StringName) -> String:
	if chapter_id == &"":
		return ""
	var chapter := _loader.find_chapter(
		_chapters,
		chapter_id
	)
	return chapter.source_chapter if chapter != null else ""


func _set_error(errors_value: Variant) -> void:
	_framework = null
	_chapter = null
	_wait_interaction = null
	_silent_mode = null
	_failure_records.clear()
	_failure_record_state = FailureRecordState.empty_state()
	_failure_record_status = &"READY"
	_failure_record_message = ""
	_pending_failure_operation = &""
	_chapter_view.clear()
	_state = &"ERROR"
	_locked = false
	var first_error := "未知章节框架错误"
	if errors_value is Array and not errors_value.is_empty():
		first_error = str(errors_value[0])
	_status_message = "章节框架读取失败：%s" % first_error
	_publish()


func _publish() -> void:
	current_view_model = ChapterFrameworkViewModel.new(
		_state,
		_status_message,
		_chapter_view,
		_locked
	)
	view_model_changed.emit(current_view_model)


func _frameworks_from(
	value: Variant
) -> Array[ChapterFrameworkData]:
	var result: Array[ChapterFrameworkData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterFrameworkData:
				result.append(entry as ChapterFrameworkData)
	return result


func _voiced_frameworks_from(
	value: Variant
) -> Array[VoicedChapterFrameworkData]:
	var result: Array[VoicedChapterFrameworkData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is VoicedChapterFrameworkData:
				result.append(
					entry as VoicedChapterFrameworkData
				)
	return result


func _failure_records_from(
	value: Variant
) -> Array[FailureRecordData]:
	var result: Array[FailureRecordData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is FailureRecordData:
				result.append(entry as FailureRecordData)
	return result


func _framework_order() -> Array[StringName]:
	var result := ChapterFrameworkLoader.EXPECTED_IDS.duplicate()
	result.append_array(
		VoicedChapterFrameworkLoader.EXPECTED_IDS
	)
	return result


func _chapters_from(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result


func _wait_interactions_from(
	value: Variant
) -> Array[WaitConsentInteractionData]:
	var result: Array[WaitConsentInteractionData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is WaitConsentInteractionData:
				result.append(
					entry as WaitConsentInteractionData
				)
	return result
