extends Control
class_name FeedbackOverlay

signal feedback_completed
signal replay_requested

var result_panel: PanelContainer
var result_title: Label
var result_detail: Label
var replay_button: Button
var continue_button: Button


func _ready() -> void:
	UIFactory.full_rect(self)
	_build()


func _build() -> void:
	var mask := ColorRect.new()
	mask.name = "FeedbackInputLock"
	mask.color = Color("#05071277")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(mask)
	add_child(mask)
	result_panel = UIFactory.panel(Color("#17213CF7"), 28, Color("#56D7C488"))
	result_panel.name = "FeedbackResultPanel"
	result_panel.set_anchors_preset(Control.PRESET_CENTER)
	result_panel.position = Vector2(-390, 70)
	result_panel.size = Vector2(780, 250)
	add_child(result_panel)
	var stack := UIFactory.vbox(12)
	result_panel.add_child(stack)
	result_title = UIFactory.label("声音回应了你", 38, UIFactory.MINT, &"bold")
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(result_title)
	result_detail = UIFactory.label("正确：あ · 朝（あさ）", 24, UIFactory.INK)
	result_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(result_detail)
	var row := UIFactory.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(row)
	replay_button = UIFactory.button("再听一次", UIFactory.VIOLET, true)
	replay_button.name = "ReplayFeedbackButton"
	replay_button.custom_minimum_size.x = 210
	replay_button.pressed.connect(func() -> void: replay_requested.emit())
	row.add_child(replay_button)
	continue_button = UIFactory.button("继续", UIFactory.MINT)
	continue_button.name = "ContinueFeedbackButton"
	continue_button.custom_minimum_size.x = 240
	continue_button.pressed.connect(func() -> void: feedback_completed.emit())
	row.add_child(continue_button)


func present(correct: bool, selected: String = "") -> void:
	if correct:
		result_title.text = "声音回应了你"
		result_title.add_theme_color_override("font_color", UIFactory.MINT)
		result_detail.text = "正确：あ · 朝（あさ）\n独立辨认成功"
	else:
		result_title.text = "再听一次，就会更清晰"
		result_title.add_theme_color_override("font_color", UIFactory.GOLD)
		result_detail.text = "你选择了「%s」 · 正确答案是「あ」\n注意开口自然放松，声音从胸口升起。" % selected
	replay_button.visible = not correct
	continue_button.grab_focus()
	result_panel.scale = Vector2(0.92, 0.92)
	result_panel.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(result_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(result_panel, "modulate:a", 1.0, 0.16)
