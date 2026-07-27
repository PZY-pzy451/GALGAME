extends RefCounted
class_name VocabularyController

signal view_model_changed(view_model: VocabularyViewModel)
signal navigation_requested(route: StringName, payload: Dictionary)
signal toast_requested(message: String, tone: StringName)

const FILTERS: Array[Dictionary] = [
	{"id": &"all", "label": "全部词汇", "symbol": "◎"},
	{"id": &"prologue", "label": "序章", "symbol": "Ⅰ"},
	{"id": &"a_row", "label": "五十音 · あ行", "symbol": "あ"},
	{"id": &"due", "label": "今日到期", "symbol": "◷"},
	{"id": &"mistake", "label": "易错词", "symbol": "!"},
	{"id": &"mastered", "label": "已掌握", "symbol": "◆"},
]
const DEFAULT_WORDS: Array[Dictionary] = [
	{"id": &"asa", "kana": "あさ", "word": "朝", "meaning": "早晨；清晨", "status": "今日到期", "mastery": 62, "chapter": &"prologue", "row": &"a_row", "due": true, "mistake": false, "mastered": false, "example": "朝の風に、失くした音が混じっている。", "translation": "清晨的风里，混杂着遗失的声音。"},
	{"id": &"ame", "kana": "あめ", "word": "雨", "meaning": "雨", "status": "学习中", "mastery": 45, "chapter": &"prologue", "row": &"a_row", "due": false, "mistake": false, "mastered": false, "example": "雨の音を静かに聞く。", "translation": "静静聆听雨声。"},
	{"id": &"ie", "kana": "いえ", "word": "家", "meaning": "家；房屋", "status": "已掌握", "mastery": 90, "chapter": &"prologue", "row": &"a_row", "due": false, "mistake": false, "mastered": true, "example": "家へ帰る道を覚えている。", "translation": "还记得回家的路。"},
	{"id": &"umi", "kana": "うみ", "word": "海", "meaning": "海洋", "status": "新词", "mastery": 12, "chapter": &"prologue", "row": &"a_row", "due": true, "mistake": false, "mastered": false, "example": "海の向こうに光が見える。", "translation": "海的彼端能看见光。"},
	{"id": &"oto", "kana": "おと", "word": "音", "meaning": "声音；声响", "status": "易错", "mastery": 38, "chapter": &"prologue", "row": &"a_row", "due": true, "mistake": true, "mastered": false, "example": "風鈴の音が道を示す。", "translation": "风铃声指引道路。"},
	{"id": &"kaze", "kana": "かぜ", "word": "風", "meaning": "风", "status": "学习中", "mastery": 55, "chapter": &"prologue", "row": &"other", "due": false, "mistake": false, "mastered": false, "example": "風が古い歌を運んでくる。", "translation": "风带来了古老的歌。"},
	{"id": &"kasa", "kana": "かさ", "word": "傘", "meaning": "伞", "status": "今日到期", "mastery": 48, "chapter": &"prologue", "row": &"other", "due": true, "mistake": false, "mastered": false, "example": "雨の日には傘を持つ。", "translation": "下雨天要带伞。"},
	{"id": &"koe", "kana": "こえ", "word": "声", "meaning": "嗓音；呼声", "status": "易错", "mastery": 31, "chapter": &"prologue", "row": &"other", "due": true, "mistake": true, "mastered": false, "example": "遠くから声が聞こえる。", "translation": "从远处传来声音。"},
	{"id": &"sora", "kana": "そら", "word": "空", "meaning": "天空", "status": "学习中", "mastery": 57, "chapter": &"chapter_1", "row": &"other", "due": false, "mistake": false, "mastered": false, "example": "空に白い雲が浮かぶ。", "translation": "白云浮在天空。"},
	{"id": &"tsuki", "kana": "つき", "word": "月", "meaning": "月亮", "status": "已掌握", "mastery": 92, "chapter": &"chapter_1", "row": &"other", "due": false, "mistake": false, "mastered": true, "example": "月の光が塔を照らす。", "translation": "月光照亮高塔。"},
]

var current_view_model: VocabularyViewModel

var _all_words: Array[Dictionary] = []
var _active_filter: StringName = &"all"
var _search_query: String = ""
var _selected_word_id: StringName = &""
var _state: StringName = &"NORMAL"
var _status_message: String = ""
var _voice_playing: bool = false
var _voice_key: StringName = &""
var _voice_slow: bool = false
var _locked: bool = false


func _init(payload: Dictionary = {}) -> void:
	_all_words = DEFAULT_WORDS.duplicate(true)
	_active_filter = _normalize_filter(
		StringName(payload.get("filter_id", &"all"))
	)
	_search_query = str(payload.get("search_query", ""))
	_selected_word_id = StringName(
		payload.get("selected_word_id", &"")
	)
	if not AudioService.voice_state_changed.is_connected(
		_on_voice_state_changed
	):
		AudioService.voice_state_changed.connect(
			_on_voice_state_changed
		)
	current_view_model = _build_view_model()


func dispose() -> void:
	if AudioService.voice_state_changed.is_connected(
		_on_voice_state_changed
	):
		AudioService.voice_state_changed.disconnect(
			_on_voice_state_changed
		)


