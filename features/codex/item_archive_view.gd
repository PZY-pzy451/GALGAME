extends Control
class_name ItemArchiveView

signal item_selected(item_id: StringName)
signal retry_requested

var current_view_model := ItemArchiveViewModel.new()
var item_buttons: Dictionary = {}
var archive_content: HBoxContainer
var status_box: VBoxContainer
var status_label: Label
var retry_button: V6Button
var name_label: Label
var category_label: Label
var trade_rule_label: Label
var source_label: Label
var narrative_label: Label
var gameplay_label: Label
var persistence_label: Label
var scenes_label: Label
var _item_list: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(720.0, 510.0)
	_build_archive()
	_build_status()
	apply_view_model(current_view_model)


func apply_view_model(view_model: ItemArchiveViewModel) -> void:
	current_view_model = view_model
	if archive_content == null:
		return
	var normal := view_model.state == &"NORMAL"
	archive_content.visible = normal
	status_box.visible = not normal
	status_label.text = view_model.status_message
	retry_button.visible = view_model.state == &"ERROR"
	retry_button.disabled = (
		view_model.input_locked
		or view_model.state != &"ERROR"
	)
	if not normal:
		return
	if _item_ids_changed(view_model.entries):
		_rebuild_item_buttons(view_model.entries)
	for item_id: Variant in item_buttons:
		var button := item_buttons[item_id] as V6Button
		button.button_pressed = (
			StringName(item_id) == view_model.selected_item_id
		)
		button.disabled = view_model.input_locked
	_apply_entry(view_model.selected_entry)


func focus_default() -> void:
	var selected := item_buttons.get(
		current_view_model.selected_item_id
	) as V6Button
	if selected != null and not selected.disabled:
		selected.grab_focus()
	elif retry_button.visible and not retry_button.disabled:
		retry_button.grab_focus()


func _build_archive() -> void:
	archive_content = UIFactory.hbox(DesignTokens.SPACE_S)
	archive_content.name = "ItemArchiveContent"
	archive_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	archive_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(archive_content)
	UIFactory.full_rect(archive_content)

	var list_scroll := ScrollContainer.new()
	list_scroll.name = "ItemArchiveList"
	list_scroll.custom_minimum_size = Vector2(250.0, 500.0)
	list_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	list_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	archive_content.add_child(list_scroll)
	_item_list = UIFactory.vbox(DesignTokens.SPACE_XS)
	_item_list.custom_minimum_size.x = 230.0
	_item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_item_list)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.name = "ItemArchiveDetail"
	detail_scroll.custom_minimum_size = Vector2(440.0, 500.0)
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	detail_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	archive_content.add_child(detail_scroll)
	var detail := UIFactory.vbox(DesignTokens.SPACE_S)
	detail.name = "ItemArchiveFields"
	detail.custom_minimum_size.x = 420.0
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(detail)

	name_label = _detail_label(
		"ItemNameLabel",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	detail.add_child(name_label)
	category_label = _detail_label(
		"ItemCategoryLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD
	)
	detail.add_child(category_label)
	trade_rule_label = _detail_label(
		"ItemTradeRuleLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	detail.add_child(trade_rule_label)
	detail.add_child(UIFactory.separator())
	source_label = _section_label("ItemSourceLabel")
	detail.add_child(source_label)
	narrative_label = _section_label("ItemNarrativeLabel")
	detail.add_child(narrative_label)
	gameplay_label = _section_label("ItemGameplayLabel")
	detail.add_child(gameplay_label)
	persistence_label = _section_label("ItemPersistenceLabel")
	detail.add_child(persistence_label)
	scenes_label = _section_label("ItemScenesLabel")
	detail.add_child(scenes_label)


func _build_status() -> void:
	status_box = UIFactory.vbox(DesignTokens.SPACE_S)
	status_box.name = "ItemArchiveStatus"
	status_box.set_anchors_preset(Control.PRESET_CENTER)
	status_box.position = Vector2(-260.0, -90.0)
	status_box.size = Vector2(520.0, 180.0)
	add_child(status_box)
	status_label = UIFactory.label(
		"正在展开众声录…",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	status_label.name = "ItemArchiveStatusLabel"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_box.add_child(status_label)
	retry_button = V6Button.new()
	retry_button.name = "RetryItemArchiveButton"
	retry_button.text = "重试读取众声录"
	retry_button.pressed.connect(
		func() -> void: retry_requested.emit()
	)
	status_box.add_child(retry_button)


func _rebuild_item_buttons(entries: Array[Dictionary]) -> void:
	for child: Node in _item_list.get_children():
		_item_list.remove_child(child)
		child.queue_free()
	item_buttons.clear()
	for entry: Dictionary in entries:
		var item_id := StringName(entry.get("id", &""))
		var button := V6Button.new()
		button.name = "ItemButton_%s" % (
			str(item_id).replace("-", "_")
		)
		button.text = "%s\n%s" % [
			str(entry.get("name", "")),
			str(entry.get("category", "")),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(
			_on_item_pressed.bind(item_id)
		)
		_item_list.add_child(button)
		button.custom_minimum_size = Vector2(230.0, 76.0)
		item_buttons[item_id] = button


func _on_item_pressed(item_id: StringName) -> void:
	item_selected.emit(item_id)


func _apply_entry(entry: Dictionary) -> void:
	name_label.text = str(entry.get("name", ""))
	category_label.text = "类别 · %s" % str(
		entry.get("category", "")
	)
	trade_rule_label.text = (
		"不可出售 · 不可分解 · 不可抽取"
	)
	source_label.text = "来源\n%s" % str(
		entry.get("source", "")
	)
	narrative_label.text = "叙事功能\n%s" % str(
		entry.get("narrative_function", "")
	)
	gameplay_label.text = "玩法功能\n%s" % str(
		entry.get("gameplay_function", "")
	)
	persistence_label.text = "持久性\n%s" % str(
		entry.get("persistence", "")
	)
	var scene_labels_value: Variant = entry.get(
		"related_scene_labels",
		[]
	)
	var scene_labels := PackedStringArray()
	if scene_labels_value is Array:
		for label_value: Variant in scene_labels_value:
			scene_labels.append(str(label_value))
	scenes_label.text = "关联场景\n%s" % "\n".join(
		scene_labels
	)


func _item_ids_changed(entries: Array[Dictionary]) -> bool:
	if entries.size() != item_buttons.size():
		return true
	for entry: Dictionary in entries:
		if not item_buttons.has(
			StringName(entry.get("id", &""))
		):
			return true
	return false


func _section_label(node_name: String) -> Label:
	var label := _detail_label(
		node_name,
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	label.custom_minimum_size.y = 82.0
	return label


func _detail_label(
	node_name: String,
	font_size: int,
	color: Color,
	bold: bool = false
) -> Label:
	var label := UIFactory.label(
		"",
		font_size,
		color,
		&"bold" if bold else &"normal"
	)
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label
