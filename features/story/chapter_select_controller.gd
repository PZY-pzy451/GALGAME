extends RefCounted
class_name ChapterSelectController

signal view_model_changed(view_model: ChapterSelectViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)

const PLAYABLE_IDS: Array[StringName] = [&"P00", &"C01"]

var current_view_model: ChapterSelectViewModel

var _selected_index: int = 0
var _save_progress: int = 34
var _locked: bool = false
var _replay_mode: bool = false
var _ending_state: Dictionary = EndingState.empty_state()
var _chapters: Array[Dictionary] = []
var _loader := ChapterFrameworkLoader.new()
var _voiced_loader := VoicedChapterFrameworkLoader.new()


func _init(
	save_summary: Dictionary = {},
	initial_index: int = 0,
	replay_mode_requested: bool = false,
	ending_state_value: Dictionary = {}
) -> void:
	var progress_value := float(
		save_summary.get("progress", 34.0)
	)
	if progress_value > 0.0 and progress_value <= 1.0:
		progress_value *= 100.0
	_save_progress = clampi(
		int(round(progress_value)),
		0,
		100
	)
	var normalized_ending := EndingState.normalize(
		ending_state_value
	)
	if not normalized_ending.is_empty():
		_ending_state = normalized_ending
	_replay_mode = (
		replay_mode_requested
		and EndingState.epilogue_complete(_ending_state)
	)
	_chapters = _load_chapter_entries()
	_selected_index = clampi(
		initial_index,
		0,
		maxi(_chapters.size() - 1, 0)
	)
	current_view_model = _build_view_model()


func select_chapter(index: int) -> void:
	if _locked:
		return
	if index < 0 or index >= _chapters.size():
		return
	if index == _selected_index:
		return
	_selected_index = index
	_publish()


func request_enter_selected() -> void:
	if _locked or _chapters.is_empty():
		return
	var selected := current_view_model.selected_chapter
	if not bool(selected.get("unlocked", false)):
		overlay_requested.emit(
			&"message",
			{
				"title": "这段回声尚未开放",
				"body": str(
					selected.get(
						"lock_reason",
						"继续当前主线后开放。"
					)
				),
			}
		)
		return
	var route := StringName(selected.get("route", &""))
	if route not in [
		&"narrative",
		&"c01_story",
		&"seion_chapter",
	]:
		_show_entry_error("章节入口未配置")
		return
	var payload := {
		"chapter_id": StringName(
			selected.get("id", &"")
		),
		"chapter_index": _selected_index,
		"narrative_index": 0,
		"chapter_replay": _replay_mode,
	}
	if route == &"seion_chapter":
		var scene_path := str(
			selected.get("scene_path", "")
		)
		if (
			scene_path.is_empty()
			or not ResourceLoader.exists(
				scene_path,
				"PackedScene"
			)
		):
			_show_entry_error("章节框架场景无法读取")
			return
		payload["scene_path"] = scene_path
	_locked = true
	_publish()
	navigation_requested.emit(route, payload)


func request_back() -> void:
	if not _locked:
		navigation_requested.emit(&"back", {})


func request_help() -> void:
	if not _locked:
		overlay_requested.emit(
			&"help",
			{
				"title": (
					"章节回看"
					if _replay_mode
					else "主线章节目录"
				),
				"body": (
					"结局已完成，可按原始章节顺序回看 P00–E00。"
					if _replay_mode
					else (
						"P00 与 C01 已可游玩；C02–E00 "
						+ "可进入数据驱动的章节框架预览。"
					)
				),
			}
		)


func is_locked() -> bool:
	return _locked


