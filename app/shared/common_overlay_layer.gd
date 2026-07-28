extends CanvasLayer
class_name CommonOverlayLayer

signal modal_closed
signal modal_action(action: StringName)
signal modal_outside_pressed
signal toast_dismissed(toast_id: int)
signal transition_finished
signal global_lock_changed(locked: bool)
signal location_entry_requested(payload: Dictionary)

var modal_root: Control
var modal_panel: PanelContainer
var modal_title: Label
var modal_content: VBoxContainer
var toast_root: VBoxContainer
var transition_rect: ColorRect
var global_input_lock: Control
var character_archive_controller: CharacterArchiveController
var character_archive_view: CharacterArchiveView
var item_archive_controller: ItemArchiveController
var item_archive_view: ItemArchiveView
var location_map_controller: LocationMapController
var location_map_view: LocationMapView

var _controller: OverlayController
var _focus_restore: WeakRef
var _toast_cards: Dictionary = {}
var _legacy_lock_token: int = 0
var _modal_tween: Tween
var _transition_tween: Tween
var _transition_active: bool = false


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_controller = OverlayController.new()
	_controller.modal_state_changed.connect(_on_modal_state_changed)
	_controller.toast_pushed.connect(_on_toast_pushed)
	_controller.toast_dismissed.connect(_on_toast_dismissed)
	_controller.global_lock_changed.connect(_on_global_lock_changed)
	_build_overlay()


func _input(_event: InputEvent) -> void:
	if is_global_locked() or _transition_active:
		get_viewport().set_input_as_handled()


func _build_overlay() -> void:
	var root := Control.new()
	root.name = "OverlayRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	UIFactory.full_rect(root)

	modal_root = Control.new()
	modal_root.name = "ModalRoot"
	modal_root.visible = false
	root.add_child(modal_root)
	UIFactory.full_rect(modal_root)

	var mask := ColorRect.new()
	mask.name = "ModalMask"
	mask.color = Color(DesignTokens.BACKGROUND_PRIMARY, 0.82)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	mask.gui_input.connect(_on_mask_input)
	modal_root.add_child(mask)
	UIFactory.full_rect(mask)

	var panel := V6Panel.new()
	panel.name = "ModalContainer"
	panel.surface = V6Panel.Surface.RAISED
	panel.emphasized = true
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-400.0, -320.0)
	panel.size = Vector2(800.0, 640.0)
	panel.pivot_offset = panel.size * 0.5
	modal_panel = panel
	modal_root.add_child(modal_panel)

	var outer := UIFactory.vbox(DesignTokens.SPACE_S)
	modal_panel.add_child(outer)

	var title_row := UIFactory.hbox(DesignTokens.SPACE_S)
	title_row.name = "ModalTitleBar"
	outer.add_child(title_row)
	modal_title = UIFactory.label(
		"系统面板",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		&"bold"
	)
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
	modal_content = UIFactory.vbox(DesignTokens.SPACE_S)
	modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(modal_content)

	toast_root = UIFactory.vbox(DesignTokens.SPACE_S)
	toast_root.name = "ToastRoot"
	toast_root.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast_root.position = Vector2(-510.0, 118.0)
	toast_root.size = Vector2(414.0, 360.0)
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_root)

	transition_rect = ColorRect.new()
	transition_rect.name = "TransitionRoot"
	transition_rect.color = Color(DesignTokens.BACKGROUND_PRIMARY, 0.0)
	transition_rect.visible = false
	transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(transition_rect)
	UIFactory.full_rect(transition_rect)

	global_input_lock = Control.new()
	global_input_lock.name = "GlobalInputLock"
	global_input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	global_input_lock.visible = false
	root.add_child(global_input_lock)
	UIFactory.full_rect(global_input_lock)


func is_modal_open() -> bool:
	return _controller != null and _controller.modal_depth() > 0


func modal_depth() -> int:
	return _controller.modal_depth() if _controller != null else 0


func active_modal_kind() -> StringName:
	if _controller == null:
		return &""
	return StringName(_controller.active_modal().get("kind", &""))


func show_modal(kind: StringName, payload: Dictionary = {}) -> void:
	if _controller.modal_depth() == 0:
		var focus_owner := get_viewport().gui_get_focus_owner()
		_focus_restore = weakref(focus_owner) if focus_owner != null else null
	_controller.push_modal(kind, payload)


