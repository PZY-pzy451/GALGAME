extends Control
class_name ChapterSelectView

signal back_requested
signal help_requested
signal chapter_selected(index: int)
signal enter_chapter_requested

const TOP_RECT := Rect2(-48.0, -32.0, 1920.0, 96.0)
const LIST_RECT := Rect2(0.0, 94.0, 520.0, 858.0)
const PREVIEW_RECT := Rect2(558.0, 94.0, 1266.0, 548.0)
const INFO_RECT := Rect2(558.0, 664.0, 1266.0, 288.0)

var current_view_model := ChapterSelectViewModel.new()
var back_button: V6Button
var help_button: V6Button
var arrived_badge_label: Label
var heading_label: Label
var chapter_list: ScrollContainer
var chapter_list_stack: VBoxContainer
var chapter_buttons: Array[V6Button] = []
var preview_region_label: Label
var preview_glyphs_label: Label
var chapter_title_label: Label
var chapter_description_label: Label
var chapter_objective_label: Label
var chapter_scope_label: Label
var chapter_progress: ProgressBar
var chapter_progress_label: Label
var reward_label: Label
var lock_reason_label: Label
var enter_button: V6Button
var input_lock: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_navigation()
	_build_chapter_list()
	_build_preview()
	_build_info()
	_build_input_lock()
	_rebuild_chapter_buttons()
	apply_view_model(current_view_model)


func apply_view_model(
	view_model: ChapterSelectViewModel
) -> void:
	current_view_model = view_model
	if enter_button == null:
		return
	if chapter_buttons.size() != view_model.chapters.size():
		_rebuild_chapter_buttons()
	for index: int in range(chapter_buttons.size()):
		var chapter: Dictionary = view_model.chapters[index]
		var unlocked := bool(chapter.get("unlocked", false))
		var status := StringName(chapter.get("status", &"locked"))
		var status_icon := (
			"↺"
			if status == &"replay"
			else "◇"
			if status == &"framework"
			else ("●" if unlocked else "◆")
		)
		chapter_buttons[index].text = "%s  %s\n%s  %s" % [
			str(chapter.get("index_label", "%02d" % index)),
			str(chapter.get("title", "未命名章节")),
			status_icon,
			str(chapter.get("status_text", "未知")),
		]
		chapter_buttons[index].button_pressed = (
			index == view_model.selected_index
		)
		chapter_buttons[index].disabled = view_model.locked

	var selected := view_model.selected_chapter
	arrived_badge_label.text = "%d / %d 已建档" % [
		view_model.chapters.size(),
		view_model.chapters.size(),
	]
	if view_model.replay_mode:
		arrived_badge_label.text = "%d / %d 可回看" % [
			view_model.chapters.size(),
			view_model.chapters.size(),
		]
	heading_label.text = (
		"章节回看" if view_model.replay_mode else "主线章节"
	)
	preview_region_label.text = str(
		selected.get("region", "UNKNOWN REGION")
	)
	preview_glyphs_label.text = str(
		selected.get("glyphs", "音")
	)
	chapter_title_label.text = str(
		selected.get("title", "未命名章节")
	)
	chapter_description_label.text = str(
		selected.get("description", "")
	)
	chapter_objective_label.text = "本章目标 · %s" % str(
		selected.get("objective", "")
	)
	chapter_scope_label.text = "内容范围 · %s" % str(
		selected.get("scope", "")
	)
	var progress_value := clampf(
		float(selected.get("progress", 0.0)),
		0.0,
		100.0
	)
	chapter_progress.value = progress_value
	chapter_progress_label.text = "完成度 %d%%" % int(
		round(progress_value)
	)
	reward_label.text = "奖励摘要 · %s" % str(
		selected.get("reward", "旅途回声")
	)
	var unlocked := bool(selected.get("unlocked", false))
	lock_reason_label.visible = not unlocked
	lock_reason_label.text = "◆ 解锁条件 · %s" % str(
		selected.get("lock_reason", "继续当前主线后开放。")
	)
	enter_button.disabled = view_model.locked or not unlocked
	enter_button.text = (
		(
			"回看本章  →"
			if view_model.replay_mode
			else "预览章节框架  →"
			if StringName(selected.get("status", &""))
			== &"framework"
			else "进入章节  →"
		)
		if unlocked
		else "尚未解锁"
	)
	back_button.disabled = view_model.locked
	help_button.disabled = view_model.locked
	input_lock.visible = view_model.locked
	_configure_focus()


