extends ScreenBase


func _background_variant() -> int:
	return 1


func _build(root: Control) -> void:
	var save_state := UIFactory.badge("● 已安全保存", UIFactory.MINT)
	save_state.name = "SaveStatus"
	save_state.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	save_state.position = Vector2(-240, 92)
	save_state.size = Vector2(240, 44)
	root.add_child(save_state)

	var title := UIFactory.label("声音回应了你", 58, UIFactory.INK, &"bold")
	title.name = "ResultTitle"
	UIFactory.place(title, Vector2(480, 24), Vector2(864, 86))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	var subtitle := UIFactory.label("风铃镇的第一道回声恢复了清澈", 24, UIFactory.MINT)
	UIFactory.place(subtitle, Vector2(480, 106), Vector2(864, 48))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(subtitle)

	var learning := _summary_panel("学习摘要", UIFactory.MINT)
	learning.name = "LearningSummaryPanel"
	UIFactory.place(learning, Vector2(190, 184), Vector2(640, 480))
	root.add_child(learning)
	var learning_stack := learning.get_child(0) as VBoxContainer
	learning_stack.add_child(_metric_row("题目完成", "1 / 1", UIFactory.INK))
	learning_stack.add_child(_metric_row("独立正确", "1", UIFactory.MINT))
	learning_stack.add_child(_metric_row("辅助正确", "0", UIFactory.GOLD))
	learning_stack.add_child(_metric_row("需要再听", "0", UIFactory.CORAL))
	learning_stack.add_child(UIFactory.separator())
	learning_stack.add_child(UIFactory.label("新词已记录：朝（あさ）", 22, UIFactory.MUTED))

	var battle := _summary_panel("战斗摘要", UIFactory.VIOLET)
	battle.name = "BattleSummaryPanel"
	UIFactory.place(battle, Vector2(994, 184), Vector2(640, 480))
	root.add_child(battle)
	var battle_stack := battle.get_child(0) as VBoxContainer
	battle_stack.add_child(_metric_row("完成回合", "1", UIFactory.INK))
	battle_stack.add_child(_metric_row("回应伤害", "40", UIFactory.CORAL))
	battle_stack.add_child(_metric_row("剩余心音", "100%", UIFactory.MINT))
	battle_stack.add_child(_metric_row("使用行动项", "1", UIFactory.GOLD))
	battle_stack.add_child(UIFactory.separator())
	battle_stack.add_child(UIFactory.label("通用行动框架运行正常", 22, UIFactory.MUTED))

	var focus := UIFactory.panel(Color("#172B35F0"), 22, Color("#56D7C466"))
	focus.name = "FocusWordsPanel"
	UIFactory.place(focus, Vector2(190, 700), Vector2(1444, 126))
	root.add_child(focus)
	var focus_row := UIFactory.hbox(20)
	focus.add_child(focus_row)
	var focus_title := UIFactory.label("重点词", 24, UIFactory.MINT, &"bold")
	focus_title.custom_minimum_size.x = 100
	focus_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	focus_row.add_child(focus_title)
	for word in ["あさ  朝  ·  早晨", "おと  音  ·  声音", "かぜ  風  ·  风"]:
		var badge := UIFactory.badge(word, UIFactory.MINT)
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_row.add_child(badge)

	var actions := UIFactory.hbox(18)
	UIFactory.place(actions, Vector2(190, 892), Vector2(1444, 76))
	root.add_child(actions)
	var replay := UIFactory.button("▶ 重新聆听", UIFactory.VIOLET, true)
	replay.name = "ReplayCoreAudioButton"
	replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay.pressed.connect(func() -> void:
		AudioService.play_voice(&"asa", false)
		emit_toast("正在播放：あさ")
	)
	actions.add_child(replay)
	var review := UIFactory.button("立即复习", UIFactory.GOLD)
	review.name = "ReviewMistakesButton"
	review.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	review.pressed.connect(func() -> void: emit_navigation(&"battle", {"review": true, "replace": true}))
	actions.add_child(review)
	var continue_story := UIFactory.button("继续剧情  →", UIFactory.MINT)
	continue_story.name = "ContinueStoryButton"
	continue_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	continue_story.pressed.connect(func() -> void: emit_navigation(&"narrative", {"after_battle": true, "save_result": true, "replace": true}))
	actions.add_child(continue_story)


func _summary_panel(title: String, color: Color) -> PanelContainer:
	var panel := UIFactory.panel(Color("#17213DF2"), 28, Color(color, 0.45))
	var stack := UIFactory.vbox(14)
	panel.add_child(stack)
	stack.add_child(UIFactory.label(title, 34, color, &"bold"))
	return panel


func _metric_row(label_text: String, value: String, color: Color) -> HBoxContainer:
	var row := UIFactory.hbox(12)
	var label_node := UIFactory.label(label_text, 23, UIFactory.MUTED)
	label_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label_node)
	var value_node := UIFactory.label(value, 30, color, &"bold")
	value_node.custom_minimum_size.x = 100
	value_node.autowrap_mode = TextServer.AUTOWRAP_OFF
	value_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_node)
	return row