func _load_chapter_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var payload := _loader.load_all()
	if not bool(payload.get("ok", false)):
		var errors_value: Variant = payload.get("errors", [])
		var message := "章节目录读取失败"
		if errors_value is Array and not errors_value.is_empty():
			message = str(errors_value[0])
		result.append(_error_entry(message))
		return result
	var chapters := _chapters_from(payload.get("chapters", []))
	var frameworks := _frameworks_from(
		payload.get("frameworks", [])
	)
	var voiced_payload := _voiced_loader.load_all()
	if not bool(voiced_payload.get("ok", false)):
		var voiced_errors: Variant = voiced_payload.get("errors", [])
		var voiced_message := "众声篇章节目录读取失败"
		if voiced_errors is Array and not voiced_errors.is_empty():
			voiced_message = str(voiced_errors[0])
		result.append(_error_entry(voiced_message))
		return result
	for voiced_framework: VoicedChapterFrameworkData in (
		_voiced_frameworks_from(
			voiced_payload.get("frameworks", [])
		)
	):
		frameworks.append(voiced_framework)
	for chapter_id: StringName in PLAYABLE_IDS:
		var chapter := _loader.find_chapter(
			chapters,
			chapter_id
		)
		if chapter != null:
			result.append(
				_entry_dictionary(chapter, null)
			)
	for framework: ChapterFrameworkData in frameworks:
		var chapter := _loader.find_chapter(
			chapters,
			framework.chapter_id
		)
		if chapter != null:
			result.append(
				_entry_dictionary(chapter, framework)
			)
	return result


func _entry_dictionary(
	chapter: ChapterContentData,
	framework: ChapterFrameworkData
) -> Dictionary:
	var is_framework := framework != null
	var epilogue_locked := (
		chapter.chapter_id == &"E00"
		and not EndingState.c16_complete(_ending_state)
		and not _replay_mode
	)
	var learning_unit := (
		chapter.learning_units[0] as LearningUnitData
	)
	var progress := 0
	if chapter.chapter_id == &"P00":
		progress = _save_progress
	return {
		"id": chapter.chapter_id,
		"index_label": str(chapter.chapter_id),
		"title": chapter.source_chapter,
		"status": (
			&"replay"
			if _replay_mode
			else (&"framework" if is_framework else &"playable")
		),
		"status_text": (
			"章节回看"
			if _replay_mode
			else ("框架预览" if is_framework else "可游玩")
		),
		"progress": progress,
		"description": chapter.core,
		"objective": chapter.goal,
		"scope": "%s · 题型 %s" % [
			learning_unit.focus,
			" / ".join(
				PackedStringArray(
					learning_unit.allowed_question_modes
				)
			),
		],
		"region": "%s · %s" % [
			chapter.release_arc,
			chapter.location,
		],
		"glyphs": "・".join(learning_unit.kana),
		"reward": " · ".join(
			PackedStringArray(chapter.rewards)
		),
		"unlocked": not epilogue_locked,
		"lock_reason": (
			"先在 C16 完成第二种答案。"
			if epilogue_locked
			else ""
		),
		"route": (
			&"seion_chapter"
			if is_framework
			else (
				&"narrative"
				if chapter.chapter_id == &"P00"
				else &"c01_story"
			)
		),
		"scene_path": (
			framework.scene_path if is_framework else ""
		),
		"mock_status": (
			framework.mock_status
			if is_framework
			else &"PLAYABLE"
		),
	}


func _error_entry(message: String) -> Dictionary:
	return {
		"id": &"ERROR",
		"index_label": "--",
		"title": "章节目录暂不可用",
		"status": &"locked",
		"status_text": "读取失败",
		"progress": 0,
		"description": message,
		"objective": "检查内容数据后重试",
		"scope": "无",
		"region": "CONTENT ERROR",
		"glyphs": "×",
		"reward": "无",
		"unlocked": false,
		"lock_reason": message,
		"route": &"",
		"scene_path": "",
	}


func _show_entry_error(message: String) -> void:
	overlay_requested.emit(
		&"error",
		{
			"title": "章节入口不可用",
			"body": message,
		}
	)


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _build_view_model() -> ChapterSelectViewModel:
	return ChapterSelectViewModel.new(
		_chapters,
		_selected_index,
		_locked,
		_replay_mode
	)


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


func _chapters_from(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result
