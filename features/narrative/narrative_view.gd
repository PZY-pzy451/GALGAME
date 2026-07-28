extends Control
class_name NarrativeView

signal narrative_action_requested(action: StringName)
signal advance_requested
signal text_fast_forward_requested
signal choice_submitted(choice_id: StringName)

const BACKGROUND_RECT := Rect2(-48.0, -32.0, 1920.0, 1080.0)
const LEFT_RECT := Rect2(24.0, 86.0, 540.0, 742.0)
const CENTER_RECT := Rect2(642.0, 50.0, 540.0, 778.0)
const RIGHT_RECT := Rect2(1260.0, 86.0, 540.0, 742.0)
const TOP_RECT := Rect2(1422.0, -8.0, 402.0, 60.0)
const DIALOGUE_RECT := Rect2(42.0, 758.0, 1740.0, 240.0)
const CHOICE_RECT := Rect2(482.0, 320.0, 860.0, 378.0)
const CONTINUE_RECT := Rect2(1692.0, 922.0, 50.0, 50.0)
const PROLOGUE_STAGE_RECT := Rect2(288.0, 72.0, 1360.0, 224.0)

var current_view_model := NarrativeViewModel.new()
var background_layer: TextureRect
var character_layer: Control
var left_character: Control
var center_character: Control
var right_character: Control
var top_controls: Control
var source_trace_label: Label
var prologue_stage: Control
var prologue_stage_title: Label
var prologue_scene_label: Label
var prologue_status_label: RichTextLabel
var story_artifact_panel: PanelContainer
var story_artifact_label: Label
var speaker_label: Label
var dialogue_text: RichTextLabel
var continue_button: V6Button
var continue_prompt: Control
var choice_container: Control
var choice_stack: VBoxContainer
var choice_prompt_label: Label
var input_lock: Control
var choice_buttons: Dictionary = {}
var action_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_characters()
	_build_top_controls()
	_build_source_trace()
	_build_prologue_stage()
	_build_dialogue()
	_build_choices()
	_build_input_lock()
	apply_view_model(current_view_model)


func apply_view_model(view_model: NarrativeViewModel) -> void:
	current_view_model = view_model
	if dialogue_text == null:
		return
	speaker_label.text = view_model.speaker
	dialogue_text.text = view_model.dialogue_text
	dialogue_text.visible_characters = view_model.visible_characters
	continue_prompt.visible = (
		not view_model.is_typing
		and not view_model.choices_visible
		and not view_model.input_locked
	)
	continue_button.text = _continue_button_text(view_model)
	continue_button.disabled = (
		view_model.input_locked or view_model.choices_visible
	)
	choice_container.visible = view_model.choices_visible
	input_lock.visible = view_model.input_locked
	source_trace_label.text = view_model.source_trace_text
	source_trace_label.visible = view_model.source_trace_visible
	var is_data_story := view_model.story_mode in [
		&"prologue",
		&"chapter",
	]
	character_layer.visible = not is_data_story
	prologue_stage.visible = is_data_story
	prologue_stage_title.text = view_model.stage_title
	prologue_scene_label.text = view_model.scene_label
	prologue_status_label.text = view_model.interaction_status
	prologue_status_label.visible = (
		not view_model.interaction_status.is_empty()
	)
	story_artifact_label.text = view_model.artifact_text
	story_artifact_panel.visible = (
		is_data_story
		and not view_model.artifact_text.is_empty()
	)
	choice_prompt_label.text = (
		view_model.choice_prompt
		if not view_model.choice_prompt.is_empty()
		else "选择下一步"
	)
	for action_button: Variant in action_buttons.values():
		(action_button as V6Button).disabled = view_model.input_locked
	for choice_id: Variant in choice_buttons:
		var choice_button := choice_buttons[choice_id] as V6Button
		choice_button.disabled = view_model.input_locked
	_apply_portrait_focus(view_model.active_portrait)
	_apply_background(view_model.background_key)
	_configure_focus()


func focus_default() -> void:
	if current_view_model.choices_visible and not choice_buttons.is_empty():
		var first_button := choice_buttons.values()[0] as V6Button
		if not first_button.disabled:
			first_button.grab_focus()
			return
	if not continue_button.disabled:
		continue_button.grab_focus()


