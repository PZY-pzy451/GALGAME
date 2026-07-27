extends CanvasLayer
class_name CommonOverlayLayer

signal modal_closed
signal modal_action(action: StringName)
signal transition_finished

var modal_root: Control
var modal_panel: PanelContainer
var modal_title: Label
var modal_content: VBoxContainer
var toast_root: VBoxContainer
var transition_rect: ColorRect
var global_input_lock: Control


func _ready() -> void:
	layer = 90
	_build_overlay()


func _build_overlay() -> void:
	var root := Control.new()
	root.name = "OverlayRoot"
	# The persistent overlay host must be transparent to pointer input. Its
	# visible children (modal mask, transition and global lock) opt into STOP.
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIFactory.full_rect(root)
	add_child(root)

	modal_root = Control.new()
	modal_root.name = "ModalRoot"
	UIFactory.full_rect(modal_root)
	modal_root.visible = false
	root.add_child(modal_root)

	var mask := ColorRect.new()
	mask.name = "ModalMask"
	mask.color = Color("#060915B8")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(mask)
	mask.gui_input.connect(_on_mask_input)
	modal_root.add_child(mask)

	modal_panel = UIFactory.panel(Color("#171E38FA"), 28, Color("#8F86EA66"))
	modal_panel.name = "ModalContainer"
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.position = Vector2(-400, -320)
	modal_panel.size = Vector2(800, 640)
	modal_root.add_child(modal_panel)

	var outer := UIFactory.vbox(18)
	modal_panel.add_child(outer)

	var title_row := UIFactory.hbox(16)
	title_row.name = "ModalTitleBar"
	outer.add_child(title_row)
	modal_title = UIFactory.label("系统面板", 38, UIFactory.INK, &"bold")
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(modal_title)
	var close := UIFactory.icon_button("×", "关闭")
	close.name = "ModalCloseButton"
	close.pressed.connect(close_modal)
	title_row.add_child(close)
	outer.add_child(UIFactory.separator())

	var scroll := ScrollContainer.new()
	scroll.name = "ModalContentArea"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	modal_content = UIFactory.vbox(18)
	modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(modal_content)

	toast_root = UIFactory.vbox(12)
	toast_root.name = "ToastRoot"
	toast_root.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast_root.position = Vector2(-454, 112)
	toast_root.size = Vector2(414, 360)
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_root)

	transition_rect = ColorRect.new()
	transition_rect.name = "TransitionRoot"
	transition_rect.color = Color("#080B1B00")
	transition_rect.visible = false
	transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(transition_rect)
	root.add_child(transition_rect)

	global_input_lock = Control.new()
	global_input_lock.name = "GlobalInputLock"
	global_input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	global_input_lock.visible = false
	UIFactory.full_rect(global_input_lock)
	root.add_child(global_input_lock)


func is_modal_open() -> bool:
	return modal_root.visible


func show_modal(kind: StringName, payload: Dictionary = {}) -> void:
	for child in modal_content.get_children():
		child.queue_free()
	modal_title.text = _title_for(kind, payload)
	match kind:
		&"settings":
			_build_settings()
		&"help":
			_build_help()
		&"announcement":
			_build_announcement()
		&"profile":
			_build_profile()
		&"status":
			_build_status()
		&"confirm_abandon":
			_build_confirm("要放弃本次战斗吗？", "进度会返回剧情安全节点。", &"abandon")
		_:
			_build_message(payload.get("body", "声音仍在远方回响。"))
	modal_root.visible = true
	modal_panel.modulate.a = 0.0
	modal_panel.scale = Vector2(0.96, 0.96)
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(modal_panel, "modulate:a", 1.0, 0.18)
	tween.tween_property(modal_panel, "scale", Vector2.ONE, 0.22)
	var close_button := modal_panel.find_child("ModalCloseButton", true, false)
	if close_button is Button:
		close_button.grab_focus()


func close_modal() -> void:
	if not modal_root.visible:
		return
	modal_root.visible = false
	modal_closed.emit()


