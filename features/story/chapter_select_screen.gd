extends ScreenBase

var chapter_title: Label
var chapter_desc: Label
var chapter_progress: ProgressBar
var selected_index := 0

const CHAPTERS := [
	{"title": "序章 · 失落的声音", "status": "进行中", "progress": 34, "desc": "在风铃镇寻找清晨消失的第一个音，认识声音精灵希音。"},
	{"title": "第一章 · 雨中的足音", "status": "未解锁", "progress": 0, "desc": "雨幕之下，浊音像脚步一样接近。完成序章后开放。"},
	{"title": "第二章 · 月下回廊", "status": "未解锁", "progress": 0, "desc": "长音与促音在月光回廊里改变时间的长度。"},
	{"title": "第三章 · 海鸣之门", "status": "未解锁", "progress": 0, "desc": "片假名化为潮汐，通向世界的另一侧。"},
]


func _background_variant() -> int:
	return 0


func _build(root: Control) -> void:
	var top := UIFactory.panel(Color("#111A30F2"), 18, Color("#FFFFFF1A"))
	top.name = "TopNavigationBar"
	UIFactory.place(top, Vector2(0, 0), Vector2(1824, 82))
	root.add_child(top)
	var top_row := UIFactory.hbox(18)
	top.add_child(top_row)
	var back := UIFactory.icon_button("←", "返回")
	back.name = "BackButton"
	back.pressed.connect(func() -> void: emit_navigation(&"back"))
	top_row.add_child(back)
	var heading := UIFactory.label("主线章节", 36, UIFactory.INK, &"bold")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(heading)
	var count := UIFactory.badge("1 / 4 已抵达", UIFactory.MINT)
	top_row.add_child(count)
	var help := UIFactory.icon_button("?", "帮助")
	help.pressed.connect(func() -> void: emit_overlay(&"help"))
	top_row.add_child(help)

	var list_panel := UIFactory.panel(Color("#151E38EA"), 24, Color("#8276E83A"))
	list_panel.name = "ChapterListPanel"
	UIFactory.place(list_panel, Vector2(0, 110), Vector2(520, 858))
	root.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.name = "ChapterList"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	var list := UIFactory.vbox(14)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for i in range(CHAPTERS.size()):
		var chapter: Dictionary = CHAPTERS[i]
		var button := UIFactory.button("%02d  %s\n      %s" % [i, chapter.title, chapter.status], UIFactory.VIOLET if i == 0 else UIFactory.SURFACE_2, i != 0)
		button.name = "ChapterButton%d" % i
		button.custom_minimum_size = Vector2(450, 116)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = i > 0
		button.pressed.connect(_select_chapter.bind(i))
		list.add_child(button)

	var preview := UIFactory.panel(Color("#202B4BEA"), 30, Color("#56D7C43D"))
	preview.name = "ChapterPreview"
	UIFactory.place(preview, Vector2(558, 110), Vector2(1266, 548))
	root.add_child(preview)
	var preview_stack := UIFactory.vbox(18)
	preview.add_child(preview_stack)
	preview_stack.add_child(UIFactory.badge("WIND-BELL TOWN · 声音区域", UIFactory.MINT))
	var vista := UIFactory.panel(Color("#56D7C420"), 28, Color("#56D7C43D"))
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vista_text := UIFactory.label("風  ·  鈴  ·  音\n\nあ　い　う　え　お", 44, UIFactory.MINT, &"bold")
	vista_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vista_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vista.add_child(vista_text)
	preview_stack.add_child(vista)

	var info := UIFactory.panel(Color("#171F39F2"), 24, Color("#FFFFFF1A"))
	info.name = "ChapterInfoPanel"
	UIFactory.place(info, Vector2(558, 686), Vector2(1266, 282))
	root.add_child(info)
	var info_row := UIFactory.hbox(24)
	info.add_child(info_row)
	var text_stack := UIFactory.vbox(10)
	text_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chapter_title = UIFactory.label("", 38, UIFactory.INK, &"bold")
	text_stack.add_child(chapter_title)
	chapter_desc = UIFactory.label("", 22, UIFactory.MUTED)
	text_stack.add_child(chapter_desc)
	chapter_progress = UIFactory.progress(0, UIFactory.VIOLET)
	text_stack.add_child(chapter_progress)
	text_stack.add_child(UIFactory.label("本章目标：辨认清音与五个基础元音", 19, UIFactory.GOLD))
	info_row.add_child(text_stack)
	var action_stack := UIFactory.vbox(14)
	action_stack.custom_minimum_size.x = 340
	var reward := UIFactory.badge("奖励摘要 · 词汇 18", UIFactory.GOLD)
	reward.name = "ChapterRewardSummary"
	action_stack.add_child(reward)
	var enter := UIFactory.button("进入章节  →", UIFactory.VIOLET)
	enter.name = "EnterChapterButton"
	enter.pressed.connect(func() -> void: emit_navigation(&"narrative"))
	action_stack.add_child(enter)
	info_row.add_child(action_stack)
	_select_chapter(0)


func _select_chapter(index: int) -> void:
	selected_index = index
	var chapter: Dictionary = CHAPTERS[index]
	chapter_title.text = chapter.title
	chapter_desc.text = chapter.desc
	chapter_progress.value = chapter.progress