func close_modal() -> void:
	if not is_modal_open():
		return
	var closing_last := _controller.modal_depth() == 1
	_controller.pop_modal()
	modal_closed.emit()
	if closing_last:
		call_deferred("_restore_background_focus")


func close_all_modals() -> void:
	if not is_modal_open():
		return
	_controller.clear_modals()
	modal_closed.emit()
	call_deferred("_restore_background_focus")


func show_toast(
	message: String,
	tone: StringName = &"info",
	duration_seconds: float = 2.8
) -> int:
	return _controller.push_toast(message, tone, duration_seconds)


func dismiss_toast(toast_id: int) -> bool:
	return _controller.dismiss_toast(toast_id)


func toast_count() -> int:
	return _controller.toast_count() if _controller != null else 0


func toast_entries() -> Array[Dictionary]:
	return _controller.toast_entries() if _controller != null else []


func fade_to(alpha: float) -> void:
	var target_alpha := clampf(alpha, 0.0, 1.0)
	if _transition_tween != null and _transition_tween.is_running():
		_transition_tween.kill()

	if not transition_rect.visible and target_alpha <= 0.001:
		transition_rect.color.a = 1.0
	transition_rect.visible = true
	_transition_active = true

	var tween := create_tween()
	_transition_tween = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(
		transition_rect,
		"color:a",
		target_alpha,
		DesignTokens.MOTION_SCENE_TRANSITION
	)
	await tween.finished
	if _transition_tween != tween:
		return
	if target_alpha <= 0.001:
		transition_rect.visible = false
		_transition_active = false
	transition_finished.emit()


func is_transition_active() -> bool:
	return _transition_active


func acquire_global_lock(reason: StringName = &"operation") -> int:
	return _controller.acquire_global_lock(reason)


func release_global_lock(token: int) -> bool:
	return _controller.release_global_lock(token)


func set_global_lock(locked: bool) -> void:
	if locked and _legacy_lock_token == 0:
		_legacy_lock_token = acquire_global_lock(&"legacy")
	elif not locked and _legacy_lock_token != 0:
		var token := _legacy_lock_token
		_legacy_lock_token = 0
		release_global_lock(token)


func is_global_locked() -> bool:
	return _controller != null and _controller.is_global_locked()


func global_lock_count() -> int:
	return _controller.active_lock_count() if _controller != null else 0


func _on_modal_state_changed(stack: Array) -> void:
	if stack.is_empty():
		modal_root.visible = false
		_clear_modal_content()
		return
	var entry: Dictionary = stack.back()
	_render_modal(entry)


func _render_modal(entry: Dictionary) -> void:
	_clear_modal_content()
	var kind := StringName(entry.get("kind", &"message"))
	var payload: Dictionary = entry.get("payload", {})
	modal_title.text = _title_for(kind, payload)
	match kind:
		&"settings":
			_build_settings()
		&"help":
			_build_help(payload)
		&"announcement":
			_build_announcement()
		&"profile":
			_build_profile()
		&"character_archive":
			_build_character_archive(payload)
		&"item_archive":
			_build_item_archive(payload)
		&"location_map":
			_build_location_map(payload)
		&"status":
			_build_status()
		&"confirm_abandon":
			_build_confirm(
				"要放弃本次战斗吗？",
				"进度会返回剧情安全节点。",
				&"abandon"
			)
		&"error":
			_build_error(payload)
		_:
			_build_message(str(payload.get("body", "声音仍在远方回响。")))

	modal_root.visible = true
	if _modal_tween != null and _modal_tween.is_running():
		_modal_tween.kill()
	modal_panel.modulate.a = 0.0
	modal_panel.scale = Vector2(0.96, 0.96)
	_modal_tween = create_tween()
	_modal_tween.set_parallel(true)
	_modal_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_modal_tween.tween_property(
		modal_panel,
		"modulate:a",
		1.0,
		DesignTokens.MOTION_BUTTON
	)
	_modal_tween.tween_property(
		modal_panel,
		"scale",
		Vector2.ONE,
		DesignTokens.MOTION_PANEL
	)
	call_deferred("_configure_focus_trap")
	call_deferred("_focus_modal_default")


