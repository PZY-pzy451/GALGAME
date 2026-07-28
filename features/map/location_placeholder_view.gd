extends Control
class_name LocationPlaceholderView

signal back_requested
signal map_requested
signal chapter_selected(chapter_id: StringName)

var current_view_model := LocationPlaceholderViewModel.new()
var back_button: V6Button
var map_button: V6Button
var location_name_label: Label
var location_id_label: Label
var chapter_label: Label
var role_label: Label
var placeholder_label: Label
var chapter_buttons: Dictionary = {}
var _chapter_row: HFlowContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_view()
	apply_view_model(current_view_model)


func apply_view_model(
	view_model: LocationPlaceholderViewModel
) -> void:
	current_view_model = view_model
	if location_name_label == null:
		return
	var normal := view_model.state == &"NORMAL"
	visible = normal
	if not normal:
		return
	var location := view_model.location
	location_name_label.text = str(
		location.get("name", "")
	)
	location_id_label.text = (
		"LOCATION PLACEHOLDER · %s"
		% location.get("id", "")
	)
	role_label.text = "叙事作用\n%s" % str(
		location.get("role", "")
	)
	placeholder_label.text = (
		"本地点已完成数据、导航与场景骨架。\n"
		+ "正式章节演出将在后续任务中逐章接入。"
	)
	var labels_value: Variant = location.get(
		"chapter_labels",
		{}
	)
	var labels: Dictionary = (
		labels_value as Dictionary
		if labels_value is Dictionary
		else {}
	)
	chapter_label.text = "当前入口 · %s\n%s" % [
		view_model.selected_chapter_id,
		str(
			labels.get(
				view_model.selected_chapter_id,
				view_model.selected_chapter_id
			)
		),
	]
	_rebuild_chapter_buttons(location)
	for key: Variant in chapter_buttons:
		var button := chapter_buttons[key] as V6Button
		button.button_pressed = (
			StringName(key) == view_model.selected_chapter_id
		)
		button.disabled = view_model.input_locked
	back_button.disabled = view_model.input_locked
	map_button.disabled = view_model.input_locked


func focus_default() -> void:
	var selected := chapter_buttons.get(
		current_view_model.selected_chapter_id
	) as V6Button
	if selected != null and not selected.disabled:
		selected.grab_focus()
	elif back_button != null and not back_button.disabled:
		back_button.grab_focus()


func _build_view() -> void:
	var header := UIFactory.hbox(DesignTokens.SPACE_S)
	header.name = "LocationPlaceholderHeader"
	UIFactory.place(
		header,
		Vector2(0.0, 0.0),
		Vector2(1824.0, 76.0)
	)
	add_child(header)
	back_button = V6Button.new()
	back_button.name = "LocationBackButton"
	back_button.text = "← 返回"
	back_button.visual_style = V6Button.VisualStyle.SECONDARY
	back_button.custom_minimum_size.x = 180.0
	back_button.pressed.connect(
		func() -> void: back_requested.emit()
	)
	header.add_child(back_button)
	location_id_label = UIFactory.label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	location_id_label.name = "LocationIdLabel"
	location_id_label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	location_id_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	header.add_child(location_id_label)
	map_button = V6Button.new()
	map_button.name = "OpenLocationMapButton"
	map_button.text = "地点地图"
	map_button.visual_style = V6Button.VisualStyle.SECONDARY
	map_button.custom_minimum_size.x = 220.0
	map_button.pressed.connect(
		func() -> void: map_requested.emit()
	)
	header.add_child(map_button)

	var panel := V6Panel.new()
	panel.name = "LocationPlaceholderPanel"
	panel.surface = V6Panel.Surface.RAISED
	panel.emphasized = true
	UIFactory.place(
		panel,
		Vector2(180.0, 140.0),
		Vector2(1464.0, 700.0)
	)
	add_child(panel)
	var content := UIFactory.vbox(DesignTokens.SPACE_M)
	panel.add_child(content)
	location_name_label = UIFactory.label(
		"",
		DesignTokens.FONT_H1,
		DesignTokens.TEXT_PRIMARY,
		&"bold"
	)
	location_name_label.name = "LocationPlaceholderNameLabel"
	location_name_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	content.add_child(location_name_label)
	role_label = UIFactory.label(
		"",
		DesignTokens.FONT_H3,
		DesignTokens.TEXT_SECONDARY
	)
	role_label.name = "LocationPlaceholderRoleLabel"
	role_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	role_label.custom_minimum_size.y = 110.0
	content.add_child(role_label)
	content.add_child(UIFactory.separator())
	chapter_label = UIFactory.label(
		"",
		DesignTokens.FONT_H2,
		DesignTokens.ACCENT_GOLD,
		&"bold"
	)
	chapter_label.name = "LocationCurrentChapterLabel"
	chapter_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	chapter_label.custom_minimum_size.y = 96.0
	content.add_child(chapter_label)
	placeholder_label = UIFactory.label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	placeholder_label.name = "LocationPlaceholderMessageLabel"
	placeholder_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	placeholder_label.custom_minimum_size.y = 96.0
	content.add_child(placeholder_label)
	_chapter_row = HFlowContainer.new()
	_chapter_row.name = "LocationSceneChapterEntries"
	_chapter_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_chapter_row.add_theme_constant_override(
		&"h_separation",
		DesignTokens.SPACE_S
	)
	_chapter_row.add_theme_constant_override(
		&"v_separation",
		DesignTokens.SPACE_S
	)
	_chapter_row.custom_minimum_size.y = 110.0
	content.add_child(_chapter_row)


func _rebuild_chapter_buttons(location: Dictionary) -> void:
	for child: Node in _chapter_row.get_children():
		_chapter_row.remove_child(child)
		child.queue_free()
	chapter_buttons.clear()
	var chapter_ids_value: Variant = location.get(
		"chapter_ids",
		[]
	)
	var labels_value: Variant = location.get(
		"chapter_labels",
		{}
	)
	if not chapter_ids_value is Array:
		return
	var labels: Dictionary = (
		labels_value as Dictionary
		if labels_value is Dictionary
		else {}
	)
	for chapter_value: Variant in chapter_ids_value:
		var chapter_id := StringName(chapter_value)
		var button := V6Button.new()
		button.name = "LocationSceneEntry_%s" % (
			str(chapter_id).replace("-", "_")
		)
		button.text = "%s · %s" % [
			chapter_id,
			str(labels.get(chapter_id, chapter_id)),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(360.0, 72.0)
		button.pressed.connect(
			func() -> void:
				chapter_selected.emit(chapter_id)
		)
		_chapter_row.add_child(button)
		chapter_buttons[chapter_id] = button
