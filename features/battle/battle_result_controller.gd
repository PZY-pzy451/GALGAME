extends RefCounted
class_name BattleResultController

signal view_model_changed(view_model: BattleResultViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal replay_requested(audio_key: StringName)
signal toast_requested(message: String, tone: StringName)

const LEARNING_SUMMARY: Array[Dictionary] = [
	{"label": "题目完成", "value": "1 / 1", "tone": &"normal"},
	{"label": "独立正确", "value": "0", "tone": &"positive"},
	{"label": "辅助正确", "value": "0", "tone": &"assist"},
	{"label": "需要再听", "value": "1", "tone": &"attention"},
]
const BATTLE_SUMMARY: Array[Dictionary] = [
	{"label": "完成回合", "value": "1"},
	{"label": "回应伤害", "value": "40"},
	{"label": "剩余心音", "value": "100%"},
	{"label": "使用行动项", "value": "1"},
]
const FOCUS_WORDS: Array[Dictionary] = [
	{"id": &"asa", "kana": "あさ", "word": "朝", "meaning": "早晨"},
	{"id": &"oto", "kana": "おと", "word": "音", "meaning": "声音"},
	{"id": &"kaze", "kana": "かぜ", "word": "風", "meaning": "风"},
]

var current_view_model: BattleResultViewModel
var _save_state: StringName = &"SAVED"
var _save_message: String = "✓ 已安全保存"
var _locked: bool = false
var _chapter_id: StringName = &""
var _encounter_id: StringName = &""
var _story_node_id: StringName = &""
var _story_flags: Dictionary = {}
var _result_data: Dictionary = {}


func _init(payload: Dictionary = {}) -> void:
	_chapter_id = StringName(payload.get("chapter_id", &""))
	_encounter_id = StringName(
		payload.get("encounter_id", &"")
	)
	_story_node_id = StringName(
		payload.get("story_node_id", &"")
	)
	_story_flags = _dictionary_value(
		payload.get("story_flags", {})
	)
	_result_data = _dictionary_value(
		payload.get("battle_result", {})
	)
	current_view_model = _build_view_model()


func request_replay() -> void:
	if _locked:
		return
	replay_requested.emit(
		&"question_a" if _is_c01() else &"asa"
	)
	toast_requested.emit(
		"正在播放：あ" if _is_c01() else "正在播放：あさ",
		&"info"
	)


func request_review() -> void:
	if _locked:
		return
	_locked = true
	_publish()
	navigation_requested.emit(
		&"battle",
		(
			{
				"review": true,
				"replace": true,
				"chapter_id": _chapter_id,
				"encounter_id": _encounter_id,
				"story_node_id": _story_node_id,
				"story_flags": _story_flags.duplicate(true),
			}
			if _is_c01()
			else {"review": true, "replace": true}
		)
	)


func request_continue() -> void:
	if _locked:
		return
	mark_saving()
	var payload := {
		"after_battle": true,
		"narrative_index": 4,
		"save_result": true,
		"replace": true,
	}
	if _is_c01():
		payload.merge(
			{
				"chapter_id": &"C01",
				"encounter_id": _encounter_id,
				"story_node_id": (
					_story_node_id
					if _story_node_id != &""
					else &"C01_AFTER_BATTLE"
				),
				"story_flags": _story_flags.duplicate(true),
				"save_chapter_state": true,
				"chapter_state_update": {
					"story_progress": {
						"chapter_id": "C01",
						"node_id": (
							str(_story_node_id)
							if _story_node_id != &""
							else "C01_AFTER_BATTLE"
						),
					},
					"choice_flags": _story_flags.duplicate(true),
					"learning_progress": {
						"learned_count": 4,
						"units": {
							"C01_LEARN": {
								"completed_steps": 3,
								"total_steps": 3,
							},
						},
					},
					"safe_checkpoint": {
						"route": "narrative",
						"chapter_id": "C01",
						"story_node_id": (
							str(_story_node_id)
							if _story_node_id != &""
							else "C01_AFTER_BATTLE"
						),
						"after_battle": true,
						"narrative_index": 0,
					},
					"display_summary": {
						"chapter": "第一章 · 第一声",
						"progress": 34,
						"updated_at": "刚刚",
					},
				},
			},
			true
		)
	navigation_requested.emit(&"narrative", payload)


func mark_saving() -> void:
	_save_state = &"SAVING"
	_save_message = "◌ 正在保存本次回声…"
	_locked = true
	_publish()


func mark_save_failed(message: String = "") -> void:
	if _save_state != &"SAVING":
		return
	_save_state = &"ERROR"
	_save_message = (
		"! 保存失败，可在提示中重试"
		if message.is_empty()
		else "! %s" % message
	)
	_locked = false
	_publish()


func _build_view_model() -> BattleResultViewModel:
	if _is_c01():
		return BattleResultViewModel.new(
			str(_result_data.get("title", "第一声回应了你")),
			str(
				_result_data.get(
					"subtitle",
					"阿芽的呼唤穿过黑雾"
				)
			),
			[
				{"label": "听音识别", "value": "完成"},
				{"label": "字形选择", "value": "完成"},
				{"label": "无提示提取", "value": "完成"},
				{"label": "目标假名", "value": "あ"},
			],
			[
				{"label": "完成阶段", "value": "3 / 3"},
				{"label": "遭遇", "value": "噤声雾团"},
				{"label": "结局", "value": "击退"},
				{"label": "母亲", "value": "已回应"},
			],
			_typed_dictionaries(
				_result_data.get("focus_words", [])
			),
			_save_state,
			_save_message,
			_locked
		)
	return BattleResultViewModel.new(
		"声音回应了你",
		"风铃镇的第一道回声恢复了清澈",
		LEARNING_SUMMARY,
		BATTLE_SUMMARY,
		FOCUS_WORDS,
		_save_state,
		_save_message,
		_locked
	)


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _is_c01() -> bool:
	return _chapter_id == &"C01" and _encounter_id == &"ENC-01"


func _dictionary_value(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


func _typed_dictionaries(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(
					(entry as Dictionary).duplicate(true)
				)
	return result