func _clear_modal_content() -> void:
	if modal_content == null:
		return
	character_archive_controller = null
	character_archive_view = null
	item_archive_controller = null
	item_archive_view = null
	location_map_controller = null
	location_map_view = null
	for child: Node in modal_content.get_children():
		modal_content.remove_child(child)
		child.queue_free()


func _configure_focus_trap() -> void:
	if not is_modal_open():
		return
	var focusable := InputFocusPolicy.link_focus_cycle(modal_panel)
	if focusable.is_empty():
		return


func _focus_modal_default() -> void:
	if not is_modal_open():
		return
	var close_button := modal_panel.find_child("ModalCloseButton", true, false) as Button
	if InputFocusPolicy.is_focus_candidate(close_button):
		close_button.grab_focus()


func _restore_background_focus() -> void:
	if _focus_restore == null:
		return
	var target := _focus_restore.get_ref() as Control
	_focus_restore = null
	if (
		InputFocusPolicy.is_focus_candidate(target)
	):
		target.grab_focus()


func _on_toast_pushed(entry: Dictionary) -> void:
	var toast_id := int(entry.get("id", -1))
	var tone := StringName(entry.get("tone", &"info"))
	var tone_color := _toast_color(tone)
	var card := V6Button.new()
	card.name = "Toast_%d" % toast_id
	card.text = "%s  %s" % [_toast_symbol(tone), str(entry.get("message", ""))]
	card.visual_style = V6Button.VisualStyle.SECONDARY
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.custom_minimum_size.y = 78.0
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.set_meta(&"toast_id", toast_id)
	card.set_meta(&"toast_tone", tone)
	card.pressed.connect(dismiss_toast.bind(toast_id))
	toast_root.add_child(card)
	card.custom_minimum_size = Vector2(DesignTokens.TOUCH_MINIMUM.x, 78.0)

	card.add_theme_stylebox_override(
		&"normal",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_PRIMARY, 0.97),
			DesignTokens.RADIUS_MEDIUM,
			Color(tone_color, 0.72),
			2,
			DesignTokens.SPACE_S
		)
	)
	card.add_theme_stylebox_override(
		&"hover",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.99),
			DesignTokens.RADIUS_MEDIUM,
			tone_color,
			2,
			DesignTokens.SPACE_S
		)
	)
	_toast_cards[toast_id] = card
	card.modulate.a = 0.0
	var enter := create_tween()
	enter.tween_property(
		card,
		"modulate:a",
		1.0,
		DesignTokens.MOTION_BUTTON
	)
	_expire_toast(toast_id, float(entry.get("duration", 2.8)))


func _expire_toast(toast_id: int, duration_seconds: float) -> void:
	await get_tree().create_timer(duration_seconds).timeout
	if _controller != null:
		_controller.dismiss_toast(toast_id)


func _on_toast_dismissed(toast_id: int) -> void:
	var card := _toast_cards.get(toast_id) as Control
	_toast_cards.erase(toast_id)
	if card != null and is_instance_valid(card):
		if card.get_parent() != null:
			card.get_parent().remove_child(card)
		card.queue_free()
	toast_dismissed.emit(toast_id)


func _on_global_lock_changed(locked: bool) -> void:
	global_input_lock.visible = locked
	global_lock_changed.emit(locked)


func _toast_color(tone: StringName) -> Color:
	match tone:
		&"success":
			return DesignTokens.SUCCESS
		&"warning":
			return DesignTokens.WARNING
		&"error":
			return DesignTokens.DANGER
		_:
			return DesignTokens.ACCENT_CYAN


func _toast_symbol(tone: StringName) -> String:
	match tone:
		&"success":
			return "✓"
		&"warning":
			return "△"
		&"error":
			return "!"
		_:
			return "i"


func _title_for(kind: StringName, payload: Dictionary) -> String:
	if payload.has("title"):
		return str(payload.get("title", "提示"))
	match kind:
		&"settings":
			return "声音与阅读设置"
		&"help":
			return "旅者指南"
		&"announcement":
			return "世界回声"
		&"profile":
			return "旅者档案"
		&"character_archive":
			return "角色档案"
		&"item_archive":
			return "众声录 · 关键物品"
		&"location_map":
			return "地点与章节地图"
		&"status":
			return "系统状态"
		&"confirm_abandon":
			return "返回安全节点"
		&"error":
			return "声音暂时中断"
		_:
			return "提示"


