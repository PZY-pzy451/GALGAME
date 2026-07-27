extends Control
class_name ActionItemDetailOverlay

signal closed

var title_label: Label
var body_label: Label
var cost_badge: PanelContainer


func _ready() -> void:
	UIFactory.full_rect(self)
	var mask := ColorRect.new()
	mask.color = Color("#050712B8")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(mask)
	mask.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			hide_detail()
	)
	add_child(mask)
	var panel := UIFactory.panel(Color("#17203CFB"), 28, Color("#8276E888"))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-350, -280)
	panel.size = Vector2(700, 560)
	add_child(panel)
	var stack := UIFactory.vbox(16)
	panel.add_child(stack)
	var top := UIFactory.hbox(12)
	stack.add_child(top)
	title_label = UIFactory.label("行动详情", 36, UIFactory.INK, &"bold")
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	var close_button := UIFactory.icon_button("×", "关闭")
	close_button.pressed.connect(hide_detail)
	top.add_child(close_button)
	cost_badge = UIFactory.badge("消耗 0 声能", UIFactory.GOLD)
	stack.add_child(cost_badge)
	var visual := UIFactory.panel(Color("#8276E824"), 24, Color("#A99FFF44"))
	visual.custom_minimum_size.y = 220
	var glyph := UIFactory.label("響", 72, UIFactory.MINT, &"bold")
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visual.add_child(glyph)
	stack.add_child(visual)
	body_label = UIFactory.label("", 24, UIFactory.MUTED)
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(body_label)
	visible = false


func show_detail(data: Dictionary) -> void:
	title_label.text = data.get("display_name", "行动详情")
	body_label.text = data.get("short_description", "") + "\n\n通用行动项 · 框架阶段不定义类型与具体效果。"
	var cost_text := cost_badge.get_child(0) as Label
	cost_text.text = "消耗 %d 声能" % int(data.get("cost", 0))
	visible = true
	move_to_front()


func hide_detail() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
