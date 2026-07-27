extends Control
class_name ScreenBase

signal navigate_requested(route: StringName, payload: Dictionary)
signal overlay_requested(kind: StringName, payload: Dictionary)
signal toast_requested(message: String, tone: StringName)
signal retry_requested

var safe_root: MarginContainer
var content_root: Control
var state_layer: Control
var state_title: Label
var state_message: Label
var state_retry_button: Button
var state_back_button: Button


func _ready() -> void:
	UIFactory.full_rect(self)
	var backdrop := AuroraBackdrop.new()
	backdrop.name = "BackgroundLayer"
	backdrop.variant = _background_variant()
	UIFactory.full_rect(backdrop)
	add_child(backdrop)

	safe_root = MarginContainer.new()
	safe_root.name = "SafeAreaRoot"
	UIFactory.full_rect(safe_root)
	safe_root.add_theme_constant_override("margin_left", 48)
	safe_root.add_theme_constant_override("margin_top", 32)
	safe_root.add_theme_constant_override("margin_right", 48)
	safe_root.add_theme_constant_override("margin_bottom", 32)
	add_child(safe_root)

	content_root = Control.new()
	content_root.name = "ScreenContent"
	content_root.layout_mode = 2
	safe_root.add_child(content_root)
	_build(content_root)
	_build_state_layer()
	call_deferred("_focus_default")


func _build(_root: Control) -> void:
	pass


func _background_variant() -> int:
	return 0


func _focus_default() -> void:
	var nodes := find_children("*", "Button", true, false)
	for node in nodes:
		if node is Button and node.visible and not node.disabled:
			node.grab_focus()
			return


func emit_navigation(route: StringName, payload: Dictionary = {}) -> void:
	navigate_requested.emit(route, payload)


func emit_overlay(kind: StringName, payload: Dictionary = {}) -> void:
	overlay_requested.emit(kind, payload)


func emit_toast(message: String, tone: StringName = &"info") -> void:
	toast_requested.emit(message, tone)


func set_ui_state(state: StringName, message: String = "") -> void:
	if state_layer == null:
		return
	state_layer.visible = state != &"NORMAL"
	state_retry_button.visible = state == &"ERROR"
	state_back_button.visible = state in [&"EMPTY", &"ERROR"]
	match state:
		&"LOADING":
			state_title.text = "正在聆听…"
			state_message.text = message if not message.is_empty() else "正在准备页面内容"
		&"EMPTY":
			state_title.text = "这里还没有回声"
			state_message.text = message if not message.is_empty() else "完成新的旅程后，内容会出现在这里。"
		&"ERROR":
			state_title.text = "声音暂时中断"
			state_message.text = message if not message.is_empty() else "可以重试，或安全返回上一页。"
		&"LOCKED":
			state_title.text = "正在保存重要回声"
			state_message.text = message if not message.is_empty() else "请稍候，当前操作暂时锁定。"
	if state_layer.visible:
		state_layer.move_to_front()


func _build_state_layer() -> void:
	state_layer = Control.new()
	state_layer.name = "ScreenStateLayer"
	state_layer.z_index = 700
	state_layer.visible = false
	UIFactory.full_rect(state_layer)
	add_child(state_layer)
	var mask := ColorRect.new()
	mask.color = Color("#070A18D9")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(mask)
	state_layer.add_child(mask)
	var panel := UIFactory.panel(Color("#17203CF8"), 26, Color("#8276E866"))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-330, -190)
	panel.size = Vector2(660, 380)
	state_layer.add_child(panel)
	var stack := UIFactory.vbox(16)
	panel.add_child(stack)
	var glyph := UIFactory.label("◌", 54, UIFactory.MINT, &"bold")
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(glyph)
	state_title = UIFactory.label("正在聆听…", 34, UIFactory.INK, &"bold")
	state_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(state_title)
	state_message = UIFactory.label("", 22, UIFactory.MUTED)
	state_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_message.custom_minimum_size.y = 80
	stack.add_child(state_message)
	var row := UIFactory.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(row)
	state_back_button = UIFactory.button("安全返回", UIFactory.VIOLET, true)
	state_back_button.custom_minimum_size.x = 220
	state_back_button.pressed.connect(func() -> void: emit_navigation(&"back"))
	row.add_child(state_back_button)
	state_retry_button = UIFactory.button("重新尝试", UIFactory.MINT)
	state_retry_button.custom_minimum_size.x = 220
	state_retry_button.pressed.connect(func() -> void: retry_requested.emit())
	row.add_child(state_retry_button)
