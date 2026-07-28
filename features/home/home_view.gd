extends Control
class_name HomeView

signal profile_requested
signal announcement_requested
signal help_requested
signal settings_requested
signal return_title_requested
signal continue_story_requested
signal start_review_requested
signal vocabulary_requested
signal character_interaction_requested
signal status_detail_requested
signal home_tab_requested(tab: StringName)
signal save_retry_requested

const PLAYER_RECT := Rect2(-16.0, -8.0, 520.0, 96.0)
const TOP_ACTIONS_RECT := Rect2(1404.0, -8.0, 420.0, 72.0)
const STORY_RECT := Rect2(58.0, 146.0, 680.0, 590.0)
const REVIEW_RECT := Rect2(790.0, 146.0, 440.0, 276.0)
const VOCAB_RECT := Rect2(1276.0, 146.0, 440.0, 276.0)
const COMPANION_RECT := Rect2(790.0, 466.0, 926.0, 330.0)
const STATUS_RECT := Rect2(790.0, 818.0, 926.0, 76.0)
const SAVE_STATUS_RECT := Rect2(1462.0, 82.0, 320.0, 42.0)
const BOTTOM_NAV_RECT := Rect2(-48.0, 936.0, 1920.0, 112.0)

var current_view_model := HomeViewModel.new()

var player_panel: PanelContainer
var player_name_label: Label
var player_detail_label: Label
var profile_button: Button
var continue_story_button: V6Button
var story_title_label: Label
var story_next_label: Label
var story_progress: ProgressBar
var review_due_label: Label
var review_time_label: Label
var review_button: V6Button
var vocabulary_count_label: Label
var vocabulary_recent_label: Label
var vocabulary_button: V6Button
var companion_name_label: Label
var companion_line_label: Label
var companion_goal_label: Label
var companion_button: Button
var status_labels: Array[Label] = []
var status_button: Button
var save_status_label: Label
var save_retry_button: Button
var top_buttons: Array[V6Button] = []
var tab_buttons: Dictionary = {}
var input_lock: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_player_summary()
	_build_top_actions()
	_build_story_card()
	_build_review_card()
	_build_vocabulary_card()
	_build_companion()
	_build_status_bar()
	_build_save_status()
	_build_bottom_navigation()
	_build_input_lock()
	apply_view_model(current_view_model)


func apply_view_model(view_model: HomeViewModel) -> void:
	current_view_model = view_model
	if continue_story_button == null:
		return

	player_name_label.text = str(
		view_model.player.get("name", "旅者")
	)
	player_detail_label.text = "%s  ·  %s" % [
		str(view_model.player.get("chapter", "")),
		str(view_model.player.get("sync", "")),
	]
	story_title_label.text = str(
		view_model.story.get("title", "回声正在苏醒")
	)
	var progress_value := clampf(
		float(view_model.story.get("progress", 0.0)),
		0.0,
		100.0
	)
	story_progress.value = progress_value
	story_next_label.text = "完成度 %d%%\n下一节点 · %s" % [
		int(round(progress_value)),
		str(view_model.story.get("next_node", "风铃广场")),
	]
	review_due_label.text = str(
		view_model.review.get("due", 0)
	)
	review_time_label.text = "预计 %d 分钟 · 低压力回顾" % int(
		view_model.review.get("estimated_minutes", 0)
	)
	vocabulary_count_label.text = str(
		view_model.vocabulary.get("unlocked", 0)
	)
	var recent_value: Variant = view_model.vocabulary.get(
		"recent",
		[]
	)
	var recent: Array = (
		recent_value
		if recent_value is Array
		else []
	)
	vocabulary_recent_label.text = "最近 · %s" % "  ".join(
		PackedStringArray(recent)
	)
	companion_name_label.text = "%s · %s" % [
		str(view_model.companion.get("name", "希音")),
		str(view_model.companion.get("role", "声音精灵")),
	]
	companion_line_label.text = str(
		view_model.companion.get("line", "")
	)
	companion_goal_label.text = str(
		view_model.companion.get("next_goal", "")
	)
	_apply_system_status(view_model.system_status)
	_apply_save_status(view_model)
	_apply_lock(view_model.locked)
	_configure_focus()


