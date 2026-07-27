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


func _init() -> void:
	current_view_model = _build_view_model()


func request_replay() -> void:
	if _locked:
		return
	replay_requested.emit(&"asa")
	toast_requested.emit("正在播放：あさ", &"info")


func request_review() -> void:
	if _locked:
		return
	_locked = true
	_publish()
	navigation_requested.emit(
		&"battle",
		{"review": true, "replace": true}
	)


func request_continue() -> void:
	if _locked:
		return
	mark_saving()
	navigation_requested.emit(
		&"narrative",
		{
			"after_battle": true,
			"narrative_index": 4,
			"save_result": true,
			"replace": true,
		}
	)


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
