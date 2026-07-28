extends Control
class_name QuestionOverlay

signal answer_submitted(option_id: StringName)
signal answer_payload_submitted(answer: Dictionary)
signal play_audio_requested(audio_key: StringName, slow: bool)

const PANEL_RECT := Rect2(536.0, 144.0, 848.0, 458.0)
const TARGET_RECT := Rect2(106.0, 94.0, 636.0, 110.0)
const ANSWER_RECT := Rect2(56.0, 234.0, 736.0, 170.0)
const ASSIST_RECT := Rect2(48.0, 410.0, 520.0, 32.0)

var controller: QuestionController
var panel: PanelContainer
var prompt_label: Label
var normal_button: Button
var slow_button: Button
var target_label: Label
var answer_region: Control
var selection_grid: GridContainer
var option_buttons: Array[Button] = []
var text_input: LineEdit
var text_submit_button: V6Button
var sort_row: HBoxContainer
var sort_buttons: Array[V6Button] = []
var sort_submit_button: V6Button
var gesture_grid: GridContainer
var gesture_buttons: Array[V6Button] = []
var evidence_grid: GridContainer
var evidence_buttons: Array[V6Button] = []
var evidence_state_label: Label
var evidence_submit_button: V6Button
var input_lock: Control
var assist_label: Label
var submitted: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	controller = QuestionController.new()
	_build()
	controller.view_state_changed.connect(_apply_view_state)
	controller.answer_submitted.connect(_on_answer_payload)
	controller.play_audio_requested.connect(
		func(audio_key: StringName, slow: bool) -> void:
			play_audio_requested.emit(audio_key, slow)
	)
	_apply_view_state(controller.current_view_state)


func _exit_tree() -> void:
	if controller != null:
		controller.dispose()


func _build() -> void:
	var mask := ColorRect.new()
	mask.name = "QuestionMask"
	mask.color = Color("#05071299")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(mask)
	UIFactory.place(
		mask,
		Vector2.ZERO,
		Vector2(1920.0, 1080.0)
	)
	panel = PanelContainer.new()
	panel.name = "QuestionMainPanel"
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color("#17203CFB"),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_PURPLE, 0.58),
			2,
			0
		)
	)
	add_child(panel)
	UIFactory.place(panel, PANEL_RECT.position, PANEL_RECT.size)
	var content := Control.new()
	content.name = "QuestionContent"
	panel.add_child(content)
	UIFactory.place(content, Vector2.ZERO, PANEL_RECT.size)
	prompt_label = UIFactory.label(
		"",
		26,
		UIFactory.INK,
		&"bold"
	)
	prompt_label.name = "QuestionPrompt"
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(prompt_label)
	UIFactory.place(
		prompt_label,
		Vector2(28.0, 20.0),
		Vector2(634.0, 72.0)
	)
	normal_button = _audio_button("▶", "PlayNormalButton")
	normal_button.tooltip_text = "正常播放"
	normal_button.pressed.connect(
		func() -> void: controller.request_audio(false)
	)
	content.add_child(normal_button)
	UIFactory.place(
		normal_button,
		Vector2(682.0, 22.0),
		Vector2(72.0, 72.0)
	)
	slow_button = _audio_button("◷", "PlaySlowButton")
	slow_button.tooltip_text = "慢速播放"
	slow_button.pressed.connect(
		func() -> void: controller.request_audio(true)
	)
	content.add_child(slow_button)
	UIFactory.place(
		slow_button,
		Vector2(766.0, 22.0),
		Vector2(54.0, 72.0)
	)
	var target := PanelContainer.new()
	target.name = "TargetDisplay"
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color("#0D1429DD"),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.30),
			1,
			0
		)
	)
	content.add_child(target)
	UIFactory.place(target, TARGET_RECT.position, TARGET_RECT.size)
	target_label = UIFactory.label(
		"",
		28,
		UIFactory.MINT,
		&"bold"
	)
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(target_label)
	answer_region = Control.new()
	answer_region.name = "AnswerInputRegion"
	content.add_child(answer_region)
	UIFactory.place(
		answer_region,
		ANSWER_RECT.position,
		ANSWER_RECT.size
	)
	_build_selection_input()
	_build_text_input()
	_build_sort_input()
	_build_gesture_input()
	_build_evidence_input()
	assist_label = UIFactory.label(
		"",
		19,
		UIFactory.MUTED
	)
	assist_label.name = "AssistStateLabel"
	assist_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(assist_label)
	UIFactory.place(
		assist_label,
		ASSIST_RECT.position,
		ASSIST_RECT.size
	)
	input_lock = Control.new()
	input_lock.name = "QuestionInputLock"
	input_lock.z_index = 10
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	add_child(input_lock)
	UIFactory.place(
		input_lock,
		PANEL_RECT.position,
		PANEL_RECT.size
	)