func _build_player_summary() -> void:
	player_panel = _panel(
		"PlayerSummaryPanel",
		PLAYER_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.ACCENT_CYAN, 0.48),
		DesignTokens.RADIUS_MEDIUM,
		DesignTokens.SPACE_S
	)
	add_child(player_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_S
	)
	player_panel.add_child(row)

	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(64.0, 64.0)
	avatar.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_PURPLE, 0.24),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_PURPLE, 0.62),
			1,
			0
		)
	)
	var avatar_label := _label(
		"旅",
		DesignTokens.FONT_BODY,
		DesignTokens.ACCENT_CYAN,
		true
	)
	avatar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.add_child(avatar_label)
	row.add_child(avatar)

	var text_stack := VBoxContainer.new()
	text_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_stack.add_theme_constant_override(&"separation", 0)
	row.add_child(text_stack)
	player_name_label = _label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	player_name_label.name = "PlayerNameLabel"
	text_stack.add_child(player_name_label)
	player_detail_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	player_detail_label.name = "PlayerDetailLabel"
	text_stack.add_child(player_detail_label)
	profile_button = _focus_overlay(
		"ProfileButton",
		profile_requested
	)
	player_panel.add_child(profile_button)
	UIFactory.full_rect(profile_button)


func _build_top_actions() -> void:
	var row := HBoxContainer.new()
	row.name = "HomeTopActions"
	row.add_theme_constant_override(&"separation", 12)
	UIFactory.place(
		row,
		TOP_ACTIONS_RECT.position,
		TOP_ACTIONS_RECT.size
	)
	add_child(row)
	var definitions: Array[Dictionary] = [
		{"name": "AnnouncementButton", "text": "公告", "signal": announcement_requested},
		{"name": "HomeHelpButton", "text": "帮助", "signal": help_requested},
		{"name": "HomeSettingsButton", "text": "设置", "signal": settings_requested},
		{"name": "ReturnTitleButton", "text": "标题", "signal": return_title_requested},
	]
	for definition: Dictionary in definitions:
		var button := V6Button.new()
		button.name = str(definition.get("name", "HomeAction"))
		button.text = str(definition.get("text", "操作"))
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var target_signal: Signal = definition.get("signal")
		button.pressed.connect(func() -> void: target_signal.emit())
		row.add_child(button)
		top_buttons.append(button)


