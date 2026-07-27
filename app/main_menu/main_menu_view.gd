extends Control
class_name MainMenuView

signal new_journey_requested
signal continue_requested
signal settings_requested
signal guide_requested
signal announcement_requested
signal help_requested
signal kana_preview_selected(index: int)
signal save_summary_opened

const BRAND_RECT := Rect2(70.0, 73.0, 780.0, 63.0)
const TITLE_RECT := Rect2(70.0, 153.0, 720.0, 180.0)
const ACTIONS_RECT := Rect2(70.0, 409.0, 400.0, 333.0)
const WORLD_PANEL_RECT := Rect2(1064.0, 253.0, 690.0, 540.0)
const RECENT_ECHO_RECT := Rect2(1224.0, 768.0, 550.0, 210.0)
const SYSTEM_ACTIONS_RECT := Rect2(1656.0, 4.0, 156.0, 75.0)

var current_view_model := MainMenuViewModel.new()
var new_game_button: V6Button
var continue_button: V6Button
var settings_button: V6Button
var guide_button: V6Button
var announcement_button: V6Button
var help_button: V6Button
var recent_echo_panel: PanelContainer
var recent_echo_chapter: Label
var recent_echo_detail: Label
var recent_echo_button: Button
var version_label: Label
var input_lock: Control
var system_tooltip: V6Tooltip
var kana_buttons: Array[V6Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_branding()
	_build_actions()
	_build_world_preview()
	_build_recent_echo()
	_build_system_actions()
	_build_version()
	_build_tooltip()
	_build_input_lock()
	apply_view_model(current_view_model)


func apply_view_model(view_model: MainMenuViewModel) -> void:
	current_view_model = view_model
	if new_game_button == null:
		return

	new_game_button.disabled = view_model.locked
	continue_button.disabled = (
		view_model.locked or not view_model.has_valid_save
	)
	settings_button.disabled = view_model.locked
	guide_button.disabled = view_model.locked
	announcement_button.disabled = view_model.locked
	help_button.disabled = view_model.locked
	continue_button.tooltip_text = (
		"读取最近存档"
		if view_model.has_valid_save
		else "尚无可继续的存档"
	)
	_style_continue_button(view_model.has_valid_save)

	recent_echo_panel.visible = view_model.has_valid_save
	if view_model.has_valid_save:
		recent_echo_chapter.text = str(
			view_model.recent_echo.get("chapter", "序章 · 失落的声音")
		)
		recent_echo_detail.text = "进度 %d%%  ·  已学习 %d 词  ·  %s" % [
			int(view_model.recent_echo.get("progress", 0)),
			int(view_model.recent_echo.get("learned", 0)),
			str(view_model.recent_echo.get("updated_at", "刚刚")),
		]

	for index: int in range(kana_buttons.size()):
		kana_buttons[index].button_pressed = (
			index == view_model.selected_kana_index
		)

	version_label.text = view_model.version_text
	input_lock.visible = view_model.locked
	_configure_action_focus()


func _build_branding() -> void:
	var brand_panel := PanelContainer.new()
	brand_panel.name = "BrandPanel"
	brand_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_CYAN, 0.14),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.72),
			1,
			DesignTokens.SPACE_S
		)
	)
	UIFactory.place(brand_panel, BRAND_RECT.position, BRAND_RECT.size)
	add_child(brand_panel)

	var brand_label := _label(
		str(current_view_model.branding.get("badge", "")),
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	brand_label.name = "BrandLabel"
	brand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_panel.add_child(brand_label)

	var title_area := VBoxContainer.new()
	title_area.name = "TitleArea"
	title_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_area.add_theme_constant_override(&"separation", DesignTokens.SPACE_XS)
	UIFactory.place(title_area, TITLE_RECT.position, TITLE_RECT.size)
	add_child(title_area)

	var title := _label(
		str(current_view_model.branding.get("title", "")),
		DesignTokens.FONT_DISPLAY,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	title.name = "GameTitleLabel"
	title_area.add_child(title)

	var subtitle := _label(
		str(current_view_model.branding.get("subtitle", "")),
		DesignTokens.FONT_BODY,
		DesignTokens.ACCENT_GOLD,
		true
	)
	subtitle.name = "GameSubtitleLabel"
	title_area.add_child(subtitle)

	var promise := _label(
		str(current_view_model.branding.get("promise", "")),
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY,
		true
	)
	promise.name = "BrandPromiseLabel"
	title_area.add_child(promise)


func _build_actions() -> void:
	var actions := VBoxContainer.new()
	actions.name = "MenuButtonContainer"
	actions.add_theme_constant_override(&"separation", 15)
	UIFactory.place(actions, ACTIONS_RECT.position, ACTIONS_RECT.size)
	add_child(actions)

	new_game_button = _action_button(
		"NewGameButton",
		"开启新旅途",
		V6Button.VisualStyle.PRIMARY
	)
	new_game_button.pressed.connect(
		func() -> void: new_journey_requested.emit()
	)
	actions.add_child(new_game_button)
	_set_main_action_height(new_game_button)

	continue_button = _action_button(
		"ContinueGameButton",
		"继续聆听",
		V6Button.VisualStyle.SECONDARY
	)
	continue_button.pressed.connect(
		func() -> void: continue_requested.emit()
	)
	actions.add_child(continue_button)
	_set_main_action_height(continue_button)

	settings_button = _action_button(
		"SettingsButton",
		"声音与设置",
		V6Button.VisualStyle.SECONDARY
	)
	settings_button.pressed.connect(
		func() -> void: settings_requested.emit()
	)
	actions.add_child(settings_button)
	_set_main_action_height(settings_button)

	guide_button = _action_button(
		"HelpButton",
		"旅者指南",
		V6Button.VisualStyle.SECONDARY
	)
	guide_button.pressed.connect(
		func() -> void: guide_requested.emit()
	)
	actions.add_child(guide_button)
	_set_main_action_height(guide_button)


func _build_world_preview() -> void:
	var world_panel := PanelContainer.new()
	world_panel.name = "WorldPreviewPanel"
	world_panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_PRIMARY, 0.94),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_PURPLE, 0.72),
			1,
			0
		)
	)
	_place_top_right(
		world_panel,
		WORLD_PANEL_RECT.position.y,
		WORLD_PANEL_RECT.size,
		70.0
	)
	add_child(world_panel)

	var content := Control.new()
	content.name = "WorldPreviewContent"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_panel.add_child(content)

	var kana_row := HBoxContainer.new()
	kana_row.name = "KanaPreviewRow"
	kana_row.add_theme_constant_override(&"separation", 20)
	UIFactory.place(
		kana_row,
		Vector2(73.0, 19.0),
		Vector2(545.0, 112.0)
	)
	content.add_child(kana_row)

	var kana_group := ButtonGroup.new()
	var rows_value: Variant = current_view_model.theme_preview.get(
		"kana_rows",
		[]
	)
	var kana_rows: Array = rows_value if rows_value is Array else []
	for index: int in range(kana_rows.size()):
		var kana_button := V6Button.new()
		kana_button.name = "KanaPreviewButton_%d" % index
		kana_button.text = str(kana_rows[index])
		kana_button.visual_style = V6Button.VisualStyle.SECONDARY
		kana_button.toggle_mode = true
		kana_button.button_group = kana_group
		kana_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kana_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		kana_button.pressed.connect(_on_kana_pressed.bind(index))
		kana_row.add_child(kana_button)
		kana_button.add_theme_font_size_override(
			&"font_size",
			DesignTokens.FONT_H1
		)
		kana_buttons.append(kana_button)

	var preview_stack := VBoxContainer.new()
	preview_stack.name = "ThemePreviewContent"
	preview_stack.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_S
	)
	UIFactory.place(
		preview_stack,
		Vector2(118.0, 149.0),
		Vector2(540.0, 225.0)
	)
	content.add_child(preview_stack)

	var preview_title := _label(
		str(current_view_model.theme_preview.get("title", "")),
		DesignTokens.FONT_H3,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	preview_title.name = "ThemePreviewTitle"
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.custom_minimum_size.y = DesignTokens.SPACE_XL
	preview_stack.add_child(preview_title)

	var preview_description := _label(
		str(current_view_model.theme_preview.get("description", "")),
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY,
		true
	)
	preview_description.name = "ThemePreviewDescription"
	preview_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_description.custom_minimum_size.y = (
		DesignTokens.SPACE_L + DesignTokens.SPACE_XS
	)
	preview_stack.add_child(preview_description)

	var waveform := HBoxContainer.new()
	waveform.name = "ThemeWaveform"
	waveform.alignment = BoxContainer.ALIGNMENT_CENTER
	waveform.add_theme_constant_override(&"separation", DesignTokens.SPACE_XS)
	waveform.custom_minimum_size.y = 105.0
	preview_stack.add_child(waveform)
	for bar_height: int in [34, 58, 86, 52, 104, 74, 42, 88, 56, 30]:
		var bar := ColorRect.new()
		bar.name = "WaveBar_%d" % waveform.get_child_count()
		bar.color = Color(DesignTokens.ACCENT_CYAN, 0.82)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size = Vector2(14.0, float(bar_height))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		waveform.add_child(bar)


func _build_recent_echo() -> void:
	recent_echo_panel = PanelContainer.new()
	recent_echo_panel.name = "SaveSummaryCard"
	recent_echo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recent_echo_panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.97),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.55),
			1,
			DesignTokens.SPACE_M
		)
	)
	_place_top_right(
		recent_echo_panel,
		RECENT_ECHO_RECT.position.y,
		RECENT_ECHO_RECT.size,
		50.0
	)
	add_child(recent_echo_panel)

	var content := Control.new()
	content.name = "RecentEchoLayout"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recent_echo_panel.add_child(content)

	var stack := VBoxContainer.new()
	stack.name = "RecentEchoContent"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override(&"separation", DesignTokens.SPACE_XS)
	content.add_child(stack)
	UIFactory.full_rect(stack)

	var eyebrow := _label(
		"最近的回声",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	eyebrow.name = "RecentEchoEyebrow"
	stack.add_child(eyebrow)

	recent_echo_chapter = _label(
		"",
		DesignTokens.FONT_H3,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	recent_echo_chapter.name = "RecentEchoChapter"
	stack.add_child(recent_echo_chapter)

	recent_echo_detail = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		true
	)
	recent_echo_detail.name = "RecentEchoDetail"
	stack.add_child(recent_echo_detail)

	recent_echo_button = Button.new()
	recent_echo_button.name = "SaveSummaryButton"
	recent_echo_button.focus_mode = Control.FOCUS_ALL
	recent_echo_button.custom_minimum_size = DesignTokens.TOUCH_MINIMUM
	recent_echo_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)
	recent_echo_button.tooltip_text = "查看最近回声详情"
	recent_echo_button.add_theme_stylebox_override(
		&"normal",
		DesignTokens.make_style_box(
			Color.TRANSPARENT,
			DesignTokens.RADIUS_MEDIUM
		)
	)
	recent_echo_button.add_theme_stylebox_override(
		&"hover",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_CYAN, 0.05),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.72),
			2
		)
	)
	recent_echo_button.add_theme_stylebox_override(
		&"pressed",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_CYAN, 0.12),
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.ACCENT_CYAN,
			2
		)
	)
	recent_echo_button.add_theme_stylebox_override(
		&"focus",
		DesignTokens.make_style_box(
			Color.TRANSPARENT,
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.FOCUS_OUTLINE,
			4
		)
	)
	recent_echo_button.pressed.connect(
		func() -> void: save_summary_opened.emit()
	)
	content.add_child(recent_echo_button)
	UIFactory.full_rect(recent_echo_button)


