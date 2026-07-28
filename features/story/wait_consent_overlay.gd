extends Control
class_name WaitConsentOverlay

signal interaction_completed(result: Dictionary)
signal closed

const PANEL_RECT := Rect2(420.0, 154.0, 1080.0, 772.0)
const ACTION_RECT := Rect2(92.0, 566.0, 896.0, 92.0)

var controller: WaitConsentController
var panel: PanelContainer
var chapter_label: Label
var prompt_label: Label
var context_label: Label
var mode_label: Label
var breath_region: Control
var breath_markers: HBoxContainer
var breath_marker_labels: Array[Label] = []
var breath_progress_label: Label
var breath_phase_label: Label
var result_label: Label
var primary_button: V6Button
var secondary_button: V6Button
var retry_button: V6Button
var error_label: Label
var close_button: V6Button
var input_lock: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	controller = WaitConsentController.new()
	_build()
	controller.view_state_changed.connect(_apply_view_state)
	controller.interaction_completed.connect(
		func(result: Dictionary) -> void:
			interaction_completed.emit(result.duplicate(true))
	)
	_apply_view_state(controller.current_view_state)
	visible = false


func _process(delta: float) -> void:
	if visible and controller != null:
		controller.tick(delta)


func present_interaction(interaction: Dictionary) -> bool:
	visible = true
	var accepted := controller.present(interaction)
	call_deferred("_focus_default")
	return accepted


func close_overlay() -> void:
	visible = false
	closed.emit()