func _build_story_card() -> void:
	var card := _panel(
		"MainStoryCard",
		STORY_RECT,
		Color(DesignTokens.ACCENT_PURPLE, 0.18),
		Color(DesignTokens.ACCENT_PURPLE, 0.70),
		DesignTokens.RADIUS_LARGE,
		0
	)
	add_child(card)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	var badge := _badge(
		"MAIN STORY · 主线",
		DesignTokens.ACCENT_PURPLE
	)
	UIFactory.place(
		badge,
		Vector2(32.0, 30.0),
		Vector2(230.0, 42.0)
	)
	content.add_child(badge)
	story_title_label = _label(
		"",
		DesignTokens.FONT_H1,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	story_title_label.name = "StoryTitleLabel"
	UIFactory.place(
		story_title_label,
		Vector2(32.0, 88.0),
		Vector2(616.0, 126.0)
	)
	content.add_child(story_title_label)
	var promise := _label(
		"聆听风铃镇遗失的声音，让名字重新回到世界。",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	UIFactory.place(
		promise,
		Vector2(32.0, 224.0),
		Vector2(616.0, 82.0)
	)
	content.add_child(promise)
	story_next_label = _label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_CYAN,
		true
	)
	story_next_label.name = "StoryNextLabel"
	UIFactory.place(
		story_next_label,
		Vector2(32.0, 318.0),
		Vector2(616.0, 72.0)
	)
	content.add_child(story_next_label)
	story_progress = UIFactory.progress(
		0.0,
		DesignTokens.ACCENT_PURPLE
	)
	story_progress.name = "StoryProgressBar"
	story_progress.custom_minimum_size.y = 24.0
	UIFactory.place(
		story_progress,
		Vector2(32.0, 418.0),
		Vector2(616.0, 24.0)
	)
	content.add_child(story_progress)
	continue_story_button = V6Button.new()
	continue_story_button.name = "ContinueStoryButton"
	continue_story_button.text = "继续主线  →"
	continue_story_button.pressed.connect(
		func() -> void: continue_story_requested.emit()
	)
	UIFactory.place(
		continue_story_button,
		Vector2(32.0, 476.0),
		Vector2(616.0, 82.0)
	)
	content.add_child(continue_story_button)


func _build_review_card() -> void:
	var card := _panel(
		"TodayReviewCard",
		REVIEW_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.ACCENT_CYAN, 0.48)
	)
	add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 4)
	card.add_child(stack)
	stack.add_child(_label("今日复习", DesignTokens.FONT_SMALL, DesignTokens.ACCENT_CYAN, true))
	review_due_label = _label(
		"",
		DesignTokens.FONT_H1,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	review_due_label.name = "ReviewDueLabel"
	stack.add_child(review_due_label)
	review_time_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	stack.add_child(review_time_label)
	stack.add_child(UIFactory.spacer())
	review_button = V6Button.new()
	review_button.name = "StartReviewButton"
	review_button.text = "开始复习"
	review_button.visual_style = V6Button.VisualStyle.SECONDARY
	review_button.pressed.connect(
		func() -> void: start_review_requested.emit()
	)
	stack.add_child(review_button)


func _build_vocabulary_card() -> void:
	var card := _panel(
		"VocabularyCard",
		VOCAB_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.ACCENT_GOLD, 0.54)
	)
	add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 4)
	card.add_child(stack)
	stack.add_child(_label("单词书", DesignTokens.FONT_SMALL, DesignTokens.ACCENT_GOLD, true))
	vocabulary_count_label = _label(
		"",
		DesignTokens.FONT_H1,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	vocabulary_count_label.name = "VocabularyCountLabel"
	stack.add_child(vocabulary_count_label)
	vocabulary_recent_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	stack.add_child(vocabulary_recent_label)
	stack.add_child(UIFactory.spacer())
	vocabulary_button = V6Button.new()
	vocabulary_button.name = "OpenVocabularyButton"
	vocabulary_button.text = "打开词典"
	vocabulary_button.visual_style = V6Button.VisualStyle.SECONDARY
	vocabulary_button.pressed.connect(
		func() -> void: vocabulary_requested.emit()
	)
	stack.add_child(vocabulary_button)


func _build_companion() -> void:
	var card := _panel(
		"CharacterCompanionPanel",
		COMPANION_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.92),
		Color(DesignTokens.DANGER, 0.42),
		DesignTokens.RADIUS_LARGE
	)
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_L
	)
	card.add_child(row)
	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(220.0, 270.0)
	portrait.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.DANGER, 0.15),
			110,
			Color(DesignTokens.DANGER, 0.48),
			2,
			0
		)
	)
	var glyph := _label(
		"シ\nオ\nン",
		DesignTokens.FONT_H2,
		Color("#FFB1AB"),
		true
	)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait.add_child(glyph)
	row.add_child(portrait)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_S
	)
	row.add_child(stack)
	companion_name_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		Color("#FFB1AB"),
		true
	)
	companion_name_label.name = "CompanionNameLabel"
	stack.add_child(companion_name_label)
	companion_line_label = _label(
		"",
		DesignTokens.FONT_H3,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	companion_line_label.name = "CompanionLineLabel"
	companion_line_label.custom_minimum_size.y = 136.0
	stack.add_child(companion_line_label)
	companion_goal_label = _label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	companion_goal_label.name = "CompanionGoalLabel"
	stack.add_child(companion_goal_label)
	companion_button = _focus_overlay(
		"CompanionButton",
		character_interaction_requested
	)
	card.add_child(companion_button)
	UIFactory.full_rect(companion_button)


func _build_status_bar() -> void:
	var card := _panel(
		"QuickStatusBar",
		STATUS_RECT,
		Color(DesignTokens.PANEL_SECONDARY, 0.94),
		Color(DesignTokens.TEXT_PRIMARY, 0.10),
		DesignTokens.RADIUS_MEDIUM,
		DesignTokens.SPACE_S
	)
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_M
	)
	card.add_child(row)
	for index: int in range(3):
		var label := _label(
			"",
			DesignTokens.FONT_CAPTION,
			DesignTokens.TEXT_SECONDARY,
			true
		)
		label.name = "SystemStatus_%d" % index
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(label)
		status_labels.append(label)
	status_button = _focus_overlay(
		"StatusDetailButton",
		status_detail_requested
	)
	card.add_child(status_button)
	UIFactory.full_rect(status_button)


