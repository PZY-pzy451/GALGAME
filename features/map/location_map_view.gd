extends Control
class_name LocationMapView

signal location_selected(location_id: StringName)
signal chapter_entry_requested(
	location_id: StringName,
	chapter_id: StringName
)
signal retry_requested

var current_view_model := LocationMapViewModel.new()
var location_buttons: Dictionary = {}
var chapter_buttons: Dictionary = {}
var map_content: VBoxContainer
var status_box: VBoxContainer
var status_label: Label
var retry_button: V6Button
var name_label: Label
var role_label: Label
var entry_summary_label: Label
var _location_grid: VBoxContainer
var _chapter_row: HFlowContainer


func _ready() -> void:
	custom_minimum_size = Vector2(720.0, 510.0)
	_build_map()
	_build_status()
	apply_view_model(current_view_model)


func apply_view_model(view_model: LocationMapViewModel) -> void:
	current_view_model = view_model
	if map_content == null:
		return
	var normal := view_model.state == &"NORMAL"
	map_content.visible = normal
	status_box.visible = not normal
	status_label.text = view_model.status_message
	retry_button.visible = view_model.state == &"ERROR"
	retry_button.disabled = (
		view_model.input_locked
		or view_model.state != &"ERROR"
	)
	if not normal:
		return
	if _location_ids_changed(view_model.entries):
		_rebuild_location_buttons(view_model.entries)
	for key: Variant in location_buttons:
		var button := location_buttons[key] as V6Button
		button.button_pressed = (
			StringName(key) == view_model.selected_location_id
		)
		button.disabled = view_model.input_locked
	_apply_entry(view_model.selected_entry)


func focus_default() -> void:
	var selected := location_buttons.get(
		current_view_model.selected_location_id
	) as V6Button
	if selected != null and not selected.disabled:
		selected.grab_focus()
	elif retry_button.visible and not retry_button.disabled:
		retry_button.grab_focus()