func _build() -> void:
	var mask := ColorRect.new()
	mask.name = "WaitConsentMask"
	mask.color = Color("#050712CC")
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(mask)
	UIFactory.place(mask, Vector2.ZERO, Vector2(1920.0, 1080.0))

	panel = PanelContainer.new()
	panel.name = "WaitConsentPanel"
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color("#17203CFE"),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.ACCENT_CYAN, 0.58),
			2,
			DesignTokens.SPACE_M
		)
	)
	add_child(panel)
	UIFactory.place(panel, PANEL_RECT.position, PANEL_RECT.size)
	var content := Control.new()
	content.name = "WaitConsentContent"
	panel.add_child(content)
	UIFactory.place(content, Vector2.ZERO, PANEL_RECT.size)

	chapter_label = _label(
		"WaitConsentChapterLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		true
	)
	content.add_child(chapter_label)
	UIFactory.place(
		chapter_label,
		Vector2(38.0, 26.0),
		Vector2(760.0, 38.0)
	)
	mode_label = _label(
		"WaitConsentModeLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_GOLD,
		true
	)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(mode_label)
	UIFactory.place(
		mode_label,
		Vector2(800.0, 26.0),
		Vector2(202.0, 38.0)
	)
	prompt_label = _label(
		"WaitConsentPromptLabel",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(prompt_label)
	UIFactory.place(
		prompt_label,
		Vector2(38.0, 78.0),
		Vector2(964.0, 88.0)
	)
	context_label = _label(
		"WaitConsentContextLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	context_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(context_label)
	UIFactory.place(
		context_label,
		Vector2(38.0, 174.0),
		Vector2(964.0, 86.0)
	)

	var feedback_panel := PanelContainer.new()
	feedback_panel.name = "WaitConsentFeedbackPanel"
	feedback_panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.78),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.26),
			1,
			DesignTokens.SPACE_M
		)
	)
	content.add_child(feedback_panel)
	UIFactory.place(
		feedback_panel,
		Vector2(38.0, 278.0),
		Vector2(964.0, 246.0)
	)
	breath_region = Control.new()
	breath_region.name = "BreathWaitRegion"
	feedback_panel.add_child(breath_region)
	UIFactory.full_rect(breath_region)
	breath_markers = UIFactory.hbox(DesignTokens.SPACE_S)
	breath_markers.name = "CompletedBreathMarkers"
	breath_markers.alignment = BoxContainer.ALIGNMENT_CENTER
	breath_region.add_child(breath_markers)
	UIFactory.place(
		breath_markers,
		Vector2(42.0, 28.0),
		Vector2(800.0, 54.0)
	)
	breath_progress_label = _label(
		"CompletedBreathCountLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_CYAN,
		true
	)
	breath_progress_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	breath_region.add_child(breath_progress_label)
	UIFactory.place(
		breath_progress_label,
		Vector2(42.0, 92.0),
		Vector2(800.0, 44.0)
	)
	breath_phase_label = _label(
		"BreathPhaseLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	breath_phase_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	breath_region.add_child(breath_phase_label)
	UIFactory.place(
		breath_phase_label,
		Vector2(42.0, 144.0),
		Vector2(800.0, 44.0)
	)
	result_label = _label(
		"WaitConsentResultLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD,
		true
	)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_panel.add_child(result_label)
	UIFactory.place(
		result_label,
		Vector2(42.0, 26.0),
		Vector2(800.0, 170.0)
	)
	error_label = _label(
		"WaitConsentErrorLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.DANGER,
		true
	)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_panel.add_child(error_label)
	UIFactory.place(
		error_label,
		Vector2(42.0, 26.0),
		Vector2(800.0, 170.0)
	)

	primary_button = V6Button.new()
	primary_button.name = "WaitConsentPrimaryButton"
	primary_button.visual_style = V6Button.VisualStyle.PRIMARY
	primary_button.pressed.connect(controller.request_primary)
	content.add_child(primary_button)
	UIFactory.place(
		primary_button,
		ACTION_RECT.position,
		Vector2(432.0, ACTION_RECT.size.y)
	)
	secondary_button = V6Button.new()
	secondary_button.name = "WaitConsentSecondaryButton"
	secondary_button.visual_style = V6Button.VisualStyle.SECONDARY
	secondary_button.pressed.connect(controller.request_secondary)
	content.add_child(secondary_button)
	UIFactory.place(
		secondary_button,
		Vector2(556.0, ACTION_RECT.position.y),
		Vector2(432.0, ACTION_RECT.size.y)
	)
	retry_button = V6Button.new()
	retry_button.name = "WaitConsentRetryButton"
	retry_button.text = "重试读取"
	retry_button.visual_style = V6Button.VisualStyle.PRIMARY
	retry_button.pressed.connect(controller.retry)
	content.add_child(retry_button)
	UIFactory.place(
		retry_button,
		Vector2(326.0, ACTION_RECT.position.y),
		Vector2(432.0, ACTION_RECT.size.y)
	)
	close_button = V6Button.new()
	close_button.name = "WaitConsentCloseButton"
	close_button.text = "暂时离开"
	close_button.visual_style = V6Button.VisualStyle.SECONDARY
	close_button.pressed.connect(close_overlay)
	content.add_child(close_button)
	UIFactory.place(
		close_button,
		Vector2(392.0, 676.0),
		Vector2(296.0, 58.0)
	)
	input_lock = Control.new()
	input_lock.name = "WaitConsentInputLock"
	input_lock.z_index = 20
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = true
	content.add_child(input_lock)
	UIFactory.place(
		input_lock,
		ACTION_RECT.position,
		ACTION_RECT.size
	)


func _apply_view_state(view_state: WaitConsentViewState) -> void:
	if prompt_label == null:
		return
	chapter_label.text = "%s · %s" % [
		view_state.chapter_id,
		view_state.interaction_id,
	]
	mode_label.text = (
		"十次呼吸"
		if view_state.mode == &"BREATH_WAIT"
		else "请求许可"
	)
	prompt_label.text = view_state.prompt
	context_label.text = view_state.context_text
	primary_button.text = view_state.primary_label
	secondary_button.text = view_state.secondary_label
	primary_button.disabled = not view_state.primary_enabled
	secondary_button.disabled = not view_state.secondary_enabled
	input_lock.visible = (
		view_state.input_locked and not view_state.completed
	)
	var error := view_state.state == &"ERROR"
	var breath := view_state.mode == &"BREATH_WAIT"
	breath_region.visible = breath and not error and not view_state.completed
	result_label.visible = (
		not error
		and (
			view_state.completed
			or not view_state.result_text.is_empty()
		)
	)
	result_label.text = view_state.result_text
	error_label.visible = error
	error_label.text = view_state.error_message
	retry_button.visible = error
	retry_button.disabled = not view_state.retry_available
	primary_button.visible = not error and not view_state.completed
	secondary_button.visible = not error and not view_state.completed
	close_button.text = "关闭" if view_state.completed else "暂时离开"
	if breath:
		_rebuild_breath_markers(view_state.breath_target)
		for index: int in range(breath_marker_labels.size()):
			breath_marker_labels[index].text = (
				"●"
				if index < view_state.completed_breaths
				else "○"
			)
		breath_progress_label.text = (
			"已记录 %d 次完整呼吸"
			% view_state.completed_breaths
		)
		breath_phase_label.text = _phase_text(
			view_state.breath_phase,
			view_state.interruptions
		)
	if view_state.mode == &"CONSENT" and not view_state.completed:
		result_label.visible = true
		result_label.text = "允许与拒绝都是有效输入；界面不会代替本人选择。"


func _rebuild_breath_markers(target: int) -> void:
	if breath_marker_labels.size() == target:
		return
	for child: Node in breath_markers.get_children():
		breath_markers.remove_child(child)
		child.queue_free()
	breath_marker_labels.clear()
	for index: int in range(target):
		var marker := _label(
			"CompletedBreathMarker%d" % index,
			DesignTokens.FONT_H2,
			DesignTokens.ACCENT_CYAN,
			true
		)
		marker.text = "○"
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.custom_minimum_size = Vector2(62.0, 48.0)
		breath_markers.add_child(marker)
		breath_marker_labels.append(marker)


func _phase_text(
	phase: StringName,
	interruptions: int
) -> String:
	match phase:
		&"INHALE":
			return "吸气……"
		&"EXHALE":
			return "呼气……"
	if interruptions > 0:
		return "催促不会代替回答。准备好后，可以重新开始等待。"
	return "准备好时，再开始下一次完整呼吸。"


func _focus_default() -> void:
	var state := controller.current_view_state
	if state.retry_available:
		retry_button.grab_focus()
	elif state.primary_enabled:
		primary_button.grab_focus()
	else:
		close_button.grab_focus()


func _label(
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
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