func select_filter(filter_id: StringName) -> void:
	if _locked or _state == &"LOADING":
		return
	var normalized := _normalize_filter(filter_id)
	if normalized == _active_filter:
		return
	_active_filter = normalized
	_selected_word_id = &""
	_publish()


func set_search_query(query: String) -> void:
	if _locked or _state == &"LOADING":
		return
	var normalized := query.strip_edges()
	if normalized == _search_query:
		return
	_search_query = normalized
	_selected_word_id = &""
	_publish()


func select_word(word_id: StringName) -> void:
	if _locked or _state != &"NORMAL":
		return
	for word: Dictionary in _visible_words():
		if StringName(word.get("id", &"")) == word_id:
			if _selected_word_id == word_id:
				return
			_selected_word_id = word_id
			_publish()
			return


func request_audio(slow: bool) -> void:
	if (
		_locked
		or _state != &"NORMAL"
		or current_view_model.selected_word.is_empty()
	):
		return
	var key := StringName(
		current_view_model.selected_word.get("id", &"")
	)
	var accepted := AudioService.play_voice(key, slow)
	if not accepted:
		toast_requested.emit(
			"语音正在播放，请稍候",
			&"warning"
		)
		return
	toast_requested.emit(
		("慢速播放：" if slow else "正在播放：")
		+ str(current_view_model.selected_word.get("kana", "")),
		&"info"
	)


func toggle_familiarity() -> void:
	if _locked or current_view_model.selected_word.is_empty():
		return
	var target_id := StringName(
		current_view_model.selected_word.get("id", &"")
	)
	for index: int in range(_all_words.size()):
		if StringName(_all_words[index].get("id", &"")) == target_id:
			var next := not bool(
				_all_words[index].get("familiar", false)
			)
			_all_words[index]["familiar"] = next
			toast_requested.emit(
				"已标记熟悉" if next else "已取消熟悉标记",
				&"success"
			)
			_publish()
			return


func queue_selected_for_review() -> void:
	if _locked or current_view_model.selected_word.is_empty():
		return
	toast_requested.emit("已加入今日复习", &"success")


func request_start_review() -> void:
	if _locked or _state == &"LOADING":
		return
	_locked = true
	_publish()
	navigation_requested.emit(
		&"battle",
		{
			"review": true,
			"filter_id": _active_filter,
			"search_query": _search_query,
		}
	)


func request_back() -> void:
	if _locked:
		return
	navigation_requested.emit(
		&"back",
		{
			"filter_id": _active_filter,
			"search_query": _search_query,
			"selected_word_id": _selected_word_id,
		}
	)


func set_loading(loading: bool) -> void:
	if _locked:
		return
	_state = &"LOADING" if loading else &"NORMAL"
	_status_message = (
		"正在读取本地词汇与复习计划。"
		if loading
		else ""
	)
	_publish()


func replace_words(words: Array[Dictionary]) -> void:
	if _locked:
		return
	_all_words = words.duplicate(true)
	_selected_word_id = &""
	_state = &"NORMAL"
	_publish()


func _on_voice_state_changed(
	is_playing: bool,
	audio_key: StringName,
	slow: bool
) -> void:
	_voice_playing = is_playing
	_voice_key = audio_key if is_playing else &""
	_voice_slow = slow if is_playing else false
	_publish()


func _normalize_filter(filter_id: StringName) -> StringName:
	for filter: Dictionary in FILTERS:
		if StringName(filter.get("id", &"")) == filter_id:
			return filter_id
	return &"all"


func _visible_words() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var query := _search_query.to_lower()
	for word: Dictionary in _all_words:
		if not _matches_filter(word):
			continue
		if not query.is_empty():
			var searchable := "%s %s %s" % [
				str(word.get("kana", "")),
				str(word.get("word", "")),
				str(word.get("meaning", "")),
			]
			if not searchable.to_lower().contains(query):
				continue
		result.append(word.duplicate(true))
	return result


func _matches_filter(word: Dictionary) -> bool:
	match _active_filter:
		&"prologue":
			return StringName(word.get("chapter", &"")) == &"prologue"
		&"a_row":
			return StringName(word.get("row", &"")) == &"a_row"
		&"due":
			return bool(word.get("due", false))
		&"mistake":
			return bool(word.get("mistake", false))
		&"mastered":
			return bool(word.get("mastered", false))
	return true


func _build_view_model() -> VocabularyViewModel:
	var visible := _visible_words()
	var state := _state
	var status_message := _status_message
	if state == &"NORMAL" and visible.is_empty():
		state = &"EMPTY"
		status_message = (
			"当前筛选没有词条，调整筛选或搜索关键词。"
		)
	var selected: Dictionary = {}
	if not visible.is_empty():
		for word: Dictionary in visible:
			if StringName(word.get("id", &"")) == _selected_word_id:
				selected = word
				break
		if selected.is_empty():
			selected = visible[0]
			_selected_word_id = StringName(
				selected.get("id", &"")
			)
	return VocabularyViewModel.new(
		state,
		status_message,
		FILTERS,
		_active_filter,
		_search_query,
		visible,
		_selected_word_id,
		selected,
		_voice_playing,
		_voice_key,
		_voice_slow,
		{
			"due": 12,
			"new": 3,
			"mistake": 4,
		},
		_locked
	)


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)
