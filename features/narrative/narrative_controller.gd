extends RefCounted
class_name NarrativeController

signal view_model_changed(view_model: NarrativeViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)
signal toast_requested(message: String, tone: StringName)

const DEFAULT_TYPING_SPEED := 38.0
const LEGACY_CHAPTER_IDS: Dictionary = {
	&"prologue": &"P00",
}
const LINES: Array[Dictionary] = [
	{
		"speaker": "希音",
		"text": "你终于醒了。这里的风，本来会唱出五种最古老的声音。",
		"background": &"wind_tower",
		"portrait": &"left",
	},
	{
		"speaker": "旅者",
		"text": "我只听见了……あ。像有人在很远的地方呼唤。",
		"background": &"wind_tower",
		"portrait": &"center",
	},
	{
		"speaker": "希音",
		"text": "那就是第一道回声。请记住它的形状，也记住它从胸口升起的感觉。",
		"background": &"bell_path",
		"portrait": &"left",
	},
	{
		"speaker": "？？？",
		"text": "风铃塔下传来扭曲的杂音。回应它，才能让道路重新显现。",
		"background": &"bell_path",
		"portrait": &"right",
	},
]
const AFTER_BATTLE_LINE: Dictionary = {
	"speaker": "希音",
	"text": "你做到了。风铃重新唱出了あ，这道声音会留在我们的旅途中。",
	"background": &"clear_tower",
	"portrait": &"left",
}
const CHOICES: Array[Dictionary] = [
	{
		"id": &"answer_echo",
		"text": "「あ」—— 我听见你了",
		"tag": &"battle",
		"tone": &"primary",
	},
	{
		"id": &"observe_first",
		"text": "先观察风铃塔周围",
		"tag": &"observe",
		"tone": &"secondary",
	},
]

var current_view_model: NarrativeViewModel
var line_index: int = 0
var after_battle: bool = false
var chapter_id: StringName = &"P00"

var _visible_characters: int = 0
var _typing_remainder: float = 0.0
var _choices_visible: bool = false
var _locked: bool = false
var _typing_speed: float = DEFAULT_TYPING_SPEED
var _developer_mode: bool = false
var _source_trace_text: String = ""


func _init(
	payload: Dictionary = {},
	typing_speed: float = DEFAULT_TYPING_SPEED
) -> void:
	after_battle = bool(payload.get("after_battle", false))
	chapter_id = _normalize_chapter_id(
		StringName(payload.get("chapter_id", &"P00"))
	)
	_developer_mode = bool(
		payload.get("developer_mode", OS.is_debug_build())
	)
	_source_trace_text = _resolve_source_trace_text()
	_typing_speed = maxf(typing_speed, 1.0)
	if after_battle:
		line_index = maxi(int(payload.get("narrative_index", 0)), 0)
	else:
		line_index = clampi(
			int(payload.get("narrative_index", 0)),
			0,
			LINES.size() - 1
		)
	_visible_characters = 0
	current_view_model = _build_view_model()


func tick(delta: float) -> void:
	if _locked or _choices_visible:
		return
	var line := _current_line()
	var total := str(line.get("text", "")).length()
	if _visible_characters >= total:
		return
	_typing_remainder += maxf(delta, 0.0) * _typing_speed
	var increment := int(floor(_typing_remainder))
	if increment <= 0:
		return
	_typing_remainder -= float(increment)
	_visible_characters = mini(
		_visible_characters + increment,
		total
	)
	_publish()


func request_advance() -> void:
	if _locked or _choices_visible:
		return
	if current_view_model.is_typing:
		request_fast_forward()
		return
	if after_battle:
		_locked = true
		_publish()
		navigation_requested.emit(
			&"home",
			{
				"replace": true,
				"narrative_index": line_index,
			}
		)
		return
	if line_index < LINES.size() - 1:
		line_index += 1
		_visible_characters = 0
		_typing_remainder = 0.0
		_publish()
		return
	_choices_visible = true
	_publish()


func request_fast_forward() -> void:
	if _locked or _choices_visible:
		return
	_visible_characters = str(
		_current_line().get("text", "")
	).length()
	_typing_remainder = 0.0
	_publish()


func submit_choice(choice_id: StringName) -> void:
	if _locked or not _choices_visible:
		return
	var selected: Dictionary = {}
	for choice: Dictionary in CHOICES:
		if StringName(choice.get("id", &"")) == choice_id:
			selected = choice
			break
	if selected.is_empty():
		return
	_locked = true
	_publish()
	toast_requested.emit("声音记住了你的选择", &"success")
	var tag := StringName(selected.get("tag", &""))
	if tag == &"battle":
		navigation_requested.emit(
			&"battle",
			{
				"from_story": true,
				"chapter_id": chapter_id,
				"narrative_index": line_index,
				"resume_node": line_index + 1,
			}
		)
		return
	navigation_requested.emit(
		&"battle",
		{
			"from_story": true,
			"chapter_id": chapter_id,
			"approach": tag,
			"narrative_index": line_index,
			"resume_node": line_index + 1,
		}
	)


func request_action(action: StringName) -> void:
	if _locked:
		return
	match action:
		&"settings":
			overlay_requested.emit(&"settings", {})
		&"history":
			overlay_requested.emit(
				&"message",
				{
					"title": "回声履历",
					"body": "当前停留在剧情节点 %02d。" % (
						line_index + 1
					),
				}
			)
		&"auto":
			toast_requested.emit("自动播放已准备", &"info")
		&"skip":
			request_fast_forward()


func request_back() -> void:
	if _locked:
		return
	navigation_requested.emit(
		&"back",
		{
			"chapter_id": chapter_id,
			"narrative_index": line_index,
		}
	)


func set_external_lock(locked: bool) -> void:
	if _locked == locked:
		return
	_locked = locked
	_publish()


func is_locked() -> bool:
	return _locked


func _current_line() -> Dictionary:
	if after_battle:
		return AFTER_BATTLE_LINE
	return LINES[line_index]


func _build_view_model() -> NarrativeViewModel:
	var line := _current_line()
	return NarrativeViewModel.new(
		line_index,
		str(line.get("speaker", "")),
		str(line.get("text", "")),
		_visible_characters,
		_choices_visible,
		CHOICES,
		_locked,
		after_battle,
		StringName(line.get("background", &"wind_tower")),
		StringName(line.get("portrait", &"left")),
		chapter_id,
		_developer_mode,
		_source_trace_text
	)


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)


func _normalize_chapter_id(value: StringName) -> StringName:
	if LEGACY_CHAPTER_IDS.has(value):
		return StringName(LEGACY_CHAPTER_IDS[value])
	if value == &"":
		return &"P00"
	return value


func _resolve_source_trace_text() -> String:
	if not _developer_mode:
		return ""
	var loader := SourceTraceabilityLoader.new()
	var payload := loader.load_all()
	var trace := loader.find_trace(payload, chapter_id)
	if trace != null:
		return trace.developer_label()
	var errors: Array = payload.get("errors", [])
	if not errors.is_empty():
		return "DEV SOURCE · 映射加载失败：%s" % str(errors[0])
	return "DEV SOURCE · 未找到章节映射：%s" % chapter_id
