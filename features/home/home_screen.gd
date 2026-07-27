extends ScreenBase


func _background_variant() -> int:
	return 2


func _build(root: Control) -> void:
	var player_panel := UIFactory.panel(Color("#17213DE8"), 22, Color("#56D7C43F"))
	player_panel.name = "PlayerSummaryPanel"
	UIFactory.place(player_panel, Vector2(0, 0), Vector2(520, 96))
	root.add_child(player_panel)
	var player_row := UIFactory.hbox(16)
	player_panel.add_child(player_row)
	var avatar := UIFactory.panel(Color("#8276E83D"), 24, Color("#A99FFF55"))
	avatar.custom_minimum_size = Vector2(68, 68)
	var avatar_glyph := UIFactory.label("旅", 28, UIFactory.MINT, &"bold")
	avatar_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.add_child(avatar_glyph)
	player_row.add_child(avatar)
	var player_text := UIFactory.vbox(0)
	player_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_text.add_child(UIFactory.label("无名旅者", 26, UIFactory.INK, &"bold"))
	player_text.add_child(UIFactory.label("序章 · 声音的裂隙  ·  已同步", 18, UIFactory.MUTED))
	player_row.add_child(player_text)
	player_panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			emit_overlay(&"profile")
	)

	var top_actions := UIFactory.hbox(12)
	top_actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_actions.position = Vector2(-252, 0)
	top_actions.size = Vector2(252, 72)
	root.add_child(top_actions)
	for data in [["◇", &"announcement"], ["?", &"help"], ["⚙", &"settings"]]:
		var button := UIFactory.icon_button(data[0])
		button.pressed.connect(func() -> void: emit_overlay(data[1]))
		top_actions.add_child(button)

	var story := UIFactory.panel(Color("#2B2445EE"), 30, Color("#A99FFF66"))
	story.name = "MainStoryCard"
	UIFactory.place(story, Vector2(58, 146), Vector2(680, 590))
	root.add_child(story)
	var story_stack := UIFactory.vbox(18)
	story.add_child(story_stack)
	story_stack.add_child(UIFactory.badge("MAIN STORY · 08%", UIFactory.VIOLET))
	story_stack.add_child(UIFactory.label("序章\n声音的裂隙", 48, UIFactory.INK, &"bold"))
	story_stack.add_child(UIFactory.label("风铃镇失去了清晨的第一个音。循着微弱的「あ」，踏入裂隙。", 24, UIFactory.MUTED))
	story_stack.add_child(UIFactory.spacer())
	story_stack.add_child(UIFactory.progress(8, UIFactory.VIOLET))
	var story_button := UIFactory.button("继续主线  →", UIFactory.VIOLET)
	story_button.name = "ContinueStoryButton"
	story_button.pressed.connect(func() -> void: emit_navigation(&"chapter"))
	story_stack.add_child(story_button)

	var review := _summary_card("今日复习", "12", "预计 6 分钟", UIFactory.MINT)
	review.name = "TodayReviewCard"
	UIFactory.place(review, Vector2(790, 146), Vector2(420, 276))
	root.add_child(review)
	var review_button := UIFactory.button("开始复习", UIFactory.MINT)
	review_button.name = "StartReviewButton"
	review_button.custom_minimum_size = Vector2(364, 66)
	review_button.pressed.connect(func() -> void: emit_navigation(&"battle", {"review": true}))
	var review_stack := review.get_child(0) as VBoxContainer
	review_stack.add_child(UIFactory.spacer())
	review_stack.add_child(review_button)

	var vocab := _summary_card("单词书", "18", "已解锁词汇", UIFactory.GOLD)
	vocab.name = "VocabularyCard"
	UIFactory.place(vocab, Vector2(1240, 146), Vector2(420, 276))
	root.add_child(vocab)
	var vocab_button := UIFactory.button("打开词典", UIFactory.GOLD)
	vocab_button.name = "OpenVocabularyButton"
	vocab_button.custom_minimum_size = Vector2(364, 66)
	vocab_button.pressed.connect(func() -> void: emit_navigation(&"vocabulary"))
	var vocab_stack := vocab.get_child(0) as VBoxContainer
	vocab_stack.add_child(UIFactory.spacer())
	vocab_stack.add_child(vocab_button)

	var companion := UIFactory.panel(Color("#17213DE8"), 28, Color("#FF8E8740"))
	companion.name = "CharacterCompanionPanel"
	UIFactory.place(companion, Vector2(790, 450), Vector2(870, 286))
	root.add_child(companion)
	var companion_row := UIFactory.hbox(24)
	companion.add_child(companion_row)
	var spirit := UIFactory.panel(Color("#FF8E872E"), 90, Color("#FFB1AB55"))
	spirit.custom_minimum_size = Vector2(210, 238)
	var face := UIFactory.label("シ\nオ\nン", 40, UIFactory.CORAL, &"bold")
	face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spirit.add_child(face)
	companion_row.add_child(spirit)
	var speech := UIFactory.vbox(10)
	speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speech.add_child(UIFactory.badge("希音 · 声音精灵", UIFactory.CORAL))
	speech.add_child(UIFactory.label("“你听见了吗？\n风里藏着今天的第一个音。”", 30, UIFactory.INK, &"bold"))
	speech.add_child(UIFactory.label("下一目标：找到风铃塔下的「か」", 20, UIFactory.MUTED))
	companion_row.add_child(speech)

	var status := UIFactory.panel(Color("#111A30E8"), 18, Color("#FFFFFF14"))
	status.name = "QuickStatusBar"
	UIFactory.place(status, Vector2(790, 762), Vector2(870, 74))
	root.add_child(status)
	var status_row := UIFactory.hbox(30)
	status.add_child(status_row)
	for item in [["●", "自动存档", UIFactory.MINT], ["◉", "语音就绪", UIFactory.VIOLET], ["◇", "离线可用", UIFactory.GOLD]]:
		var label_node := UIFactory.label(item[0] + "  " + item[1], 19, item[2])
		label_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status_row.add_child(label_node)
	status.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			emit_overlay(&"status")
	)

	var nav := UIFactory.panel(Color("#10172AF5"), 22, Color("#FFFFFF1A"))
	nav.name = "BottomNavigation"
	UIFactory.place(nav, Vector2(300, 878), Vector2(1224, 90))
	root.add_child(nav)
	var nav_row := UIFactory.hbox(12)
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_child(nav_row)
	for data in [["⌂  首页", &"home"], ["◇  主线", &"chapter"], ["◉  复习", &"battle"], ["あ  单词书", &"vocabulary"], ["⚙  设置", &"settings"]]:
		var button := UIFactory.button(data[0], UIFactory.VIOLET, data[1] != &"home")
		button.custom_minimum_size = Vector2(190, 58)
		if data[1] == &"settings":
			button.pressed.connect(func() -> void: emit_overlay(&"settings"))
		else:
			button.pressed.connect(func() -> void: emit_navigation(data[1]))
		nav_row.add_child(button)


func _summary_card(title: String, value: String, subtitle: String, color: Color) -> PanelContainer:
	var card := UIFactory.panel(Color("#17213DEB"), 26, Color(color, 0.42))
	var stack := UIFactory.vbox(0)
	card.add_child(stack)
	stack.add_child(UIFactory.label(title, 22, color, &"bold"))
	stack.add_child(UIFactory.label(value, 56, UIFactory.INK, &"bold"))
	stack.add_child(UIFactory.label(subtitle, 19, UIFactory.MUTED))
	return card