func _build_save_status() -> void:
	var panel := PanelContainer.new()
	panel.name = "SaveStatusPanel"
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.94),
			DesignTokens.RADIUS_SMALL,
			Color(DesignTokens.ACCENT_CYAN, 0.42),
			1,
			DesignTokens.SPACE_XS
		)
	)
	UIFactory.place(
		panel,
		SAVE_STATUS_RECT.position,
		SAVE_STATUS_RECT.size
	)
	add_child(panel)
	save_status_label = _label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	save_status_label.name = "SaveStatusLabel"
	save_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(save_status_label)
	save_retry_button = _focus_overlay(
		"SaveRetryButton",
		save_retry_requested
	)
	save_retry_button.position = Vector2(0.0, -11.0)
	save_retry_button.size = Vector2(320.0, 64.0)
	save_retry_button.visible = false
	panel.add_child(save_retry_button)


func _build_bottom_navigation() -> void:
	var nav := _panel(
		"BottomNavigation",
		BOTTOM_NAV_RECT,
		Color(DesignTokens.BACKGROUND_SECONDARY, 0.98),
		Color(DesignTokens.TEXT_PRIMARY, 0.14),
		0,
		DesignTokens.SPACE_S
	)
	add_child(nav)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_S
	)
	nav.add_child(row)
	var definitions: Array[Dictionary] = [
		{"tab": &"home", "name": "HomeTabButton", "text": "⌂  首页"},
		{"tab": &"chapter", "name": "StoryTabButton", "text": "◇  主线"},
		{"tab": &"battle", "name": "ReviewTabButton", "text": "◉  复习"},
		{"tab": &"vocabulary", "name": "VocabularyTabButton", "text": "あ  单词书"},
		{"tab": &"codex", "name": "CodexTabButton", "text": "▤  众声录"},
		{"tab": &"settings", "name": "SettingsTabButton", "text": "⚙  设置"},
	]
	definitions.insert(
		4,
		{
			"tab": &"map",
			"name": "LocationMapTabButton",
			"text": "⌖ 地点地图",
		}
	)
	for definition: Dictionary in definitions:
		var tab := StringName(definition.get("tab", &"home"))
		var button := V6Button.new()
		button.name = str(definition.get("name", "HomeTab"))
		button.text = str(definition.get("text", "导航"))
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.custom_minimum_size = Vector2(214.0, 72.0)
		button.pressed.connect(_on_tab_pressed.bind(tab))
		row.add_child(button)
		tab_buttons[tab] = button


func _build_input_lock() -> void:
	input_lock = Control.new()
	input_lock.name = "HomeInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	add_child(input_lock)
	UIFactory.full_rect(input_lock)