func _build_system_actions() -> void:
	var system_actions := HBoxContainer.new()
	system_actions.name = "SystemActions"
	system_actions.add_theme_constant_override(&"separation", 12)
	_place_top_right(
		system_actions,
		SYSTEM_ACTIONS_RECT.position.y,
		SYSTEM_ACTIONS_RECT.size,
		12.0
	)
	add_child(system_actions)

	announcement_button = _system_button("AnnouncementButton", "◇")
	announcement_button.pressed.connect(
		func() -> void: announcement_requested.emit()
	)
	system_actions.add_child(announcement_button)

	help_button = _system_button("QuickHelpButton", "?")
	help_button.pressed.connect(func() -> void: help_requested.emit())
	system_actions.add_child(help_button)

	announcement_button.focus_neighbor_left = (
		announcement_button.get_path_to(help_button)
	)
	announcement_button.focus_neighbor_right = (
		announcement_button.get_path_to(help_button)
	)
	help_button.focus_neighbor_left = help_button.get_path_to(
		announcement_button
	)
	help_button.focus_neighbor_right = help_button.get_path_to(
		announcement_button
	)


func _build_version() -> void:
	version_label = _label(
		current_view_model.version_text,
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	version_label.name = "MainMenuVersionLabel"
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIFactory.place(
		version_label,
		Vector2(0.0, 986.0),
		Vector2(720.0, 28.0)
	)
	add_child(version_label)


func _build_tooltip() -> void:
	system_tooltip = V6Tooltip.new()
	system_tooltip.name = "SystemTooltip"
	system_tooltip.z_index = 70
	system_tooltip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	system_tooltip.position = Vector2(-380.0, 88.0)
	system_tooltip.size = Vector2(360.0, 64.0)
	add_child(system_tooltip)
	system_tooltip.bind_to(announcement_button, "查看公告")
	system_tooltip.bind_to(help_button, "打开帮助")


func _build_input_lock() -> void:
	input_lock = Control.new()
	input_lock.name = "MainMenuInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	add_child(input_lock)
	UIFactory.full_rect(input_lock)


func _action_button(
	node_name: String,
	text_value: String,
	style: V6Button.VisualStyle
) -> V6Button:
	var button := V6Button.new()
	button.name = node_name
	button.text = text_value
	button.visual_style = style
	return button


func _system_button(node_name: String, glyph: String) -> V6Button:
	var button := V6Button.new()
	button.name = node_name
	button.text = glyph
	button.square = true
	button.visual_style = V6Button.VisualStyle.SECONDARY
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override(&"font_size", DesignTokens.FONT_BODY)
	return button


func _set_main_action_height(button: V6Button) -> void:
	button.custom_minimum_size.y = (
		DesignTokens.TOUCH_PRIMARY_RECOMMENDED.y
		+ DesignTokens.SPACE_XS
	)


func _style_continue_button(has_valid_save: bool) -> void:
	if not has_valid_save:
		continue_button.refresh_style()
		return
	var normal_fill := Color(DesignTokens.ACCENT_CYAN, 0.92)
	continue_button.add_theme_stylebox_override(
		&"normal",
		DesignTokens.make_style_box(
			normal_fill,
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.TEXT_PRIMARY, 0.18),
			1,
			DesignTokens.SPACE_S
		)
	)
	continue_button.add_theme_stylebox_override(
		&"hover",
		DesignTokens.make_style_box(
			normal_fill.lightened(0.1),
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.FOCUS_OUTLINE,
			2,
			DesignTokens.SPACE_S
		)
	)
	continue_button.add_theme_stylebox_override(
		&"pressed",
		DesignTokens.make_style_box(
			normal_fill.darkened(0.12),
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.TEXT_PRIMARY,
			2,
			DesignTokens.SPACE_S
		)
	)


