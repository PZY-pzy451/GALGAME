extends Control
class_name SilentModeOverlay

signal dismissed
signal mode_completed(result: Dictionary)
signal haptic_pulse_emitted(
	signature_id: StringName,
	duration_ms: int,
	amplitude: float
)

var controller: SilentModeController
var panel: PanelContainer
var cue_button: Button
var cue_glyph: SilentSignatureGlyph
var choice_grid: GridContainer
var choice_buttons: Array[Button] = []
var choice_glyphs: Array[SilentSignatureGlyph] = []
var progress_row: HBoxContainer
var progress_marks: Array[ColorRect] = []
var retry_button: Button
var retry_glyph: SilentSignatureGlyph
var close_button: Button
var input_lock: Control

var _signature_cache: Array[Dictionary] = []


func _ready() -> void:
	set_process(false)
	visible = false
	_build_view()
	controller = SilentModeController.new()
	controller.view_state_changed.connect(_apply_view_state)
	controller.haptic_pulse_requested.connect(_on_haptic_pulse)
	controller.mode_completed.connect(_on_mode_completed)


func present(mode: Dictionary) -> bool:
	visible = true
	set_process(true)
	var accepted := controller.present(mode)
	if accepted:
		cue_button.grab_focus()
	return accepted


func close() -> void:
	visible = false
	set_process(false)
	dismissed.emit()


func _focus_default() -> void:
	if retry_button != null and retry_button.visible:
		retry_button.grab_focus()
	elif cue_button != null and cue_button.visible:
		cue_button.grab_focus()


func _process(delta: float) -> void:
	if visible and controller != null:
		controller.tick(delta)


func _build_view() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 800
	mouse_filter = Control.MOUSE_FILTER_STOP

	var mask := ColorRect.new()
	mask.name = "SilentModeMask"
	mask.color = Color(DesignTokens.BACKGROUND_PRIMARY, 0.97)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	UIFactory.full_rect(mask)
	add_child(mask)

	panel = PanelContainer.new()
	panel.name = "SilentModePanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-570.0, -390.0)
	panel.size = Vector2(1140.0, 780.0)
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_PRIMARY, 0.98),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_CYAN, 0.55),
			2,
			DesignTokens.SPACE_L
		)
	)
	add_child(panel)

	var content := VBoxContainer.new()
	content.name = "SilentModeVisualContent"
	content.add_theme_constant_override(
		&"separation",
		DesignTokens.SPACE_M
	)
	panel.add_child(content)

	var header := HBoxContainer.new()
	header.name = "SilentModeHeader"
	header.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(header)
	close_button = _icon_button(
		"SilentModeCloseButton",
		Vector2(64.0, 64.0),
		&"CLOSE"
	)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var cue_center := CenterContainer.new()
	cue_center.name = "SilentModeCueCenter"
	cue_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(cue_center)
	cue_button = _icon_button(
		"SilentModeReplayButton",
		Vector2(300.0, 250.0),
		&"UNKNOWN"
	)
	cue_button.pressed.connect(
		func() -> void: controller.request_replay()
	)
	cue_center.add_child(cue_button)
	cue_glyph = cue_button.get_child(0) as SilentSignatureGlyph

	progress_row = HBoxContainer.new()
	progress_row.name = "SilentModeProgress"
	progress_row.alignment = BoxContainer.ALIGNMENT_CENTER
	progress_row.add_theme_constant_override(&"separation", 18)
	content.add_child(progress_row)
	for index: int in range(4):
		var mark := ColorRect.new()
		mark.name = "SilentModeProgressMark%d" % index
		mark.custom_minimum_size = Vector2(104.0, 12.0)
		mark.color = Color(DesignTokens.DISABLED, 0.32)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		progress_marks.append(mark)
		progress_row.add_child(mark)

	choice_grid = GridContainer.new()
	choice_grid.name = "SilentModeChoiceGrid"
	choice_grid.columns = 4
	choice_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	choice_grid.add_theme_constant_override(&"h_separation", 24)
	choice_grid.add_theme_constant_override(&"v_separation", 24)
	content.add_child(choice_grid)

	retry_button = _icon_button(
		"SilentModeRetryButton",
		Vector2(180.0, 150.0),
		&"RETRY"
	)
	retry_button.visible = false
	retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_button.pressed.connect(
		func() -> void: controller.retry()
	)
	content.add_child(retry_button)
	retry_glyph = (
		retry_button.get_child(0) as SilentSignatureGlyph
	)

	input_lock = Control.new()
	input_lock.name = "SilentModeInputLock"
	input_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	input_lock.visible = false
	UIFactory.full_rect(input_lock)
	add_child(input_lock)


