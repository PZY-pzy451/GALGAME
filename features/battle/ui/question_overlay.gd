extends Control
class_name QuestionOverlay

signal answer_submitted(option_id: StringName)
signal play_audio_requested(audio_key: StringName, slow: bool)

var panel: PanelContainer
var option_buttons: Array[Button] = []
var input_lock: Control
var assist_label: Label
var submitted := false


func _ready() -> void:
	UIFactory.full_rect(self)
	_build()
	reset_question()


func _build() -> void:
	var mask := ColorRect.new()
	mask.name = "QuestionMask"
	mask.color = Color("#05071299")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(mask)
	add_child(mask)
	panel = UIFactory.panel(Color("#17203CFB"), 28, Color("#8276E888"))
	panel.name = "QuestionMainPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-424, -245)
	panel.size = Vector2(848, 490)
	add_child(panel)
	var stack := UIFactory.vbox(14)
	panel.add_child(stack)
	var top := UIFactory.hbox(12)
	stack.add_child(top)
	var prompt := UIFactory.label("聆听声音，选择对应的假名", 26, UIFactory.INK, &"bold")
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(prompt)
	var normal := UIFactory.icon_button("▶", "正常播放")
	normal.name = "PlayNormalButton"
	normal.pressed.connect(func() -> void: play_audio_requested.emit(&"question_a", false))
	top.add_child(normal)
	var slow := UIFactory.icon_button("◷", "慢速播放")
	slow.name = "PlaySlowButton"
	slow.pressed.connect(func() -> void:
		assist_label.text = "已使用慢速播放 · 继续聆听就好"
		play_audio_requested.emit(&"question_a", true)
	)
	top.add_child(slow)
	var target := UIFactory.panel(Color("#0D1429DD"), 18, Color("#56D7C43D"))
	target.name = "TargetDisplay"
	target.custom_minimum_size.y = 110
	var target_label := UIFactory.label("♪　来自风铃的第一个声音　♪", 28, UIFactory.MINT, &"bold")
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target.add_child(target_label)
	stack.add_child(target)
	var grid := GridContainer.new()
	grid.name = "AnswerGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	stack.add_child(grid)
	var options := [{"id": &"a", "text": "あ"}, {"id": &"i", "text": "い"}, {"id": &"u", "text": "う"}, {"id": &"e", "text": "え"}]
	for option in options:
		var button := UIFactory.button(option.text, UIFactory.VIOLET, true)
		button.name = "Answer%sButton" % str(option.id).to_upper()
		button.custom_minimum_size = Vector2(360, 76)
		button.add_theme_font_size_override("font_size", 34)
		button.pressed.connect(_submit.bind(option.id))
		option_buttons.append(button)
		grid.add_child(button)
	assist_label = UIFactory.label("", 19, UIFactory.MUTED)
	assist_label.name = "AssistStateLabel"
	stack.add_child(assist_label)
	input_lock = Control.new()
	input_lock.name = "QuestionInputLock"
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	UIFactory.full_rect(input_lock)
	add_child(input_lock)


func reset_question() -> void:
	submitted = false
	if input_lock != null:
		input_lock.visible = false
	for button in option_buttons:
		button.disabled = false
	if assist_label != null:
		assist_label.text = "可使用慢速播放，不影响学习评价"
	if not option_buttons.is_empty():
		option_buttons[0].grab_focus()


func _submit(option_id: StringName) -> void:
	if submitted:
		return
	submitted = true
	input_lock.visible = true
	for button in option_buttons:
		button.disabled = true
	answer_submitted.emit(option_id)