func _apply_system_status(
	entries: Array[Dictionary]
) -> void:
	for index: int in range(status_labels.size()):
		var entry: Dictionary = (
			entries[index]
			if index < entries.size()
			else {}
		)
		status_labels[index].text = "%s  %s" % [
			str(entry.get("icon", "◇")),
			str(entry.get("label", "状态未知")),
		]
		status_labels[index].add_theme_color_override(
			&"font_color",
			_tone_color(StringName(entry.get("tone", &"info")))
		)


func _apply_save_status(view_model: HomeViewModel) -> void:
	save_status_label.text = view_model.save_message
	save_status_label.add_theme_color_override(
		&"font_color",
		DesignTokens.DANGER
		if view_model.save_error
		else (
			DesignTokens.WARNING
			if view_model.save_status in [&"SAVING", &"RECOVERED"]
			else DesignTokens.ACCENT_CYAN
		)
	)
	save_retry_button.visible = view_model.save_error
	save_retry_button.disabled = (
		view_model.locked or not view_model.save_error
	)


func _apply_lock(locked: bool) -> void:
	continue_story_button.disabled = locked
	review_button.disabled = locked
	vocabulary_button.disabled = locked
	profile_button.disabled = locked
	companion_button.disabled = locked
	status_button.disabled = locked
	for button: V6Button in top_buttons:
		button.disabled = locked
	for key: Variant in tab_buttons:
		var tab := StringName(key)
		var tab_button: V6Button = tab_buttons[key]
		tab_button.disabled = locked or tab == &"home"
	input_lock.visible = locked


func _configure_focus() -> void:
	continue_story_button.focus_neighbor_right = (
		continue_story_button.get_path_to(review_button)
	)
	review_button.focus_neighbor_left = review_button.get_path_to(
		continue_story_button
	)
	review_button.focus_neighbor_right = review_button.get_path_to(
		vocabulary_button
	)
	review_button.focus_neighbor_bottom = review_button.get_path_to(
		companion_button
	)
	vocabulary_button.focus_neighbor_left = (
		vocabulary_button.get_path_to(review_button)
	)
	vocabulary_button.focus_neighbor_bottom = (
		vocabulary_button.get_path_to(companion_button)
	)
	companion_button.focus_neighbor_top = companion_button.get_path_to(
		review_button
	)
	companion_button.focus_neighbor_bottom = (
		companion_button.get_path_to(status_button)
	)
	status_button.focus_neighbor_top = status_button.get_path_to(
		companion_button
	)
	var first_nav: V6Button = tab_buttons[&"chapter"]
	status_button.focus_neighbor_bottom = status_button.get_path_to(
		first_nav
	)


func _panel(
	node_name: String,
	rect: Rect2,
	fill: Color,
	border: Color,
	radius: int = DesignTokens.RADIUS_MEDIUM,
	padding: int = DesignTokens.SPACE_M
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


func _badge(text_value: String, color: Color) -> PanelContainer:
	var badge := UIFactory.badge(text_value, color)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return badge


func _focus_overlay(
	node_name: String,
	target_signal: Signal
) -> Button:
	var button := Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override(
		&"normal",
		DesignTokens.make_style_box(Color.TRANSPARENT)
	)
	button.add_theme_stylebox_override(
		&"hover",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_CYAN, 0.04),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.72),
			2
		)
	)
	button.add_theme_stylebox_override(
		&"pressed",
		DesignTokens.make_style_box(
			Color(DesignTokens.ACCENT_CYAN, 0.10),
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.ACCENT_CYAN,
			2
		)
	)
	button.add_theme_stylebox_override(
		&"focus",
		DesignTokens.make_style_box(
			Color.TRANSPARENT,
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.FOCUS_OUTLINE,
			4
		)
	)
	button.pressed.connect(func() -> void: target_signal.emit())
	return button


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


func _tone_color(tone: StringName) -> Color:
	match tone:
		&"success":
			return DesignTokens.SUCCESS
		&"warning":
			return DesignTokens.WARNING
		&"error":
			return DesignTokens.DANGER
	return DesignTokens.ACCENT_PURPLE


func _on_tab_pressed(tab: StringName) -> void:
	home_tab_requested.emit(tab)