func _icon_button(
	node_name: String,
	minimum_size: Vector2,
	icon_pattern: StringName
) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = ""
	button.custom_minimum_size = minimum_size
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_stylebox_override(
		&"normal",
		_button_style(
			Color(DesignTokens.PANEL_SECONDARY, 0.92),
			Color(DesignTokens.ACCENT_CYAN, 0.4),
			2
		)
	)
	button.add_theme_stylebox_override(
		&"hover",
		_button_style(
			Color(DesignTokens.BACKGROUND_SECONDARY, 0.98),
			Color(DesignTokens.ACCENT_CYAN, 0.9),
			3
		)
	)
	button.add_theme_stylebox_override(
		&"pressed",
		_button_style(
			Color(DesignTokens.ACCENT_PURPLE, 0.24),
			Color(DesignTokens.ACCENT_PURPLE, 0.95),
			3
		)
	)
	button.add_theme_stylebox_override(
		&"focus",
		_button_style(
			Color.TRANSPARENT,
			Color(DesignTokens.ACCENT_GOLD, 0.95),
			3
		)
	)
	button.add_theme_stylebox_override(
		&"disabled",
		_button_style(
			Color(DesignTokens.PANEL_SECONDARY, 0.54),
			Color(DesignTokens.DISABLED, 0.24),
			1
		)
	)
	var glyph := SilentSignatureGlyph.new()
	glyph.name = "%sGlyph" % node_name
	glyph.pattern = icon_pattern
	UIFactory.full_rect(glyph)
	button.add_child(glyph)
	return button


func _button_style(
	background: Color,
	border: Color,
	border_width: int
) -> StyleBoxFlat:
	return DesignTokens.make_style_box(
		background,
		DesignTokens.RADIUS_MEDIUM,
		border,
		border_width,
		DesignTokens.SPACE_XS
	)


func _apply_view_state(view_state: SilentModeViewState) -> void:
	if _signatures_changed(view_state.signatures):
		_rebuild_choices(view_state.signatures)
	_signature_cache = view_state.signatures.duplicate(true)
	var active_pattern := _pattern_for(
		view_state.active_signature_id
	)
	cue_glyph.configure(
		&"ERROR"
		if view_state.error_state
		else &"COMPLETE" if view_state.completed
		else active_pattern,
		view_state.state == &"PLAYING_CUE",
		view_state.completed,
		view_state.error_state
	)
	cue_button.disabled = not view_state.replay_enabled
	cue_button.visible = not view_state.error_state
	choice_grid.visible = not view_state.error_state
	retry_button.visible = view_state.retry_available
	retry_button.disabled = not view_state.retry_available
	retry_glyph.configure(
		&"RETRY",
		view_state.retry_available,
		false,
		view_state.error_state
	)
	for index: int in range(choice_buttons.size()):
		var button := choice_buttons[index]
		var glyph := choice_glyphs[index]
		var signature := _signature_cache[index]
		var character_id := StringName(
			signature.get("character_id", &"")
		)
		var recognized := (
			character_id in view_state.recognized_character_ids
		)
		button.disabled = (
			not view_state.choice_enabled or recognized
		)
		glyph.configure(
			StringName(signature.get("visual_pattern", &"UNKNOWN")),
			(
				view_state.state == &"AWAITING_CHOICE"
				and not recognized
			),
			recognized,
			false
		)
	for index: int in range(progress_marks.size()):
		progress_marks[index].color = (
			Color(DesignTokens.SUCCESS, 0.92)
			if index < view_state.recognized_character_ids.size()
			else Color(DesignTokens.DISABLED, 0.32)
		)
	input_lock.visible = view_state.input_locked
	if view_state.retry_available:
		retry_button.grab_focus()
	elif view_state.choice_enabled:
		for button: Button in choice_buttons:
			if not button.disabled:
				button.grab_focus()
				break


func _signatures_changed(
	signatures: Array[Dictionary]
) -> bool:
	if signatures.size() != _signature_cache.size():
		return true
	for index: int in range(signatures.size()):
		if StringName(
			signatures[index].get("signature_id", &"")
		) != StringName(
			_signature_cache[index].get("signature_id", &"")
		):
			return true
	return false


func _rebuild_choices(signatures: Array[Dictionary]) -> void:
	for button: Button in choice_buttons:
		button.queue_free()
	choice_buttons.clear()
	choice_glyphs.clear()
	for signature: Dictionary in signatures:
		var signature_id := StringName(
			signature.get("signature_id", &"")
		)
		var button := _icon_button(
			"SilentChoice_%s" % signature_id,
			Vector2(220.0, 180.0),
			StringName(
				signature.get("visual_pattern", &"UNKNOWN")
			)
		)
		button.set_meta(&"signature_id", signature_id)
		button.pressed.connect(
			func() -> void:
				controller.select_signature(signature_id)
		)
		choice_buttons.append(button)
		choice_glyphs.append(
			button.get_child(0) as SilentSignatureGlyph
		)
		choice_grid.add_child(button)


func _pattern_for(signature_id: StringName) -> StringName:
	for signature: Dictionary in _signature_cache:
		if StringName(
			signature.get("signature_id", &"")
		) == signature_id:
			return StringName(
				signature.get("visual_pattern", &"UNKNOWN")
			)
	return &"UNKNOWN"


func _on_haptic_pulse(
	signature_id: StringName,
	duration_ms: int,
	amplitude: float
) -> void:
	Input.vibrate_handheld(duration_ms, amplitude)
	haptic_pulse_emitted.emit(
		signature_id,
		duration_ms,
		amplitude
	)


func _on_mode_completed(result: Dictionary) -> void:
	mode_completed.emit(result.duplicate(true))