func _build_background() -> void:
	background_layer = TextureRect.new()
	background_layer.name = "NarrativeBackground"
	background_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background_layer)
	UIFactory.place(
		background_layer,
		BACKGROUND_RECT.position,
		BACKGROUND_RECT.size
	)
	var base := ColorRect.new()
	base.name = "NarrativeBackdropColor"
	base.color = Color("#09132B")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(base)
	UIFactory.full_rect(base)
	for data: Dictionary in [
		{
			"name": "MoonGlow",
			"rect": Rect2(706.0, 32.0, 508.0, 508.0),
			"color": Color(DesignTokens.ACCENT_PURPLE, 0.13),
		},
		{
			"name": "WindGlow",
			"rect": Rect2(188.0, 318.0, 620.0, 620.0),
			"color": Color(DesignTokens.ACCENT_CYAN, 0.08),
		},
		{
			"name": "TowerGlow",
			"rect": Rect2(1260.0, 270.0, 470.0, 470.0),
			"color": Color(DesignTokens.ACCENT_GOLD, 0.06),
		},
	]:
		var glow := ColorRect.new()
		glow.name = str(data.get("name", "Glow"))
		glow.color = data.get("color", Color.TRANSPARENT)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		background_layer.add_child(glow)
		var rect: Rect2 = data.get("rect", Rect2())
		UIFactory.place(glow, rect.position, rect.size)


func _build_characters() -> void:
	character_layer = Control.new()
	character_layer.name = "CharacterLayer"
	character_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(character_layer)
	UIFactory.full_rect(character_layer)
	left_character = _character_slot(
		"LeftCharacter",
		LEFT_RECT,
		"希\n音",
		"引路人",
		DesignTokens.ACCENT_CYAN
	)
	center_character = _character_slot(
		"CenterCharacter",
		CENTER_RECT,
		"旅",
		"失去记忆的旅者",
		DesignTokens.ACCENT_GOLD
	)
	right_character = _character_slot(
		"RightCharacter",
		RIGHT_RECT,
		"？",
		"杂音中的回声",
		DesignTokens.ACCENT_PURPLE
	)


func _character_slot(
	node_name: String,
	rect: Rect2,
	glyph: String,
	role: String,
	accent: Color
) -> Control:
	var slot := Control.new()
	slot.name = node_name
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	character_layer.add_child(slot)
	UIFactory.place(slot, rect.position, rect.size)
	var silhouette := PanelContainer.new()
	silhouette.name = "PortraitSurface"
	silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silhouette.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(accent, 0.12),
			180,
			Color(accent, 0.42),
			2,
			0
		)
	)
	slot.add_child(silhouette)
	UIFactory.place(
		silhouette,
		Vector2(54.0, 42.0),
		Vector2(432.0, rect.size.y - 78.0)
	)
	var glyph_label := UIFactory.label(
		glyph,
		84,
		accent,
		&"bold"
	)
	glyph_label.name = "PortraitGlyph"
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(glyph_label)
	UIFactory.place(
		glyph_label,
		Vector2(92.0, 130.0),
		Vector2(356.0, 360.0)
	)
	var role_label := UIFactory.label(
		role,
		20,
		DesignTokens.TEXT_SECONDARY
	)
	role_label.name = "PortraitRole"
	role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(role_label)
	UIFactory.place(
		role_label,
		Vector2(66.0, rect.size.y - 108.0),
		Vector2(408.0, 44.0)
	)
	return slot


func _build_top_controls() -> void:
	top_controls = Control.new()
	top_controls.name = "NarrativeTopControls"
	top_controls.z_index = 30
	add_child(top_controls)
	UIFactory.place(top_controls, TOP_RECT.position, TOP_RECT.size)
	var actions: Array[Dictionary] = [
		{"id": &"history", "text": "历史"},
		{"id": &"auto", "text": "自动"},
		{"id": &"skip", "text": "跳过"},
		{"id": &"settings", "text": "菜单"},
	]
	for index: int in range(actions.size()):
		var data := actions[index]
		var action_id := StringName(data.get("id", &""))
		var button := V6Button.new()
		button.name = "%sButton" % str(action_id).capitalize()
		button.text = str(data.get("text", "操作"))
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.pressed.connect(_on_action_pressed.bind(action_id))
		top_controls.add_child(button)
		UIFactory.place(
			button,
			Vector2(float(index) * 102.0, -2.0),
			Vector2(96.0, 64.0)
		)
		action_buttons[action_id] = button


func _build_source_trace() -> void:
	source_trace_label = UIFactory.label(
		"",
		18,
		Color(DesignTokens.ACCENT_GOLD, 0.92),
		&"bold"
	)
	source_trace_label.name = "SourceTraceLabel"
	source_trace_label.z_index = 31
	source_trace_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	source_trace_label.text_overrun_behavior = (
		TextServer.OVERRUN_TRIM_ELLIPSIS
	)
	add_child(source_trace_label)
	UIFactory.place(
		source_trace_label,
		Vector2(24.0, 4.0),
		Vector2(1320.0, 46.0)
	)