func _build_map() -> void:
	map_content = UIFactory.vbox(DesignTokens.SPACE_S)
	map_content.name = "LocationMapContent"
	map_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(map_content)
	UIFactory.full_rect(map_content)

	entry_summary_label = UIFactory.label(
		"",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	entry_summary_label.name = "LocationMapSummaryLabel"
	map_content.add_child(entry_summary_label)

	var body := UIFactory.hbox(DesignTokens.SPACE_S)
	body.name = "LocationMapBody"
	body.custom_minimum_size.y = 460.0
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_content.add_child(body)
	var list_scroll := ScrollContainer.new()
	list_scroll.name = "LocationMapList"
	list_scroll.custom_minimum_size = Vector2(250.0, 450.0)
	list_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	list_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	body.add_child(list_scroll)
	_location_grid = UIFactory.vbox(
		DesignTokens.SPACE_XS
	)
	_location_grid.name = "LocationButtonGrid"
	_location_grid.custom_minimum_size.x = 230.0
	_location_grid.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	list_scroll.add_child(_location_grid)

	var detail := UIFactory.vbox(DesignTokens.SPACE_S)
	detail.name = "LocationMapDetail"
	detail.custom_minimum_size = Vector2(440.0, 450.0)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail)

	name_label = UIFactory.label(
		"",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		&"bold"
	)
	name_label.name = "LocationNameLabel"
	detail.add_child(name_label)
	role_label = UIFactory.label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	role_label.name = "LocationRoleLabel"
	role_label.custom_minimum_size.y = 64.0
	detail.add_child(role_label)
	var instruction := UIFactory.label(
		"选择一个章节入口，抵达此地点的占位场景。",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_GOLD,
		&"bold"
	)
	instruction.name = "LocationEntryInstructionLabel"
	detail.add_child(instruction)
	_chapter_row = HFlowContainer.new()
	_chapter_row.name = "ChapterEntryButtons"
	_chapter_row.add_theme_constant_override(
		&"h_separation",
		DesignTokens.SPACE_XS
	)
	_chapter_row.add_theme_constant_override(
		&"v_separation",
		DesignTokens.SPACE_XS
	)
	_chapter_row.custom_minimum_size.y = 76.0
	detail.add_child(_chapter_row)
	detail.add_child(UIFactory.separator())
	var route_note := UIFactory.label(
		"同一地点可由不同章节抵达；选择入口不会改写剧情进度。",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	route_note.name = "LocationRouteRuleLabel"
	route_note.custom_minimum_size.y = 72.0
	detail.add_child(route_note)


func _build_status() -> void:
	status_box = UIFactory.vbox(DesignTokens.SPACE_S)
	status_box.name = "LocationMapStatus"
	status_box.set_anchors_preset(Control.PRESET_CENTER)
	status_box.position = Vector2(-260.0, -90.0)
	status_box.size = Vector2(520.0, 180.0)
	add_child(status_box)
	status_label = UIFactory.label(
		"正在展开地点地图…",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	status_label.name = "LocationMapStatusLabel"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_box.add_child(status_label)
	retry_button = V6Button.new()
	retry_button.name = "RetryLocationMapButton"
	retry_button.text = "重试读取地点地图"
	retry_button.pressed.connect(
		func() -> void: retry_requested.emit()
	)
	status_box.add_child(retry_button)


func _rebuild_location_buttons(
	entries: Array[Dictionary]
) -> void:
	for child: Node in _location_grid.get_children():
		_location_grid.remove_child(child)
		child.queue_free()
	location_buttons.clear()
	for entry: Dictionary in entries:
		var location_id := StringName(entry.get("id", &""))
		var button := V6Button.new()
		button.name = "LocationButton_%s" % (
			str(location_id).replace("-", "_")
		)
		button.text = "%s · %d 入口" % [
			str(entry.get("name", "")),
			int(entry.get("entry_count", 0)),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(230.0, 58.0)
		button.pressed.connect(
			func() -> void:
				location_selected.emit(location_id)
		)
		_location_grid.add_child(button)
		location_buttons[location_id] = button


func _apply_entry(entry: Dictionary) -> void:
	name_label.text = str(entry.get("name", ""))
	role_label.text = "叙事作用\n%s" % str(
		entry.get("role", "")
	)
	entry_summary_label.text = (
		"%s · %d 个地点 · 当前 %s"
		% [
			current_view_model.status_message,
			current_view_model.entries.size(),
			str(entry.get("chapter_reference", "")),
		]
	)
	_rebuild_chapter_buttons(entry)


func _rebuild_chapter_buttons(entry: Dictionary) -> void:
	for child: Node in _chapter_row.get_children():
		_chapter_row.remove_child(child)
		child.queue_free()
	chapter_buttons.clear()
	var location_id := StringName(entry.get("id", &""))
	var chapter_ids_value: Variant = entry.get("chapter_ids", [])
	var labels_value: Variant = entry.get("chapter_labels", [])
	if not chapter_ids_value is Array:
		return
	var chapter_ids := chapter_ids_value as Array
	var labels: Array = (
		labels_value as Array
		if labels_value is Array
		else []
	)
	for index: int in range(chapter_ids.size()):
		var chapter_id := StringName(chapter_ids[index])
		var button := V6Button.new()
		button.name = "ChapterEntry_%s_%s" % [
			str(location_id).replace("-", "_"),
			str(chapter_id).replace("-", "_"),
		]
		button.text = (
			str(labels[index])
			if index < labels.size()
			else str(chapter_id)
		)
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.custom_minimum_size = Vector2(218.0, 64.0)
		button.disabled = current_view_model.input_locked
		button.pressed.connect(
			func() -> void:
				chapter_entry_requested.emit(
					location_id,
					chapter_id
				)
		)
		_chapter_row.add_child(button)
		chapter_buttons[chapter_id] = button


func _location_ids_changed(
	entries: Array[Dictionary]
) -> bool:
	if entries.size() != location_buttons.size():
		return true
	for entry: Dictionary in entries:
		if not location_buttons.has(
			StringName(entry.get("id", &""))
		):
			return true
	return false
