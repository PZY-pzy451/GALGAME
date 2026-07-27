extends ScreenBase

var detail_kana: Label
var detail_word: Label
var detail_meaning: Label
var familiarity_button: Button
var selected_index := 0

const WORDS := [
	{"kana": "あさ", "word": "朝", "meaning": "早晨；清晨", "status": "今日到期", "mastery": 62},
	{"kana": "あめ", "word": "雨", "meaning": "雨", "status": "学习中", "mastery": 45},
	{"kana": "いえ", "word": "家", "meaning": "家；房屋", "status": "已掌握", "mastery": 90},
	{"kana": "うみ", "word": "海", "meaning": "海洋", "status": "新词", "mastery": 12},
	{"kana": "おと", "word": "音", "meaning": "声音；声响", "status": "易错", "mastery": 38},
	{"kana": "かぜ", "word": "風", "meaning": "风", "status": "学习中", "mastery": 55},
]


func _background_variant() -> int:
	return 2


func _build(root: Control) -> void:
	var top := UIFactory.panel(Color("#111A30F2"), 18, Color("#FFFFFF1A"))
	top.name = "TopNavigationBar"
	UIFactory.place(top, Vector2(0, 0), Vector2(1824, 82))
	root.add_child(top)
	var top_row := UIFactory.hbox(16)
	top.add_child(top_row)
	var back := UIFactory.icon_button("←", "返回")
	back.name = "BackButton"
	back.pressed.connect(func() -> void: emit_navigation(&"back"))
	top_row.add_child(back)
	var heading := UIFactory.label("单词书", 36, UIFactory.INK, &"bold")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(heading)
	var search := LineEdit.new()
	search.name = "SearchInput"
	search.placeholder_text = "搜索假名、汉字或释义"
	search.custom_minimum_size = Vector2(480, 60)
	search.add_theme_stylebox_override("normal", UIFactory.style(Color("#0C1428CC"), 16, 1, Color("#FFFFFF22")))
	top_row.add_child(search)
	var filter_button := UIFactory.icon_button("筛", "筛选")
	top_row.add_child(filter_button)

	var filters := UIFactory.panel(Color("#151E38EA"), 24, Color("#8276E83A"))
	filters.name = "FilterPanel"
	UIFactory.place(filters, Vector2(0, 110), Vector2(282, 858))
	root.add_child(filters)
	var filter_stack := UIFactory.vbox(12)
	filters.add_child(filter_stack)
	filter_stack.add_child(UIFactory.label("筛选", 26, UIFactory.INK, &"bold"))
	for section in ["全部词汇", "序章", "五十音 · あ行", "今日到期", "易错词", "已掌握"]:
		var button := UIFactory.button(section, UIFactory.VIOLET, section != "全部词汇")
		button.custom_minimum_size.y = 62
		button.pressed.connect(func() -> void: emit_toast("已筛选：%s" % section))
		filter_stack.add_child(button)

	var list_panel := UIFactory.panel(Color("#141D36ED"), 24, Color("#FFFFFF17"))
	list_panel.name = "VocabularyListPanel"
	UIFactory.place(list_panel, Vector2(302, 110), Vector2(640, 858))
	root.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.name = "VocabularyList"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	var word_list := UIFactory.vbox(12)
	word_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(word_list)
	for i in range(WORDS.size()):
		var word: Dictionary = WORDS[i]
		var button := UIFactory.button("%s　%s\n%s　·　掌握 %d%%" % [word.kana, word.word, word.status, word.mastery], UIFactory.MINT if i == 0 else UIFactory.VIOLET, i != 0)
		button.name = "VocabularyItem%d" % i
		button.custom_minimum_size = Vector2(580, 112)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_select_word.bind(i))
		word_list.add_child(button)

	var detail := UIFactory.panel(Color("#19223FF2"), 26, Color("#56D7C445"))
	detail.name = "VocabularyDetail"
	UIFactory.place(detail, Vector2(962, 110), Vector2(862, 640))
	root.add_child(detail)
	var detail_stack := UIFactory.vbox(14)
	detail.add_child(detail_stack)
	detail_kana = UIFactory.label("", 58, UIFactory.MINT, &"bold")
	detail_stack.add_child(detail_kana)
	detail_word = UIFactory.label("", 38, UIFactory.INK, &"bold")
	detail_stack.add_child(detail_word)
	detail_meaning = UIFactory.label("", 26, UIFactory.MUTED)
	detail_stack.add_child(detail_meaning)
	var audio_row := UIFactory.hbox(14)
	var normal := UIFactory.button("▶  正常发音", UIFactory.MINT)
	normal.name = "PlayNormalButton"
	normal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	normal.pressed.connect(_play_audio.bind(false))
	audio_row.add_child(normal)
	var slow := UIFactory.button("◷  慢速", UIFactory.VIOLET, true)
	slow.name = "PlaySlowButton"
	slow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slow.pressed.connect(_play_audio.bind(true))
	audio_row.add_child(slow)
	detail_stack.add_child(audio_row)
	detail_stack.add_child(UIFactory.separator())
	detail_stack.add_child(UIFactory.label("例句", 22, UIFactory.GOLD, &"bold"))
	detail_stack.add_child(UIFactory.label("朝の風に、失くした音が混じっている。\n清晨的风里，混杂着遗失的声音。", 24, UIFactory.INK))
	detail_stack.add_child(UIFactory.spacer())
	var action_row := UIFactory.hbox(14)
	var review := UIFactory.button("加入今日复习", UIFactory.MINT)
	review.name = "QueueReviewButton"
	review.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	review.pressed.connect(func() -> void: emit_toast("已加入今日复习"))
	action_row.add_child(review)
	familiarity_button = UIFactory.button("标记熟悉", UIFactory.GOLD, true)
	familiarity_button.name = "FamiliarityButton"
	familiarity_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	familiarity_button.pressed.connect(func() -> void:
		familiarity_button.text = "已标记熟悉"
		emit_toast("浏览标记已更新")
	)
	action_row.add_child(familiarity_button)
	detail_stack.add_child(action_row)

	var review_summary := UIFactory.panel(Color("#17213DEB"), 24, Color("#F4C76D55"))
	review_summary.name = "TodayReviewSummary"
	UIFactory.place(review_summary, Vector2(962, 778), Vector2(862, 190))
	root.add_child(review_summary)
	var summary_row := UIFactory.hbox(20)
	review_summary.add_child(summary_row)
	var summary_text := UIFactory.vbox(4)
	summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_text.add_child(UIFactory.label("今日复习", 26, UIFactory.GOLD, &"bold"))
	summary_text.add_child(UIFactory.label("到期 12　·　新词 3　·　易错 4", 22, UIFactory.MUTED))
	summary_row.add_child(summary_text)
	var start := UIFactory.button("开始复习  →", UIFactory.GOLD)
	start.custom_minimum_size.x = 320
	start.pressed.connect(func() -> void: emit_navigation(&"battle", {"review": true}))
	summary_row.add_child(start)
	_select_word(0)


func _select_word(index: int) -> void:
	selected_index = index
	var word: Dictionary = WORDS[index]
	detail_kana.text = word.kana
	detail_word.text = "%s　%s" % [word.word, word.status]
	detail_meaning.text = word.meaning
	familiarity_button.text = "标记熟悉"


func _play_audio(slow: bool) -> void:
	var word: Dictionary = WORDS[selected_index]
	var accepted := AudioService.play_voice(StringName(word.kana), slow)
	emit_toast(("慢速播放：" if slow else "正在播放：") + str(word.kana) if accepted else "语音正在播放，请稍候")