func _build_prologue_stage() -> void:
	prologue_stage = PanelContainer.new()
	prologue_stage.name = "PrologueStage"
	prologue_stage.z_index = 10
	prologue_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prologue_stage.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.BACKGROUND_SECONDARY, 0.88),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_CYAN, 0.42),
			2,
			DesignTokens.SPACE_L
		)
	)
	add_child(prologue_stage)
	UIFactory.place(
		prologue_stage,
		PROLOGUE_STAGE_RECT.position,
		PROLOGUE_STAGE_RECT.size
	)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prologue_stage.add_child(content)
	UIFactory.place(
		content,
		Vector2.ZERO,
		PROLOGUE_STAGE_RECT.size
	)
	prologue_scene_label = UIFactory.label(
		"",
		18,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	prologue_scene_label.name = "PrologueSceneLabel"
	prologue_scene_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	prologue_scene_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(prologue_scene_label)
	UIFactory.place(
		prologue_scene_label,
		Vector2(42.0, 18.0),
		Vector2(1276.0, 32.0)
	)
	prologue_stage_title = UIFactory.label(
		"",
		42,
		DesignTokens.TEXT_PRIMARY,
		&"bold"
	)
	prologue_stage_title.name = "PrologueStageTitle"
	prologue_stage_title.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	prologue_stage_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(prologue_stage_title)
	UIFactory.place(
		prologue_stage_title,
		Vector2(42.0, 54.0),
		Vector2(1276.0, 58.0)
	)
	prologue_status_label = UIFactory.rich_text("", 24)
	prologue_status_label.name = "PrologueStatusLabel"
	prologue_status_label.fit_content = true
	prologue_status_label.scroll_active = false
	prologue_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(prologue_status_label)
	UIFactory.place(
		prologue_status_label,
		Vector2(96.0, 160.0),
		Vector2(1168.0, 56.0)
	)
	story_artifact_panel = PanelContainer.new()
	story_artifact_panel.name = "StoryArtifactPanel"
	story_artifact_panel.z_index = 12
	story_artifact_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_artifact_panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.96),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_GOLD, 0.52),
			1,
			DesignTokens.SPACE_S
		)
	)
	add_child(story_artifact_panel)
	UIFactory.place(
		story_artifact_panel,
		Vector2(480.0, 178.0),
		Vector2(960.0, 54.0)
	)
	story_artifact_label = UIFactory.label(
		"",
		22,
		DesignTokens.ACCENT_GOLD,
		&"bold"
	)
	story_artifact_label.name = "StoryArtifactLabel"
	story_artifact_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	story_artifact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_artifact_panel.add_child(story_artifact_label)


func _build_dialogue() -> void:
	var panel := PanelContainer.new()
	panel.name = "DialoguePanel"
	panel.z_index = 20
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color("#11182EF2"),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_PURPLE, 0.58),
			2,
			0
		)
	)
	add_child(panel)
	UIFactory.place(panel, DIALOGUE_RECT.position, DIALOGUE_RECT.size)
	var content := Control.new()
	content.name = "DialogueContent"
	panel.add_child(content)
	UIFactory.place(content, Vector2.ZERO, DIALOGUE_RECT.size)
	speaker_label = UIFactory.label(
		"",
		28,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	speaker_label.name = "SpeakerNameLabel"
	speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(speaker_label)
	UIFactory.place(
		speaker_label,
		Vector2(34.0, 18.0),
		Vector2(330.0, 46.0)
	)
	dialogue_text = UIFactory.rich_text("", 28)
	dialogue_text.name = "DialogueText"
	dialogue_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(dialogue_text)
	UIFactory.place(
		dialogue_text,
		Vector2(34.0, 70.0),
		Vector2(1390.0, 136.0)
	)
	continue_button = V6Button.new()
	continue_button.name = "AdvanceButton"
	continue_button.text = "继续  ▾"
	continue_button.pressed.connect(
		func() -> void: advance_requested.emit()
	)
	content.add_child(continue_button)
	UIFactory.place(
		continue_button,
		Vector2(1450.0, 154.0),
		Vector2(246.0, 64.0)
	)
	continue_prompt = Control.new()
	continue_prompt.name = "ContinuePrompt"
	continue_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	continue_prompt.z_index = 23
	add_child(continue_prompt)
	UIFactory.place(
		continue_prompt,
		CONTINUE_RECT.position,
		CONTINUE_RECT.size
	)
	var prompt_glyph := UIFactory.label(
		"▼",
		32,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	prompt_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	continue_prompt.add_child(prompt_glyph)
	UIFactory.full_rect(prompt_glyph)


func _build_choices() -> void:
	choice_container = Control.new()
	choice_container.name = "ChoiceContainer"
	choice_container.z_index = 40
	add_child(choice_container)
	UIFactory.place(
		choice_container,
		CHOICE_RECT.position,
		CHOICE_RECT.size
	)
	var surface := PanelContainer.new()
	surface.name = "ChoiceSurface"
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.BACKGROUND_SECONDARY, 0.97),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_CYAN, 0.55),
			2,
			DesignTokens.SPACE_L
		)
	)
	choice_container.add_child(surface)
	UIFactory.full_rect(surface)
	choice_stack = VBoxContainer.new()
	choice_stack.name = "ChoiceList"
	choice_stack.add_theme_constant_override(&"separation", 14)
	choice_container.add_child(choice_stack)
	UIFactory.place(
		choice_stack,
		Vector2(32.0, 28.0),
		Vector2(796.0, 322.0)
	)
	choice_prompt_label = UIFactory.label(
		"风铃塔下的声音正在等待——",
		30,
		DesignTokens.TEXT_PRIMARY,
		&"bold"
	)
	choice_prompt_label.name = "ChoicePrompt"
	choice_prompt_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	choice_prompt_label.custom_minimum_size.y = 54.0
	choice_stack.add_child(choice_prompt_label)