func _build_selection_input() -> void:
	selection_grid = GridContainer.new()
	selection_grid.name = "AnswerGrid"
	selection_grid.columns = 2
	selection_grid.add_theme_constant_override(&"h_separation", 16)
	selection_grid.add_theme_constant_override(&"v_separation", 14)
	answer_region.add_child(selection_grid)
	UIFactory.full_rect(selection_grid)


func _build_text_input() -> void:
	text_input = LineEdit.new()
	text_input.name = "AnswerTextInput"
	text_input.placeholder_text = "输入你听见的假名"
	text_input.add_theme_font_size_override(&"font_size", 28)
	text_input.text_changed.connect(
		func(value: String) -> void:
			controller.set_input_text(value)
	)
	answer_region.add_child(text_input)
	UIFactory.place(
		text_input,
		Vector2(0.0, 40.0),
		Vector2(550.0, 76.0)
	)
	text_submit_button = V6Button.new()
	text_submit_button.name = "SubmitTextAnswerButton"
	text_submit_button.text = "提交"
	text_submit_button.pressed.connect(controller.submit)
	answer_region.add_child(text_submit_button)
	UIFactory.place(
		text_submit_button,
		Vector2(570.0, 40.0),
		Vector2(166.0, 76.0)
	)


func _build_sort_input() -> void:
	sort_row = HBoxContainer.new()
	sort_row.name = "SortAnswerRow"
	sort_row.add_theme_constant_override(&"separation", 12)
	answer_region.add_child(sort_row)
	UIFactory.place(
		sort_row,
		Vector2(0.0, 38.0),
		Vector2(548.0, 82.0)
	)
	sort_submit_button = V6Button.new()
	sort_submit_button.name = "SubmitSortAnswerButton"
	sort_submit_button.text = "提交排序"
	sort_submit_button.pressed.connect(controller.submit)
	answer_region.add_child(sort_submit_button)
	UIFactory.place(
		sort_submit_button,
		Vector2(568.0, 38.0),
		Vector2(168.0, 82.0)
	)


func _build_gesture_input() -> void:
	gesture_grid = GridContainer.new()
	gesture_grid.name = "GestureAnswerGrid"
	gesture_grid.columns = 2
	gesture_grid.add_theme_constant_override(&"h_separation", 16)
	gesture_grid.add_theme_constant_override(&"v_separation", 14)
	answer_region.add_child(gesture_grid)
	UIFactory.full_rect(gesture_grid)


func _build_evidence_input() -> void:
	evidence_grid = GridContainer.new()
	evidence_grid.name = "EvidenceAnswerGrid"
	evidence_grid.columns = 3
	evidence_grid.add_theme_constant_override(&"h_separation", 8)
	evidence_grid.add_theme_constant_override(&"v_separation", 8)
	answer_region.add_child(evidence_grid)
	UIFactory.place(
		evidence_grid,
		Vector2.ZERO,
		Vector2(736.0, 112.0)
	)
	evidence_state_label = UIFactory.label(
		"",
		DesignTokens.FONT_CAPTION,
		UIFactory.MINT,
		&"bold"
	)
	evidence_state_label.name = "EvidenceSelectionState"
	evidence_state_label.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)
	answer_region.add_child(evidence_state_label)
	UIFactory.place(
		evidence_state_label,
		Vector2(0.0, 120.0),
		Vector2(478.0, 46.0)
	)
	evidence_submit_button = V6Button.new()
	evidence_submit_button.name = "SubmitEvidenceAnswerButton"
	evidence_submit_button.text = "提交证据组合"
	evidence_submit_button.pressed.connect(controller.submit)
	answer_region.add_child(evidence_submit_button)
	UIFactory.place(
		evidence_submit_button,
		Vector2(500.0, 118.0),
		Vector2(236.0, 48.0)
	)


func reset_question(question: Dictionary = {}) -> bool:
	var accepted := controller.reset(question)
	call_deferred("_focus_default")
	return accepted


func present_question(question: Dictionary) -> bool:
	return reset_question(question)


func _submit(option_id: StringName) -> void:
	controller.select_and_submit(option_id)