func _configure_action_focus() -> void:
	var after_new := settings_button if continue_button.disabled else continue_button
	new_game_button.focus_neighbor_top = new_game_button.get_path_to(
		guide_button
	)
	new_game_button.focus_neighbor_bottom = new_game_button.get_path_to(
		after_new
	)
	continue_button.focus_neighbor_top = continue_button.get_path_to(
		new_game_button
	)
	continue_button.focus_neighbor_bottom = continue_button.get_path_to(
		settings_button
	)
	settings_button.focus_neighbor_top = settings_button.get_path_to(
		new_game_button if continue_button.disabled else continue_button
	)
	settings_button.focus_neighbor_bottom = settings_button.get_path_to(
		guide_button
	)
	guide_button.focus_neighbor_top = guide_button.get_path_to(settings_button)
	guide_button.focus_neighbor_bottom = guide_button.get_path_to(
		new_game_button
	)


func _place_top_right(
	control: Control,
	top: float,
	size_value: Vector2,
	right: float
) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	control.position = Vector2(-size_value.x - right, top)
	control.size = size_value


func _label(
	text_value: String,
	font_size: int,
	color: Color,
	bold: bool = false
) -> Label:
	var label := UIFactory.label(
		text_value,
		font_size,
		color,
		&"bold" if bold else &"normal"
	)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(
		&"font_outline_color",
		Color(DesignTokens.BACKGROUND_PRIMARY, 0.84)
	)
	label.add_theme_constant_override(&"outline_size", 2)
	return label


func _on_kana_pressed(index: int) -> void:
	kana_preview_selected.emit(index)