func _build_input_lock() -> void:
	input_lock = Control.new()
	input_lock.name = "NarrativeInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	add_child(input_lock)
	UIFactory.place(
		input_lock,
		BACKGROUND_RECT.position,
		BACKGROUND_RECT.size
	)


func _rebuild_choice_buttons(
	choices: Array[Dictionary]
) -> void:
	for child: Node in choice_stack.get_children():
		if child is V6Button:
			choice_stack.remove_child(child)
			child.queue_free()
	choice_buttons.clear()
	for choice: Dictionary in choices:
		var choice_id := StringName(choice.get("id", &""))
		var button := V6Button.new()
		var requested_name := str(
			choice.get("node_name", "")
		).strip_edges()
		if requested_name.is_empty():
			requested_name = (
				"ChoiceListenButton"
				if choice_id == &"answer_echo"
				else "ChoiceObserveButton"
			)
		button.name = requested_name
		button.text = str(choice.get("text", "回应"))
		if StringName(choice.get("tone", &"")) == &"secondary":
			button.visual_style = V6Button.VisualStyle.SECONDARY
		button.pressed.connect(_on_choice_pressed.bind(choice_id))
		choice_stack.add_child(button)
		button.custom_minimum_size = Vector2(
			796.0,
			76.0 if choices.size() >= 3 else 86.0
		)
		choice_buttons[choice_id] = button


func _configure_focus() -> void:
	if choice_buttons.size() != current_view_model.choices.size():
		_rebuild_choice_buttons(current_view_model.choices)
	if not choice_buttons.is_empty():
		var buttons: Array = choice_buttons.values()
		for index: int in range(buttons.size()):
			var button := buttons[index] as V6Button
			var previous := buttons[maxi(index - 1, 0)] as V6Button
			var next := buttons[
				mini(index + 1, buttons.size() - 1)
			] as V6Button
			button.focus_neighbor_top = button.get_path_to(previous)
			button.focus_neighbor_bottom = button.get_path_to(next)
	continue_button.focus_neighbor_top = continue_button.get_path_to(
		action_buttons[&"settings"] as V6Button
	)


func _apply_portrait_focus(active: StringName) -> void:
	var slots: Dictionary = {
		&"left": left_character,
		&"center": center_character,
		&"right": right_character,
	}
	for slot_id: Variant in slots:
		var slot := slots[slot_id] as Control
		slot.modulate.a = 1.0 if StringName(slot_id) == active else 0.42


func _apply_background(background_key: StringName) -> void:
	var color := Color("#09132B")
	match background_key:
		&"bell_path":
			color = Color("#101632")
		&"clear_tower":
			color = Color("#0B2430")
		&"mirror":
			color = Color("#111A31")
		&"classroom":
			color = Color("#10192A")
		&"library":
			color = Color("#17162A")
		&"white_book":
			color = Color("#202238")
		&"word_world":
			color = Color("#102D35")
		&"silent_forest":
			color = Color("#07151D")
		&"forest_clearing":
			color = Color("#102A28")
		&"forest_path":
			color = Color("#172B2B")
		&"village_gate":
			color = Color("#222641")
		&"campfire":
			color = Color("#2F1F2A")
	var base := background_layer.get_node(
		"NarrativeBackdropColor"
	) as ColorRect
	base.color = color


func _continue_button_text(view_model: NarrativeViewModel) -> String:
	if view_model.story_mode in [&"prologue", &"chapter"]:
		if view_model.is_typing:
			return "完整显示"
		if view_model.choices_visible:
			return "请选择"
		return "继续  ▾"
	if view_model.after_battle:
		return (
			"完整显示"
			if view_model.is_typing
			else "返回旅途首页  →"
		)
	if view_model.is_typing:
		return "完整显示"
	if view_model.line_index >= NarrativeController.LINES.size() - 1:
		return "回应声音  ▾"
	return "继续  ▾"


func _on_action_pressed(action: StringName) -> void:
	narrative_action_requested.emit(action)


func _on_choice_pressed(choice_id: StringName) -> void:
	choice_submitted.emit(choice_id)