func _apply_view_state(view_state: QuestionViewState) -> void:
	prompt_label.text = view_state.prompt
	target_label.text = view_state.target_text
	submitted = view_state.submitted
	input_lock.visible = view_state.submitted
	var audio_available := view_state.audio_key != &""
	normal_button.visible = audio_available
	slow_button.visible = audio_available
	normal_button.disabled = (
		not audio_available
		or view_state.submitted
		or view_state.voice_playing
	)
	slow_button.disabled = (
		not audio_available
		or view_state.submitted
		or view_state.voice_playing
	)
	assist_label.text = (
		(
			"◇  可使用慢速播放，不影响学习评价"
			if not view_state.assist_used
			else "✓  已使用慢速播放 · 继续聆听就好"
		)
		if audio_available
		else "◇  本阶段不提供标准音提示"
	)
	assist_label.add_theme_color_override(
		&"font_color",
		UIFactory.MINT
		if view_state.assist_used
		else UIFactory.MUTED
	)
	selection_grid.visible = view_state.mode in [
		&"SELECT",
		&"AUDIO_SELECT",
	]
	text_input.visible = view_state.mode == &"INPUT"
	text_submit_button.visible = view_state.mode == &"INPUT"
	sort_row.visible = view_state.mode == &"SORT"
	sort_submit_button.visible = view_state.mode == &"SORT"
	gesture_grid.visible = view_state.mode == &"GESTURE"
	evidence_grid.visible = view_state.mode == &"EVIDENCE"
	evidence_state_label.visible = (
		view_state.mode == &"EVIDENCE"
	)
	evidence_submit_button.visible = (
		view_state.mode == &"EVIDENCE"
	)
	if view_state.mode in [&"SELECT", &"AUDIO_SELECT"]:
		_rebuild_options(view_state.options)
		for button: Button in option_buttons:
			button.disabled = view_state.submitted
			button.button_pressed = (
				StringName(button.get_meta("option_id", &""))
				== view_state.selected_option
			)
	elif view_state.mode == &"INPUT":
		if text_input.text != view_state.input_text:
			text_input.text = view_state.input_text
		text_input.editable = not view_state.submitted
		text_submit_button.disabled = not view_state.submit_enabled
	elif view_state.mode == &"SORT":
		_rebuild_sort_tokens(view_state.sort_tokens)
		sort_submit_button.disabled = not view_state.submit_enabled
	elif view_state.mode == &"GESTURE":
		_rebuild_gesture_options(view_state.options)
		for button: V6Button in gesture_buttons:
			button.disabled = view_state.submitted
			button.button_pressed = (
				StringName(button.get_meta("option_id", &""))
				== view_state.selected_option
			)
	elif view_state.mode == &"EVIDENCE":
		_rebuild_evidence_options(view_state.options)
		var at_maximum := (
			view_state.selected_evidence_ids.size()
			>= view_state.max_selections
		)
		for button: V6Button in evidence_buttons:
			var option_id := StringName(
				button.get_meta("option_id", &"")
			)
			var selected := (
				option_id in view_state.selected_evidence_ids
			)
			button.button_pressed = selected
			button.disabled = (
				view_state.submitted
				or (at_maximum and not selected)
			)
		evidence_state_label.text = (
			"已选 %d 项 · 允许 %d–%d 项 · 不生成总分"
			% [
				view_state.selected_evidence_ids.size(),
				view_state.min_selections,
				view_state.max_selections,
			]
		)
		evidence_submit_button.disabled = (
			not view_state.submit_enabled
		)


func _rebuild_options(options: Array[Dictionary]) -> void:
	var existing_ids: Array[StringName] = []
	for button: Button in option_buttons:
		existing_ids.append(
			StringName(button.get_meta("option_id", &""))
		)
	var next_ids: Array[StringName] = []
	for option: Dictionary in options:
		next_ids.append(StringName(option.get("id", &"")))
	if existing_ids == next_ids:
		return
	for child: Node in selection_grid.get_children():
		selection_grid.remove_child(child)
		child.queue_free()
	option_buttons.clear()
	for option: Dictionary in options:
		var option_id := StringName(option.get("id", &""))
		var button := V6Button.new()
		button.name = "Answer%sButton" % str(option_id).to_upper()
		button.text = str(option.get("text", ""))
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.set_meta("option_id", option_id)
		button.add_theme_font_size_override(&"font_size", 34)
		button.pressed.connect(_submit.bind(option_id))
		selection_grid.add_child(button)
		button.custom_minimum_size = Vector2(360.0, 76.0)
		option_buttons.append(button)


func _rebuild_sort_tokens(tokens: Array[String]) -> void:
	var current: Array[String] = []
	for button: V6Button in sort_buttons:
		current.append(button.text)
	if current == tokens:
		return
	for child: Node in sort_row.get_children():
		sort_row.remove_child(child)
		child.queue_free()
	sort_buttons.clear()
	for index: int in range(tokens.size()):
		var button := V6Button.new()
		button.name = "SortToken%d" % index
		button.text = tokens[index]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.pressed.connect(_on_sort_token_pressed.bind(index))
		sort_row.add_child(button)
		button.custom_minimum_size = Vector2(120.0, 76.0)
		sort_buttons.append(button)


