extends Control
class_name FeedbackOverlay

signal feedback_completed
signal replay_requested

const CORRECT_RECT := Rect2(596.0, 610.0, 728.0, 76.0)
const ERROR_RECT := Rect2(540.0, 594.0, 840.0, 148.0)
const REPLAY_RECT := Rect2(1160.0, 674.0, 180.0, 54.0)
const CONTINUE_RECT := Rect2(900.0, 674.0, 240.0, 54.0)

var controller: FeedbackController
var world_effect_layer: Control
var input_lock: ColorRect
var resource_float_layer: Control
var resource_float_label: Label
var correct_panel: PanelContainer
var correction_panel: PanelContainer
var result_panel: PanelContainer
var result_title: Label
var result_detail: Label
var correct_title_label: Label
var correct_detail_label: Label
var incorrect_title_label: Label
var selected_answer_label: Label
var correct_answer_label: Label
var distinction_label: Label
var replay_button: Button
var continue_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(1920.0, 1080.0)
	controller = FeedbackController.new()
	_build()
	controller.view_state_changed.connect(_apply_view_state)
	controller.replay_requested.connect(
		func() -> void: replay_requested.emit()
	)
	controller.feedback_completed.connect(
		func() -> void: feedback_completed.emit()
	)
	_apply_view_state(controller.current_view_state)


func _build() -> void:
	world_effect_layer = Control.new()
	world_effect_layer.name = "FeedbackWorldEffects"
	world_effect_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world_effect_layer)
	UIFactory.place(
		world_effect_layer,
		Vector2.ZERO,
		Vector2(1920.0, 1080.0)
	)
	var glow := ColorRect.new()
	glow.name = "FeedbackGlow"
	glow.color = Color(DesignTokens.ACCENT_CYAN, 0.05)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_effect_layer.add_child(glow)
	UIFactory.place(
		glow,
		Vector2(480.0, 170.0),
		Vector2(960.0, 640.0)
	)
	input_lock = ColorRect.new()
	input_lock.name = "FeedbackInputLock"
	input_lock.color = Color("#05071277")
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(input_lock)
	UIFactory.place(
		input_lock,
		Vector2.ZERO,
		Vector2(1920.0, 1080.0)
	)
	resource_float_layer = Control.new()
	resource_float_layer.name = "ResourceFloatLayer"
	resource_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(resource_float_layer)
	UIFactory.place(
		resource_float_layer,
		Vector2.ZERO,
		Vector2(1920.0, 1080.0)
	)
	resource_float_label = UIFactory.label(
		"",
		32,
		UIFactory.CORAL,
		&"bold"
	)
	resource_float_label.name = "ResourceFloatLabel"
	resource_float_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resource_float_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_float_layer.add_child(resource_float_label)
	UIFactory.place(
		resource_float_label,
		Vector2(760.0, 492.0),
		Vector2(400.0, 64.0)
	)
	correct_panel = _result_surface(
		"CorrectResultBar",
		CORRECT_RECT,
		Color(DesignTokens.ACCENT_CYAN, 0.18),
		Color(DesignTokens.ACCENT_CYAN, 0.72)
	)
	add_child(correct_panel)
	var correct_content := Control.new()
	correct_panel.add_child(correct_content)
	UIFactory.place(
		correct_content,
		Vector2.ZERO,
		CORRECT_RECT.size
	)
	correct_title_label = UIFactory.label(
		"声音回应了你",
		30,
		UIFactory.MINT,
		&"bold"
	)
	correct_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	correct_content.add_child(correct_title_label)
	UIFactory.place(
		correct_title_label,
		Vector2(20.0, 4.0),
		Vector2(300.0, 68.0)
	)
	correct_detail_label = UIFactory.label(
		"正确：あ · 独立辨认成功",
		22,
		UIFactory.INK
	)
	correct_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	correct_content.add_child(correct_detail_label)
	UIFactory.place(
		correct_detail_label,
		Vector2(320.0, 4.0),
		Vector2(388.0, 68.0)
	)
	correction_panel = _result_surface(
		"CorrectionPanel",
		ERROR_RECT,
		Color(DesignTokens.ACCENT_GOLD, 0.13),
		Color(DesignTokens.ACCENT_GOLD, 0.62)
	)
	add_child(correction_panel)
	var correction_content := Control.new()
	correction_panel.add_child(correction_content)
	UIFactory.place(
		correction_content,
		Vector2.ZERO,
		ERROR_RECT.size
	)
	incorrect_title_label = _correction_line(
		"IncorrectFeedbackTitle",
		"无害的错位魔法",
		25,
		DesignTokens.ACCENT_GOLD
	)
	incorrect_title_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	correction_content.add_child(incorrect_title_label)
	UIFactory.place(
		incorrect_title_label,
		Vector2(28.0, 4.0),
		Vector2(784.0, 38.0)
	)
	selected_answer_label = _correction_line(
		"SelectedAnswerLine",
		"你的选择 · —",
		24,
		UIFactory.CORAL
	)
	correction_content.add_child(selected_answer_label)
	UIFactory.place(
		selected_answer_label,
		Vector2(28.0, 44.0),
		Vector2(260.0, 42.0)
	)
	correct_answer_label = _correction_line(
		"CorrectAnswerLine",
		"正确答案 · あ",
		24,
		UIFactory.MINT
	)
	correction_content.add_child(correct_answer_label)
	UIFactory.place(
		correct_answer_label,
		Vector2(304.0, 44.0),
		Vector2(250.0, 42.0)
	)
	distinction_label = _correction_line(
		"DistinctionHintLine",
		"区分提示 · 注意开口与气流。",
		20,
		UIFactory.INK
	)
	correction_content.add_child(distinction_label)
	UIFactory.place(
		distinction_label,
		Vector2(28.0, 84.0),
		Vector2(784.0, 54.0)
	)
	replay_button = _small_button(
		"ReplayFeedbackButton",
		"再听一次",
		false
	)
	replay_button.pressed.connect(controller.request_replay)
	add_child(replay_button)
	UIFactory.place(
		replay_button,
		REPLAY_RECT.position,
		REPLAY_RECT.size
	)
	continue_button = _small_button(
		"ContinueFeedbackButton",
		"继续",
		true
	)
	continue_button.pressed.connect(controller.request_complete)
	add_child(continue_button)
	UIFactory.place(
		continue_button,
		CONTINUE_RECT.position,
		CONTINUE_RECT.size
	)
	result_panel = correct_panel
	result_title = correct_title_label
	result_detail = correct_detail_label