func _build_settings() -> void:
	_add_section_title("声音")
	_add_slider_row("主音量", 78.0)
	_add_slider_row("语音音量", 92.0)
	_add_section_title("阅读")
	_add_slider_row("文字速度", 64.0)
	var toggle := CheckButton.new()
	toggle.text = "日语目标词始终高亮"
	toggle.button_pressed = true
	toggle.custom_minimum_size.y = DesignTokens.TOUCH_MINIMUM.y
	toggle.add_theme_font_size_override(&"font_size", DesignTokens.FONT_SMALL)
	modal_content.add_child(toggle)
	var save_button := UIFactory.button("保存设置", DesignTokens.ACCENT_CYAN)
	save_button.pressed.connect(func() -> void:
		show_toast("设置已保存", &"success")
		close_modal()
	)
	modal_content.add_child(save_button)


func _build_help(payload: Dictionary = {}) -> void:
	var default_body := (
		"鼠标 / 触摸：选择与确认\n"
		+ "方向键 / 手柄：移动焦点\n"
		+ "返回操作：关闭最上层界面\n\n"
		+ "战斗中先选择行动项，再确认并回应声音题目。"
		+ "慢速播放是一种学习辅助，不会产生负面评价。"
	)
	_build_message(str(payload.get("body", default_body)))


func _build_announcement() -> void:
	_add_section_title("V6.0 · 框架回声")
	_build_message(
		"主界面、剧情、单词书与战斗学习闭环现已开放。\n\n"
		+ "本阶段使用通用“行动项”，不包含越界系统或付费入口。"
	)
	modal_content.add_child(
		UIFactory.badge(
			"内容版本 %s" % AppVersionInfo.content_version(),
			DesignTokens.ACCENT_PURPLE
		)
	)


