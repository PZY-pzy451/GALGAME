extends ScreenBase

var speaker_label: Label
var dialogue_text: RichTextLabel
var continue_button: Button
var choice_container: VBoxContainer
var dialogue_index := 0
var input_locked := false
var after_battle := false

const LINES := [
	{"speaker": "希音", "text": "你终于醒了。这里的风，本来会唱出五种最古老的声音。"},
	{"speaker": "旅者", "text": "我只听见了……[color=#56d7c4][b]あ[/b][/color]。像有人在很远的地方呼唤。"},
	{"speaker": "希音", "text": "那就是第一道回声。请记住它的形状，也记住它从胸口升起的感觉。"},
	{"speaker": "？？？", "text": "风铃塔下传来扭曲的杂音。回应它，才能让道路重新显现。"},
]


func _background_variant() -> int:
	return 1


func _build(root: Control) -> void:
	var character_layer := Control.new()
	character_layer.name = "CharacterLayer"
	UIFactory.full_rect(character_layer)
	root.add_child(character_layer)
	var left_character := _character_panel("LeftCharacter", "希\n音", UIFactory.CORAL)
	UIFactory.place(left_character, Vector2(80, 120), Vector2(500, 620))
	character_layer.add_child(left_character)
	var right_character := _character_panel("RightCharacter", "？", UIFactory.VIOLET)
	UIFactory.place(right_character, Vector2(1248, 150), Vector2(500, 590))
	right_character.modulate.a = 0.55
	character_layer.add_child(right_character)

	var top_controls := UIFactory.hbox(10)
	top_controls.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_controls.position = Vector2(-410, 0)
	top_controls.size = Vector2(410, 64)
	root.add_child(top_controls)
	for data in [["历史", &"history"], ["自动", &"auto"], ["跳过", &"skip"], ["菜单", &"settings"]]:
		var button := UIFactory.button(data[0], UIFactory.VIOLET, true)
		button.custom_minimum_size = Vector2(92, 58)
		if data[1] == &"settings":
			button.pressed.connect(func() -> void: emit_overlay(&"settings"))
		else:
			button.pressed.connect(func() -> void: emit_toast("%s功能已就绪" % data[0]))
		top_controls.add_child(button)

	var dialogue_panel := UIFactory.panel(Color("#11182EF2"), 26, Color("#A99FFF66"))
	dialogue_panel.name = "DialoguePanel"
	UIFactory.place(dialogue_panel, Vector2(42, 760), Vector2(1740, 220))
	root.add_child(dialogue_panel)
	var dialogue_stack := UIFactory.vbox(8)
	dialogue_panel.add_child(dialogue_stack)
	speaker_label = UIFactory.label("", 26, UIFactory.MINT, &"bold")
	speaker_label.name = "SpeakerNameLabel"
	dialogue_stack.add_child(speaker_label)
	dialogue_text = UIFactory.rich_text("", 28)
	dialogue_text.name = "DialogueText"
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_stack.add_child(dialogue_text)
	continue_button = UIFactory.button("继续  ▾", UIFactory.VIOLET, true)
	continue_button.name = "AdvanceButton"
	continue_button.custom_minimum_size = Vector2(180, 54)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	continue_button.pressed.connect(_advance_dialogue)
	dialogue_stack.add_child(continue_button)

	choice_container = UIFactory.vbox(14)
	choice_container.name = "ChoiceContainer"
	choice_container.set_anchors_preset(Control.PRESET_CENTER)
	choice_container.position = Vector2(-430, -190)
	choice_container.size = Vector2(860, 380)
	choice_container.visible = false
	root.add_child(choice_container)
	var payload: Dictionary = get_meta("route_payload", {})
	after_battle = bool(payload.get("after_battle", false))
	if after_battle:
		speaker_label.text = "希音"
		dialogue_text.text = "你做到了。风铃重新唱出了[color=#56d7c4][b]あ[/b][/color]，这道声音会留在我们的旅途中。"
		continue_button.text = "返回旅途首页  →"
	else:
		_show_line(0)


func _character_panel(node_name: String, glyph: String, color: Color) -> PanelContainer:
	var panel := UIFactory.panel(Color(color, 0.10), 160, Color(color, 0.35))
	panel.name = node_name
	var stack := UIFactory.vbox(6)
	panel.add_child(stack)
	stack.add_child(UIFactory.spacer())
	var glyph_label := UIFactory.label(glyph, 74, color, &"bold")
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(glyph_label)
	stack.add_child(UIFactory.spacer())
	return panel


func _advance_dialogue() -> void:
	if input_locked:
		return
	if after_battle:
		emit_navigation(&"home", {"replace": true})
		return
	dialogue_index += 1
	if dialogue_index >= LINES.size():
		_show_choices()
	else:
		_show_line(dialogue_index)


func _show_line(index: int) -> void:
	var line: Dictionary = LINES[index]
	speaker_label.text = line.speaker
	dialogue_text.text = line.text
	continue_button.text = "回应声音  ▾" if index == LINES.size() - 1 else "继续  ▾"


func _show_choices() -> void:
	input_locked = true
	choice_container.visible = true
	var prompt := UIFactory.label("风铃塔下的声音正在等待——", 32, UIFactory.INK, &"bold")
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_container.add_child(prompt)
	var listen := UIFactory.button("「あ」—— 我听见你了", UIFactory.MINT)
	listen.name = "ChoiceListenButton"
	listen.pressed.connect(_submit_choice.bind(true))
	choice_container.add_child(listen)
	var hesitate := UIFactory.button("先观察周围", UIFactory.VIOLET, true)
	hesitate.name = "ChoiceObserveButton"
	hesitate.pressed.connect(_submit_choice.bind(false))
	choice_container.add_child(hesitate)
	listen.grab_focus()


func _submit_choice(brave: bool) -> void:
	for child in choice_container.get_children():
		if child is Button:
			child.disabled = true
	emit_toast("声音记住了你的选择" if brave else "你谨慎地记住了声音")
	await get_tree().create_timer(0.35).timeout
	emit_navigation(&"battle", {"from_story": true})