func _build_top_navigation() -> void:
	var top := _panel(
		"TopNavigationBar",
		TOP_RECT,
		Color(DesignTokens.BACKGROUND_SECONDARY, 0.98),
		Color(DesignTokens.TEXT_PRIMARY, 0.14),
		0,
		DesignTokens.SPACE_S
	)
	add_child(top)
	var content := Control.new()
	content.name = "TopNavigationContent"
	top.add_child(content)
	UIFactory.place(content, Vector2.ZERO, TOP_RECT.size)
	back_button = V6Button.new()
	back_button.name = "BackButton"
	back_button.text = "←  返回"
	back_button.visual_style = V6Button.VisualStyle.SECONDARY
	back_button.pressed.connect(func() -> void: back_requested.emit())
	content.add_child(back_button)
	UIFactory.place(
		back_button,
		Vector2(16.0, 16.0),
		Vector2(176.0, 64.0)
	)
	heading_label = _label(
		"主线章节",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	heading_label.name = "ChapterHeading"
	heading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(heading_label)
	UIFactory.place(
		heading_label,
		Vector2(220.0, 16.0),
		Vector2(960.0, 64.0)
	)
	var badge := PanelContainer.new()
	badge.name = "ArrivalBadge"
	badge.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_CYAN, 0.14),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.50),
			1,
			DesignTokens.SPACE_S
		)
	)
	arrived_badge_label = _label(
		"0 / 0 已建档",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	badge.add_child(arrived_badge_label)
	content.add_child(badge)
	UIFactory.place(
		badge,
		Vector2(1370.0, 18.0),
		Vector2(230.0, 60.0)
	)
	help_button = V6Button.new()
	help_button.name = "ChapterHelpButton"
	help_button.text = "?  帮助"
	help_button.visual_style = V6Button.VisualStyle.SECONDARY
	help_button.pressed.connect(func() -> void: help_requested.emit())
	content.add_child(help_button)
	UIFactory.place(
		help_button,
		Vector2(1630.0, 16.0),
		Vector2(240.0, 64.0)
	)


func _build_chapter_list() -> void:
	var background := _panel(
		"ChapterListPanel",
		LIST_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.ACCENT_PURPLE, 0.34),
		DesignTokens.RADIUS_LARGE,
		DesignTokens.SPACE_XS
	)
	add_child(background)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chapter_list = ScrollContainer.new()
	chapter_list.name = "ChapterList"
	chapter_list.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	chapter_list.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	UIFactory.place(
		chapter_list,
		LIST_RECT.position,
		LIST_RECT.size
	)
	add_child(chapter_list)
	chapter_list_stack = VBoxContainer.new()
	chapter_list_stack.name = "ChapterListContent"
	chapter_list_stack.custom_minimum_size = Vector2(496.0, 1028.0)
	chapter_list_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chapter_list_stack.add_theme_constant_override(
		&"separation",
		12
	)
	chapter_list.add_child(chapter_list_stack)


func _build_preview() -> void:
	var preview := TextureRect.new()
	preview.name = "ChapterPreview"
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	UIFactory.place(
		preview,
		PREVIEW_RECT.position,
		PREVIEW_RECT.size
	)
	add_child(preview)
	var surface := PanelContainer.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.92),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_CYAN, 0.42),
			1,
			0
		)
	)
	preview.add_child(surface)
	UIFactory.full_rect(surface)
	var glow := ColorRect.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.color = Color(DesignTokens.ACCENT_CYAN, 0.08)
	glow.position = Vector2(46.0, 84.0)
	glow.size = Vector2(1174.0, 402.0)
	surface.add_child(glow)
	preview_region_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	preview_region_label.name = "PreviewRegionLabel"
	preview_region_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	UIFactory.place(
		preview_region_label,
		Vector2(410.0, 30.0),
		Vector2(446.0, 42.0)
	)
	surface.add_child(preview_region_label)
	preview_glyphs_label = _label(
		"",
		DesignTokens.FONT_H1,
		DesignTokens.ACCENT_CYAN,
		true
	)
	preview_glyphs_label.name = "PreviewGlyphsLabel"
	preview_glyphs_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	preview_glyphs_label.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)
	UIFactory.place(
		preview_glyphs_label,
		Vector2(170.0, 106.0),
		Vector2(926.0, 354.0)
	)
	surface.add_child(preview_glyphs_label)