func _build_profile() -> void:
	var row := UIFactory.hbox(DesignTokens.FONT_SMALL)
	var avatar := UIFactory.panel(
		Color(DesignTokens.ACCENT_PURPLE, 0.27),
		DesignTokens.RADIUS_LARGE,
		Color(DesignTokens.ACCENT_PURPLE, 0.52)
	)
	avatar.custom_minimum_size = DesignTokens.TOUCH_MINIMUM * 2.0
	var glyph := UIFactory.label(
		"旅",
		DesignTokens.FONT_H1,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.add_child(glyph)
	row.add_child(avatar)
	var details := UIFactory.vbox(DesignTokens.SPACE_XS)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(
		UIFactory.label(
			"无名旅者",
			DesignTokens.FONT_H3,
			DesignTokens.TEXT_PRIMARY,
			&"bold"
		)
	)
	details.add_child(
		UIFactory.label(
			"序章 · 声音的裂隙",
			DesignTokens.FONT_SMALL,
			DesignTokens.TEXT_SECONDARY
		)
	)
	details.add_child(UIFactory.badge("✓ 同步完成", DesignTokens.SUCCESS))
	row.add_child(details)
	modal_content.add_child(row)
	_build_message("已学习 18 个词汇 · 连续聆听 3 天\n下一次复习：今天")


func _build_character_archive(payload: Dictionary) -> void:
	character_archive_view = CharacterArchiveView.new()
	character_archive_view.name = "CharacterArchiveView"
	character_archive_controller = CharacterArchiveController.new(
		payload
	)
	character_archive_controller.view_model_changed.connect(
		character_archive_view.apply_view_model
	)
	character_archive_view.profile_selected.connect(
		character_archive_controller.select_profile
	)
	character_archive_view.retry_requested.connect(
		character_archive_controller.retry_load
	)
	modal_content.add_child(character_archive_view)
	character_archive_view.apply_view_model(
		character_archive_controller.current_view_model
	)


func _build_item_archive(payload: Dictionary) -> void:
	item_archive_view = ItemArchiveView.new()
	item_archive_view.name = "ItemArchiveView"
	item_archive_controller = ItemArchiveController.new(payload)
	item_archive_controller.view_model_changed.connect(
		item_archive_view.apply_view_model
	)
	item_archive_view.item_selected.connect(
		item_archive_controller.select_item
	)
	item_archive_view.retry_requested.connect(
		item_archive_controller.retry_load
	)
	modal_content.add_child(item_archive_view)
	item_archive_view.apply_view_model(
		item_archive_controller.current_view_model
	)


func _build_location_map(payload: Dictionary) -> void:
	location_map_view = LocationMapView.new()
	location_map_view.name = "LocationMapView"
	location_map_controller = LocationMapController.new(payload)
	location_map_controller.view_model_changed.connect(
		location_map_view.apply_view_model
	)
	location_map_controller.chapter_entry_requested.connect(
		_on_location_entry_requested
	)
	location_map_view.location_selected.connect(
		location_map_controller.select_location
	)
	location_map_view.chapter_entry_requested.connect(
		location_map_controller.request_chapter_entry
	)
	location_map_view.retry_requested.connect(
		location_map_controller.retry_load
	)
	modal_content.add_child(location_map_view)
	location_map_view.apply_view_model(
		location_map_controller.current_view_model
	)


func _on_location_entry_requested(payload: Dictionary) -> void:
	location_entry_requested.emit(payload.duplicate(true))
	close_modal()


func _build_status() -> void:
	_build_message(
		"✓ 自动存档：正常\n"
		+ "✓ 语音服务：就绪\n"
		+ "✓ 内容资源：本地可用\n"
		+ "◇ 网络状态：离线模式可用"
	)


func _build_confirm(title: String, body: String, action: StringName) -> void:
	modal_content.add_child(
		UIFactory.label(
			title,
			DesignTokens.FONT_H3,
			DesignTokens.TEXT_PRIMARY,
			&"bold"
		)
	)
	modal_content.add_child(
		UIFactory.label(body, DesignTokens.FONT_SMALL, DesignTokens.TEXT_SECONDARY)
	)
	var row := UIFactory.hbox(DesignTokens.SPACE_S)
	var cancel := UIFactory.button("继续战斗", DesignTokens.ACCENT_PURPLE, true)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(close_modal)
	row.add_child(cancel)
	var confirm := UIFactory.button("确认返回", DesignTokens.DANGER)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.pressed.connect(func() -> void:
		modal_action.emit(action)
		close_modal()
	)
	row.add_child(confirm)
	modal_content.add_child(row)


func _build_error(payload: Dictionary) -> void:
	var state_panel := V6StatePanel.new()
	state_panel.name = "ModalErrorState"
	state_panel.view_state = V6StatePanel.ViewState.ERROR
	state_panel.set_state(
		V6StatePanel.ViewState.ERROR,
		str(payload.get("body", "连接未完成，请重新尝试。"))
	)
	var action := StringName(payload.get("action", &"retry"))
	state_panel.retry_requested.connect(func() -> void:
		modal_action.emit(action)
		close_modal()
	)
	modal_content.add_child(state_panel)


func _build_message(message: String) -> void:
	var text_node := UIFactory.label(
		message,
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	text_node.custom_minimum_size = Vector2(0.0, 210.0)
	modal_content.add_child(text_node)


func _add_section_title(title: String) -> void:
	var text_node := UIFactory.label(
		title,
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	modal_content.add_child(text_node)


func _add_slider_row(title: String, value: float) -> void:
	var row := UIFactory.hbox(DesignTokens.SPACE_S)
	var text_node := UIFactory.label(
		title,
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_PRIMARY
	)
	text_node.custom_minimum_size.x = 150.0
	row.add_child(text_node)
	var slider := HSlider.new()
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = DesignTokens.TOUCH_MINIMUM.y
	row.add_child(slider)
	var amount := UIFactory.label(
		str(int(value)),
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	amount.custom_minimum_size.x = DesignTokens.TOUCH_MINIMUM.x
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(
		func(new_value: float) -> void:
			amount.text = str(int(new_value))
	)
	row.add_child(amount)
	modal_content.add_child(row)


func _on_mask_input(event: InputEvent) -> void:
	var pressed_outside: bool = (
		(event is InputEventMouseButton and event.pressed)
		or (event is InputEventScreenTouch and event.pressed)
	)
	if pressed_outside:
		modal_outside_pressed.emit()
		close_modal()