func show_toast(message: String, tone: StringName = &"info") -> void:
	var tone_color := UIFactory.MINT
	if tone == &"warning":
		tone_color = UIFactory.GOLD
	elif tone == &"error":
		tone_color = UIFactory.DANGER
	var card := UIFactory.panel(Color("#171E38F5"), 18, Color(tone_color, 0.65))
	card.custom_minimum_size = Vector2(390, 78)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := UIFactory.hbox(12)
	card.add_child(row)
	var dot := UIFactory.label("●", 18, tone_color)
	row.add_child(dot)
	var text_node := UIFactory.label(message, 21)
	text_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_node)
	toast_root.add_child(card)
	card.modulate.a = 0.0
	card.position.x = 30.0
	var enter := create_tween().set_parallel(true)
	enter.tween_property(card, "modulate:a", 1.0, 0.18)
	enter.tween_property(card, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(2.8).timeout
	if not is_instance_valid(card):
		return
	var exit_tween := create_tween().set_parallel(true)
	exit_tween.tween_property(card, "modulate:a", 0.0, 0.22)
	exit_tween.tween_property(card, "position:x", 24.0, 0.22)
	await exit_tween.finished
	if is_instance_valid(card):
		card.queue_free()


func fade_to(alpha: float) -> void:
	transition_rect.visible = true
	transition_rect.color.a = 1.0 - alpha if alpha <= 0.01 else transition_rect.color.a
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(transition_rect, "color:a", alpha, 0.28)
	await tween.finished
	if alpha <= 0.01:
		transition_rect.visible = false
	transition_finished.emit()


func set_global_lock(locked: bool) -> void:
	global_input_lock.visible = locked


func _title_for(kind: StringName, payload: Dictionary) -> String:
	if payload.has("title"):
		return str(payload.title)
	match kind:
		&"settings": return "声音与阅读设置"
		&"help": return "旅者指南"
		&"announcement": return "世界回声"
		&"profile": return "旅者档案"
		&"status": return "系统状态"
		&"confirm_abandon": return "返回安全节点"
		_: return "提示"


func _build_settings() -> void:
	_add_section_title("声音")
	_add_slider_row("主音量", 78)
	_add_slider_row("语音音量", 92)
	_add_section_title("阅读")
	_add_slider_row("文字速度", 64)
	var toggle := CheckButton.new()
	toggle.text = "日语目标词始终高亮"
	toggle.button_pressed = true
	toggle.add_theme_font_size_override("font_size", 24)
	modal_content.add_child(toggle)
	var save_button := UIFactory.button("保存设置", UIFactory.MINT)
	save_button.pressed.connect(func() -> void:
		show_toast("设置已保存", &"info")
		close_modal()
	)
	modal_content.add_child(save_button)


func _build_help() -> void:
	_build_message("鼠标 / 触摸：选择与确认\n方向键 / 手柄：移动焦点\nEsc / 返回键：关闭上层界面\n\n战斗中先选择行动项，再确认并回应声音题目。慢速播放是一种学习辅助，不会产生负面评价。")


func _build_announcement() -> void:
	_add_section_title("V5.0 · 框架回声")
	_build_message("主界面、剧情、单词书与战斗学习闭环现已开放。\n\n本阶段使用通用“行动项”，不包含卡牌类型、构筑规则或付费入口。")
	modal_content.add_child(UIFactory.badge("内容版本 5.0.0", UIFactory.VIOLET))


func _build_profile() -> void:
	var row := UIFactory.hbox(22)
	var avatar := UIFactory.panel(Color("#6E63D944"), 28, Color("#A99FFF66"))
	avatar.custom_minimum_size = Vector2(130, 130)
	var glyph := UIFactory.label("旅", 54, UIFactory.MINT, &"bold")
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.add_child(glyph)
	row.add_child(avatar)
	var details := UIFactory.vbox(6)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(UIFactory.label("无名旅者", 32, UIFactory.INK, &"bold"))
	details.add_child(UIFactory.label("序章 · 声音的裂隙", 22, UIFactory.MUTED))
	details.add_child(UIFactory.badge("同步完成", UIFactory.MINT))
	row.add_child(details)
	modal_content.add_child(row)
	_build_message("已学习 18 个词汇 · 连续聆听 3 天\n下一次复习：今天")


func _build_status() -> void:
	_build_message("● 自动存档：正常\n● 语音服务：就绪\n● 内容资源：本地可用\n● 网络状态：离线模式可用")


func _build_confirm(title: String, body: String, action: StringName) -> void:
	modal_content.add_child(UIFactory.label(title, 30, UIFactory.INK, &"bold"))
	modal_content.add_child(UIFactory.label(body, 23, UIFactory.MUTED))
	var row := UIFactory.hbox(16)
	var cancel := UIFactory.button("继续战斗", UIFactory.VIOLET, true)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(close_modal)
	row.add_child(cancel)
	var confirm := UIFactory.button("确认返回", UIFactory.DANGER)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.pressed.connect(func() -> void:
		modal_action.emit(action)
		close_modal()
	)
	row.add_child(confirm)
	modal_content.add_child(row)


func _build_message(message: String) -> void:
	var text_node := UIFactory.label(message, 24, UIFactory.MUTED)
	text_node.custom_minimum_size = Vector2(0, 210)
	modal_content.add_child(text_node)


func _add_section_title(title: String) -> void:
	var text_node := UIFactory.label(title, 24, UIFactory.MINT, &"bold")
	modal_content.add_child(text_node)


func _add_slider_row(title: String, value: float) -> void:
	var row := UIFactory.hbox(18)
	var text_node := UIFactory.label(title, 22)
	text_node.custom_minimum_size.x = 150
	row.add_child(text_node)
	var slider := HSlider.new()
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 52
	row.add_child(slider)
	var amount := UIFactory.label(str(int(value)), 20, UIFactory.MUTED)
	amount.custom_minimum_size.x = 52
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(new_value: float) -> void: amount.text = str(int(new_value)))
	row.add_child(amount)
	modal_content.add_child(row)


func _on_mask_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close_modal()