func _build_info() -> void:
	var info := _panel(
		"ChapterInfoPanel",
		INFO_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.97),
		Color(DesignTokens.TEXT_PRIMARY, 0.14),
		DesignTokens.RADIUS_LARGE,
		0
	)
	add_child(info)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(content)
	chapter_title_label = _label(
		"",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	chapter_title_label.name = "ChapterTitleLabel"
	UIFactory.place(
		chapter_title_label,
		Vector2(32.0, 18.0),
		Vector2(770.0, 48.0)
	)
	content.add_child(chapter_title_label)
	chapter_description_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	chapter_description_label.name = "ChapterDescriptionLabel"
	UIFactory.place(
		chapter_description_label,
		Vector2(32.0, 66.0),
		Vector2(770.0, 58.0)
	)
	content.add_child(chapter_description_label)
	chapter_progress = UIFactory.progress(
		0.0,
		DesignTokens.ACCENT_PURPLE
	)
	chapter_progress.name = "ChapterProgressBar"
	UIFactory.place(
		chapter_progress,
		Vector2(32.0, 132.0),
		Vector2(650.0, 20.0)
	)
	content.add_child(chapter_progress)
	chapter_progress_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_PURPLE,
		true
	)
	UIFactory.place(
		chapter_progress_label,
		Vector2(694.0, 122.0),
		Vector2(130.0, 40.0)
	)
	content.add_child(chapter_progress_label)
	chapter_objective_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_GOLD,
		true
	)
	UIFactory.place(
		chapter_objective_label,
		Vector2(32.0, 160.0),
		Vector2(792.0, 34.0)
	)
	content.add_child(chapter_objective_label)
	chapter_scope_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	UIFactory.place(
		chapter_scope_label,
		Vector2(32.0, 194.0),
		Vector2(792.0, 34.0)
	)
	content.add_child(chapter_scope_label)
	lock_reason_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.WARNING,
		true
	)
	lock_reason_label.name = "ChapterLockReasonLabel"
	UIFactory.place(
		lock_reason_label,
		Vector2(32.0, 232.0),
		Vector2(792.0, 38.0)
	)
	content.add_child(lock_reason_label)
	reward_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_GOLD,
		true
	)
	reward_label.name = "ChapterRewardSummary"
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIFactory.place(
		reward_label,
		Vector2(844.0, 94.0),
		Vector2(356.0, 46.0)
	)
	content.add_child(reward_label)
	enter_button = V6Button.new()
	enter_button.name = "EnterChapterButton"
	enter_button.text = "进入章节  →"
	enter_button.pressed.connect(
		func() -> void: enter_chapter_requested.emit()
	)
	UIFactory.place(
		enter_button,
		Vector2(844.0, 162.0),
		Vector2(356.0, 78.0)
	)
	content.add_child(enter_button)


func _build_input_lock() -> void:
	input_lock = Control.new()
	input_lock.name = "ChapterInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	add_child(input_lock)
	UIFactory.full_rect(input_lock)


func _rebuild_chapter_buttons() -> void:
	if chapter_list_stack == null:
		return
	for child: Node in chapter_list_stack.get_children():
		child.queue_free()
	chapter_buttons.clear()
	chapter_list_stack.custom_minimum_size = Vector2(
		496.0,
		maxf(
			1028.0,
			float(current_view_model.chapters.size()) * 130.0
		)
	)
	for index: int in range(current_view_model.chapters.size()):
		var button := V6Button.new()
		button.name = "ChapterButton%d" % index
		button.text = "章节 %02d" % index
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(496.0, 118.0)
		button.pressed.connect(_on_chapter_pressed.bind(index))
		chapter_list_stack.add_child(button)
		# V6Button applies the base touch target during _ready(). Re-apply the
		# chapter-card height after tree entry so the list remains scrollable.
		button.custom_minimum_size = Vector2(496.0, 118.0)
		chapter_buttons.append(button)


func _configure_focus() -> void:
	if chapter_buttons.is_empty():
		return
	back_button.focus_neighbor_bottom = back_button.get_path_to(
		chapter_buttons[0]
	)
	for index: int in range(chapter_buttons.size()):
		var button := chapter_buttons[index]
		var previous := chapter_buttons[maxi(index - 1, 0)]
		var next := chapter_buttons[
			mini(index + 1, chapter_buttons.size() - 1)
		]
		button.focus_neighbor_top = button.get_path_to(previous)
		button.focus_neighbor_bottom = button.get_path_to(next)
		button.focus_neighbor_right = button.get_path_to(
			enter_button
		)
	enter_button.focus_neighbor_left = enter_button.get_path_to(
		chapter_buttons[current_view_model.selected_index]
	)


func focus_selected_chapter() -> void:
	if (
		not chapter_buttons.is_empty()
		and current_view_model.selected_index >= 0
		and current_view_model.selected_index
		< chapter_buttons.size()
	):
		chapter_buttons[current_view_model.selected_index].grab_focus()


func _panel(
	node_name: String,
	rect: Rect2,
	fill: Color,
	border: Color,
	radius: int,
	padding: int
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			fill,
			radius,
			border,
			1,
			padding
		)
	)
	UIFactory.place(panel, rect.position, rect.size)
	return panel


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
		Color(DesignTokens.BACKGROUND_PRIMARY, 0.88)
	)
	label.add_theme_constant_override(&"outline_size", 2)
	return label


func _on_chapter_pressed(index: int) -> void:
	chapter_selected.emit(index)
