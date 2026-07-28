extends Control
class_name CharacterArchiveView

signal profile_selected(character_id: StringName)
signal retry_requested

var current_view_model := CharacterArchiveViewModel.new()
var profile_buttons: Dictionary = {}
var archive_content: HBoxContainer
var status_box: VBoxContainer
var status_label: Label
var retry_button: V6Button
var name_label: Label
var tier_label: Label
var relationship_summary_label: Label
var source_label: Label
var gameplay_label: Label
var arc_label: Label
var visual_label: Label
var interfaces_label: Label
var relationships_label: Label
var guardrail_label: Label
var _profile_list: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(720.0, 510.0)
	_build_archive()
	_build_status()
	apply_view_model(current_view_model)


func apply_view_model(
	view_model: CharacterArchiveViewModel
) -> void:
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
	if _profile_ids_changed(view_model.profiles):
		_rebuild_profile_buttons(view_model.profiles)
	for profile_id: Variant in profile_buttons:
		var button := profile_buttons[profile_id] as V6Button
		button.button_pressed = (
			StringName(profile_id)
			== view_model.selected_character_id
		)
		button.disabled = view_model.input_locked
	_apply_profile(view_model.selected_profile)


func focus_default() -> void:
	var selected := profile_buttons.get(
		current_view_model.selected_character_id
	) as V6Button
	if selected != null and not selected.disabled:
		selected.grab_focus()
	elif retry_button.visible and not retry_button.disabled:
		retry_button.grab_focus()


func _build_archive() -> void:
	archive_content = UIFactory.hbox(DesignTokens.SPACE_S)
	archive_content.name = "CharacterArchiveContent"
	archive_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	archive_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(archive_content)
	UIFactory.full_rect(archive_content)

	var list_scroll := ScrollContainer.new()
	list_scroll.name = "CharacterProfileList"
	list_scroll.custom_minimum_size = Vector2(230.0, 500.0)
	list_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	list_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	archive_content.add_child(list_scroll)
	_profile_list = UIFactory.vbox(DesignTokens.SPACE_XS)
	_profile_list.custom_minimum_size.x = 210.0
	_profile_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_profile_list)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.name = "CharacterProfileDetail"
	detail_scroll.custom_minimum_size = Vector2(460.0, 500.0)
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	detail_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	archive_content.add_child(detail_scroll)
	var detail := UIFactory.vbox(DesignTokens.SPACE_S)
	detail.name = "CharacterProfileFields"
	detail.custom_minimum_size.x = 440.0
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(detail)

	name_label = _detail_label(
		"CharacterName",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	detail.add_child(name_label)
	tier_label = _detail_label(
		"CharacterTier",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_CYAN
	)
	detail.add_child(tier_label)
	relationship_summary_label = _detail_label(
		"RelationshipSummary",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	detail.add_child(relationship_summary_label)
	detail.add_child(UIFactory.separator())
	source_label = _section_label("SourceRoleLabel")
	detail.add_child(source_label)
	gameplay_label = _section_label("GameplayRoleLabel")
	detail.add_child(gameplay_label)
	arc_label = _section_label("CharacterArcLabel")
	detail.add_child(arc_label)
	visual_label = _section_label("VisualMotifLabel")
	detail.add_child(visual_label)
	interfaces_label = _section_label("GodotInterfacesLabel")
	detail.add_child(interfaces_label)
	relationships_label = _section_label("RelationshipsLabel")
	detail.add_child(relationships_label)
	guardrail_label = _section_label("GuardrailLabel")
	detail.add_child(guardrail_label)


func _build_status() -> void:
	status_box = UIFactory.vbox(DesignTokens.SPACE_S)
	status_box.name = "CharacterArchiveStatus"
	status_box.set_anchors_preset(Control.PRESET_CENTER)
	status_box.position = Vector2(-260.0, -90.0)
	status_box.size = Vector2(520.0, 180.0)
	add_child(status_box)
	status_label = UIFactory.label(
		"正在读取角色档案…",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	status_label.name = "CharacterArchiveStatusLabel"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_box.add_child(status_label)
	retry_button = V6Button.new()
	retry_button.name = "RetryCharacterArchiveButton"
	retry_button.text = "重试加载档案"
	retry_button.pressed.connect(
		func() -> void: retry_requested.emit()
	)
	status_box.add_child(retry_button)


func _rebuild_profile_buttons(
	profiles: Array[Dictionary]
) -> void:
	for child: Node in _profile_list.get_children():
		_profile_list.remove_child(child)
		child.queue_free()
	profile_buttons.clear()
	for profile: Dictionary in profiles:
		var character_id := StringName(profile.get("id", &""))
		var button := V6Button.new()
		button.name = "CharacterButton_%s" % (
			str(character_id).replace("-", "_")
		)
		button.text = "%s\n%s" % [
			str(profile.get("name", "")),
			str(profile.get("tier", "")),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(210.0, 76.0)
		button.pressed.connect(
			func() -> void:
				profile_selected.emit(character_id)
		)
		_profile_list.add_child(button)
		profile_buttons[character_id] = button


func _apply_profile(profile: Dictionary) -> void:
	name_label.text = str(profile.get("name", ""))
	tier_label.text = "定位 · %s" % str(profile.get("tier", ""))
	relationship_summary_label.text = (
		"关系记录 %d 条 · 边界被尊重 %d 次"
		% [
			int(profile.get("relationship_event_count", 0)),
			int(profile.get("boundary_event_count", 0)),
		]
	)
	source_label.text = "小说来源\n%s" % str(
		profile.get("source", "")
	)
	gameplay_label.text = "玩法接口\n%s" % str(
		profile.get("game", "")
	)
	arc_label.text = "角色弧\n%s" % str(profile.get("arc", ""))
	visual_label.text = "视觉母题\n%s" % str(
		profile.get("visual", "")
	)
	interfaces_label.text = "Godot 接口\n%s" % str(
		profile.get("godot", "")
	)
	relationships_label.text = "关系说明\n%s" % str(
		profile.get("relations", "")
	)
	guardrail_label.text = "创作护栏\n%s" % str(
		profile.get("guardrail", "")
	)


func _profile_ids_changed(
	profiles: Array[Dictionary]
) -> bool:
	if profiles.size() != profile_buttons.size():
		return true
	for profile: Dictionary in profiles:
		if not profile_buttons.has(
			StringName(profile.get("id", &""))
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
