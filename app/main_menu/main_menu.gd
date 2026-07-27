extends ScreenBase


func _background_variant() -> int:
	return 1


func _build(root: Control) -> void:
	var title_block := UIFactory.vbox(10)
	title_block.name = "TitleArea"
	UIFactory.place(title_block, Vector2(70, 72), Vector2(780, 280))
	root.add_child(title_block)
	title_block.add_child(UIFactory.badge("声音 × 假名 × 异世界物语", UIFactory.MINT))
	var title := UIFactory.label("五十音异世界", 64, UIFactory.INK, &"bold")
	title_block.add_child(title)
	var subtitle := UIFactory.label("失 落 的 声 音", 32, UIFactory.GOLD)
	title_block.add_child(subtitle)
	title_block.add_child(UIFactory.label("聆听每一个音节，找回被遗忘的名字。", 24, UIFactory.MUTED))

	var menu := UIFactory.vbox(14)
	menu.name = "MenuButtonContainer"
	UIFactory.place(menu, Vector2(70, 410), Vector2(400, 390))
	root.add_child(menu)
	var new_game := UIFactory.button("开启新旅途", UIFactory.VIOLET)
	new_game.name = "NewGameButton"
	new_game.pressed.connect(func() -> void: emit_navigation(&"home", {"new_game": true}))
	menu.add_child(new_game)
	var continue_game := UIFactory.button("继续聆听", UIFactory.MINT)
	continue_game.name = "ContinueGameButton"
	continue_game.disabled = not SaveService.has_save()
	continue_game.tooltip_text = "尚无可继续的存档" if continue_game.disabled else "读取最近存档"
	continue_game.pressed.connect(func() -> void: emit_navigation(&"home"))
	menu.add_child(continue_game)
	var settings := UIFactory.button("声音与设置", UIFactory.VIOLET, true)
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: emit_overlay(&"settings"))
	menu.add_child(settings)
	var exit_help := UIFactory.button("旅者指南", UIFactory.VIOLET, true)
	exit_help.name = "HelpButton"
	exit_help.pressed.connect(func() -> void: emit_overlay(&"help"))
	menu.add_child(exit_help)

	var top_actions := UIFactory.hbox(12)
	top_actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_actions.position = Vector2(-168, 4)
	top_actions.size = Vector2(168, 72)
	root.add_child(top_actions)
	var announcement := UIFactory.icon_button("◇", "公告")
	announcement.name = "AnnouncementButton"
	announcement.pressed.connect(func() -> void: emit_overlay(&"announcement"))
	top_actions.add_child(announcement)
	var help := UIFactory.icon_button("?", "帮助")
	help.name = "QuickHelpButton"
	help.pressed.connect(func() -> void: emit_overlay(&"help"))
	top_actions.add_child(help)

	var world_card := UIFactory.panel(Color("#141C36E8"), 34, Color("#8276E866"))
	world_card.name = "WorldPreviewPanel"
	world_card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	world_card.position = Vector2(-760, -255)
	world_card.size = Vector2(690, 540)
	root.add_child(world_card)
	var world_stack := UIFactory.vbox(20)
	world_card.add_child(world_stack)
	var glyph_row := UIFactory.hbox(20)
	glyph_row.alignment = BoxContainer.ALIGNMENT_CENTER
	for glyph_text in ["あ", "か", "さ", "た", "な"]:
		var glyph_panel := UIFactory.panel(Color("#8276E82B"), 28, Color("#A99FFF55"))
		glyph_panel.custom_minimum_size = Vector2(92, 112)
		var glyph := UIFactory.label(glyph_text, 44, UIFactory.INK, &"bold")
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph_panel.add_child(glyph)
		glyph_row.add_child(glyph_panel)
	world_stack.add_child(glyph_row)
	var echo_title := UIFactory.label("风铃镇的回声正在苏醒", 34, UIFactory.INK, &"bold")
	echo_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_stack.add_child(echo_title)
	var echo_body := UIFactory.label("声音化为光纹，在夜色中指向第一道裂隙。", 23, UIFactory.MUTED)
	echo_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_stack.add_child(echo_body)
	var waveform := UIFactory.hbox(8)
	waveform.alignment = BoxContainer.ALIGNMENT_CENTER
	for height in [34, 58, 86, 52, 104, 74, 42, 88, 56, 30]:
		var bar := ColorRect.new()
		bar.color = Color(UIFactory.MINT, 0.65)
		bar.custom_minimum_size = Vector2(14, height)
		waveform.add_child(bar)
	world_stack.add_child(waveform)

	if SaveService.has_save():
		var save_card := UIFactory.panel(Color("#18233AF2"), 20, Color("#56D7C455"))
		save_card.name = "SaveSummaryCard"
		save_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		save_card.position = Vector2(-600, -248)
		save_card.size = Vector2(550, 210)
		root.add_child(save_card)
		var summary := SaveService.summary()
		var save_stack := UIFactory.vbox(8)
		save_card.add_child(save_stack)
		save_stack.add_child(UIFactory.label("最近的回声", 20, UIFactory.MINT, &"bold"))
		save_stack.add_child(UIFactory.label(str(summary.get("chapter", "序章")), 28, UIFactory.INK, &"bold"))
		save_stack.add_child(UIFactory.label("进度 %d%%  ·  已学习 %d 词  ·  %s" % [summary.get("progress", 0), summary.get("learned", 0), summary.get("updated_at", "")], 20, UIFactory.MUTED))

	var company := UIFactory.label(
		AppVersionInfo.footer_text(),
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	company.name = "MainMenuVersionLabel"
	company.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	company.position = Vector2(0, -38)
	company.size = Vector2(720, 32)
	root.add_child(company)
