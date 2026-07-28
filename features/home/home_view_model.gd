extends RefCounted
class_name HomeViewModel

const DEFAULT_PLAYER: Dictionary = {
	"name": "旅者",
	"chapter": "第一章 · 风铃镇",
	"sync": "已保存",
}
const DEFAULT_STORY: Dictionary = {
	"title": "回声正在苏醒",
	"progress": 34,
	"next_node": "风铃广场",
}
const DEFAULT_REVIEW: Dictionary = {
	"due": 6,
	"estimated_minutes": 4,
}
const DEFAULT_VOCABULARY: Dictionary = {
	"unlocked": 18,
	"recent": ["あ", "いえ", "うえ"],
}
const DEFAULT_COMPANION: Dictionary = {
	"name": "阿芽 / あめ",
	"role": "核心伙伴/感情线",
	"line": "起音村向导，名字不完整；会迷路、爱圆糖。",
	"next_goal": "玩法接口：环境线索、方向与同意提示。",
}
const DEFAULT_SYSTEM_STATUS: Array[Dictionary] = [
	{"icon": "●", "label": "自动存档", "tone": &"success"},
	{"icon": "◉", "label": "语音就绪", "tone": &"info"},
	{"icon": "◇", "label": "离线可用", "tone": &"warning"},
]

var player: Dictionary
var story: Dictionary
var review: Dictionary
var vocabulary: Dictionary
var companion: Dictionary
var system_status: Array[Dictionary]
var selected_tab: StringName
var save_status: StringName
var save_message: String
var save_error: bool
var locked: bool


func _init(
	save_summary: Dictionary = {},
	save_status_value: StringName = &"IDLE",
	save_error_message: String = "",
	selected_tab_value: StringName = &"home",
	locked_value: bool = false,
	companion_value: Dictionary = {}
) -> void:
	player = DEFAULT_PLAYER.duplicate(true)
	story = DEFAULT_STORY.duplicate(true)
	review = DEFAULT_REVIEW.duplicate(true)
	vocabulary = DEFAULT_VOCABULARY.duplicate(true)
	companion = (
		companion_value.duplicate(true)
		if not companion_value.is_empty()
		else DEFAULT_COMPANION.duplicate(true)
	)
	system_status = _duplicate_status(DEFAULT_SYSTEM_STATUS)
	selected_tab = selected_tab_value
	save_status = save_status_value
	save_error = save_status == &"ERROR"
	locked = locked_value
	_apply_save_summary(save_summary)
	save_message = _status_message(
		save_status,
		save_error_message,
		not save_summary.is_empty()
	)


func _apply_save_summary(save_summary: Dictionary) -> void:
	if save_summary.is_empty():
		player["sync"] = "离线 Mock"
		return
	var progress_value := float(
		save_summary.get("progress", story.get("progress", 34))
	)
	if progress_value > 0.0 and progress_value <= 1.0:
		progress_value *= 100.0
	player["chapter"] = str(
		save_summary.get("chapter", player.get("chapter", ""))
	)
	player["sync"] = (
		"保存失败"
		if save_status == &"ERROR"
		else "已保存"
	)
	story["progress"] = clampi(int(round(progress_value)), 0, 100)
	vocabulary["unlocked"] = maxi(
		int(save_summary.get("learned", vocabulary.get("unlocked", 18))),
		0
	)


func _status_message(
	status: StringName,
	error_message: String,
	has_save: bool
) -> String:
	match status:
		&"LOADING":
			return "◌ 正在读取回声…"
		&"SAVING":
			return "◌ 正在保存…"
		&"SUCCESS":
			return "✓ 已保存"
		&"ERROR":
			return (
				"! 保存失败 · 点击重试"
				if error_message.is_empty()
				else "! 保存失败 · 点击查看"
			)
		&"RECOVERED":
			return "△ 已从备份恢复"
	return "✓ 本地存档就绪" if has_save else "◇ 离线 Mock 就绪"


func _duplicate_status(
	source: Array[Dictionary]
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in source:
		result.append(entry.duplicate(true))
	return result