func present(
	correct: bool,
	selected: String = "",
	correct_answer: String = "あ",
	hint: String = "注意开口自然放松，声音从胸口升起。",
	resource_changes: Array[Dictionary] = [],
	correct_title: String = "声音回应了你",
	incorrect_title: String = "无害的错位魔法"
) -> void:
	controller.present(
		correct,
		selected,
		correct_answer,
		hint,
		resource_changes,
		correct_title,
		incorrect_title
	)
	var active := (
		correct_panel
		if correct
		else correction_panel
	)
	active.pivot_offset = active.size * 0.5
	active.scale = Vector2(0.94, 0.94)
	active.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(
		active,
		"scale",
		Vector2.ONE,
		0.20
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(active, "modulate:a", 1.0, 0.14)
	tween.finished.connect(controller.finish_animation)
	continue_button.grab_focus()


func _apply_view_state(view_state: FeedbackViewState) -> void:
	correct_panel.visible = view_state.correct
	correction_panel.visible = not view_state.correct
	replay_button.visible = view_state.replay_available
	replay_button.disabled = view_state.completed
	continue_button.disabled = view_state.completed
	correct_title_label.text = view_state.title
	incorrect_title_label.text = view_state.title
	correct_detail_label.text = "正确：%s · 独立辨认成功" % (
		view_state.correct_answer
	)
	selected_answer_label.text = "你的选择 · %s" % (
		view_state.selected_answer
	)
	correct_answer_label.text = "正确答案 · %s" % (
		view_state.correct_answer
	)
	distinction_label.text = "区分提示 · %s" % (
		view_state.distinction_hint
	)
	result_panel = correct_panel if view_state.correct else correction_panel
	result_title = (
		correct_title_label
		if view_state.correct
		else incorrect_title_label
	)
	result_detail = (
		correct_detail_label
		if view_state.correct
		else distinction_label
	)
	var parts: Array[String] = []
	for change: Dictionary in view_state.resource_changes:
		parts.append("%s%d %s" % [
			str(change.get("symbol", "")),
			int(change.get("value", 0)),
			str(change.get("label", "")),
		])
	resource_float_label.text = "　".join(parts)


func _result_surface(
	node_name: String,
	rect: Rect2,
	fill: Color,
	border: Color
) -> PanelContainer:
	var result := PanelContainer.new()
	result.name = node_name
	result.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			fill,
			DesignTokens.RADIUS_LARGE,
			border,
			2,
			0
		)
	)
	UIFactory.place(result, rect.position, rect.size)
	return result


func _correction_line(
	node_name: String,
	text_value: String,
	font_size: int,
	color: Color
) -> Label:
	var label := UIFactory.label(
		text_value,
		font_size,
		color,
		&"bold"
	)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _small_button(
	node_name: String,
	text_value: String,
	primary: bool
) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text_value
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override(&"font_size", 22)
	for state: StringName in [
		&"normal",
		&"hover",
		&"pressed",
		&"focus",
		&"disabled",
	]:
		var accent := (
			DesignTokens.ACCENT_CYAN
			if primary
			else DesignTokens.ACCENT_PURPLE
		)
		var fill := (
			Color(accent, 0.88)
			if primary
			else Color(DesignTokens.PANEL_SECONDARY, 0.96)
		)
		var border := Color(accent, 0.55)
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
