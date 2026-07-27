extends Control
class_name BattlePauseOverlay

signal pause_action_requested(action: StringName)

var turn_label: Label
var summary_label: Label
var panel: PanelContainer
var is_paused: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	_build()
	visible = false


func _build() -> void:
	var mask := ColorRect.new()
	mask.name = "PauseMask"
	mask.color = Color("#050712CC")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.place(mask, Vector2.ZERO, Vector2(1920.0, 1080.0))
	add_child(mask)
	panel = UIFactory.panel(Color("#171F3BFC"), 30, Color("#8276E888"))
	panel.name = "PauseMainPanel"
	UIFactory.place(panel, Vector2(600, 170), Vector2(720, 740))
	add_child(panel)
	var stack := UIFactory.vbox(14)
	panel.add_child(stack)
	turn_label = UIFactory.label("战斗暂停", 42, UIFactory.INK, &"bold")
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(turn_label)
	summary_label = UIFactory.label("回合 1 · 规划阶段\n心音 100 / 100 · 声能 3 / 3\n敌人：失真回声", 23, UIFactory.MUTED)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_label.custom_minimum_size.y = 150
	stack.add_child(summary_label)
	for data in [["继续战斗", &"resume", UIFactory.MINT], ["声音与设置", &"settings", UIFactory.VIOLET], ["重新开始", &"restart", UIFactory.GOLD], ["放弃战斗", &"abandon", UIFactory.DANGER]]:
		var button := UIFactory.button(data[0], data[2], data[1] == &"settings")
		button.name = "%sButton" % str(data[1]).capitalize()
		button.pressed.connect(func() -> void: pause_action_requested.emit(data[1]))
		stack.add_child(button)


func open_pause(turn: int, phase: String) -> void:
	turn_label.text = "战斗暂停 · 回合 %d" % turn
	summary_label.text = "当前阶段：%s\n心音 100 / 100 · 声能 3 / 3\n敌人：失真回声" % phase
	visible = true
	is_paused = true
	var resume := find_child("ResumeButton", true, false)
	if resume is Button:
		resume.grab_focus()


func close_pause() -> void:
	visible = false
	is_paused = false