func _rebuild_gesture_options(
	options: Array[Dictionary]
) -> void:
	var existing_ids := _button_option_ids(gesture_buttons)
	var next_ids := _option_ids(options)
	if existing_ids == next_ids:
		return
	_clear_button_container(gesture_grid)
	gesture_buttons.clear()
	for option: Dictionary in options:
		var option_id := StringName(option.get("id", &""))
		var button := V6Button.new()
		button.name = "Gesture%sButton" % (
			str(option_id).to_pascal_case()
		)
		button.text = "%s  %s" % [
			option.get("icon", "◇"),
			option.get("text", ""),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.set_meta("option_id", option_id)
		button.pressed.connect(_submit.bind(option_id))
		gesture_grid.add_child(button)
		button.custom_minimum_size = Vector2(360.0, 76.0)
		gesture_buttons.append(button)


func _rebuild_evidence_options(
	options: Array[Dictionary]
) -> void:
	var existing_ids := _button_option_ids(evidence_buttons)
	var next_ids := _option_ids(options)
	if existing_ids == next_ids:
		return
	_clear_button_container(evidence_grid)
	evidence_buttons.clear()
	for option: Dictionary in options:
		var option_id := StringName(option.get("id", &""))
		var button := V6Button.new()
		button.name = "Evidence%sButton" % (
			str(option_id).to_pascal_case()
		)
		button.text = "[%s] %s" % [
			option.get("evidence_type", "证据"),
			option.get("text", ""),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.set_meta("option_id", option_id)
		button.add_theme_font_size_override(&"font_size", 16)
		button.pressed.connect(
			_on_evidence_pressed.bind(option_id)
		)
		evidence_grid.add_child(button)
		button.custom_minimum_size = Vector2(234.0, 52.0)
		evidence_buttons.append(button)


func _on_evidence_pressed(option_id: StringName) -> void:
	controller.toggle_evidence(option_id)


func _button_option_ids(buttons: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for button_value: Variant in buttons:
		var button := button_value as Button
		if button != null:
			result.append(
				StringName(button.get_meta("option_id", &""))
			)
	return result


func _option_ids(
	options: Array[Dictionary]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for option: Dictionary in options:
		result.append(StringName(option.get("id", &"")))
	return result


func _clear_button_container(container: Container) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _on_sort_token_pressed(index: int) -> void:
	if controller.current_view_state.submitted:
		return
	var target := mini(
		index + 1,
		controller.current_view_state.sort_tokens.size() - 1
	)
	if target == index:
		target = maxi(index - 1, 0)
	controller.move_sort_token(index, target)


func _on_answer_payload(answer: Dictionary) -> void:
	answer_payload_submitted.emit(answer.duplicate(true))
	var value: Variant = answer.get("value", &"")
	if value is StringName:
		answer_submitted.emit(value as StringName)
	else:
		answer_submitted.emit(StringName(str(value)))


func _focus_default() -> void:
	var state := controller.current_view_state
	if state.submitted:
		return
	match state.mode:
		&"INPUT":
			text_input.grab_focus()
		&"SORT":
			if not sort_buttons.is_empty():
				sort_buttons[0].grab_focus()
		&"GESTURE":
			if not gesture_buttons.is_empty():
				gesture_buttons[0].grab_focus()
		&"EVIDENCE":
			if not evidence_buttons.is_empty():
				evidence_buttons[0].grab_focus()
		_:
			if not option_buttons.is_empty():
				option_buttons[0].grab_focus()


func _audio_button(glyph: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = glyph
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override(&"font_size", 28)
	for state: StringName in [
		&"normal",
		&"hover",
		&"pressed",
		&"focus",
		&"disabled",
	]:
		var fill := Color(DesignTokens.PANEL_SECONDARY, 0.96)
		var border := Color(DesignTokens.ACCENT_CYAN, 0.38)
		if state == &"hover":
			fill = fill.lightened(0.10)
		elif state == &"pressed":
			fill = fill.darkened(0.10)
		elif state == &"disabled":
			fill = Color(DesignTokens.PANEL_SECONDARY, 0.58)
		elif state == &"focus":
			border = DesignTokens.FOCUS_OUTLINE
		button.add_theme_stylebox_override(
			state,
			DesignTokens.make_style_box(
				fill,
				DesignTokens.RADIUS_MEDIUM,
				border,
				2 if state != &"focus" else 4,
				0
			)
		)
	return button
