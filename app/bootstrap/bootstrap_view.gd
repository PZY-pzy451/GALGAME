extends Control
class_name BootstrapView

signal retry_requested

var progress_bar: ProgressBar
var status_label: Label
var attempt_label: Label
var version_label: Label
var loading_content: VBoxContainer
var error_state: V6StatePanel
var input_lock: Control
var current_view_model := BootstrapViewModel.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_content()
	_build_version()
	_build_input_lock()
	apply_view_model(current_view_model)


func apply_view_model(view_model: BootstrapViewModel) -> void:
	current_view_model = view_model
	if progress_bar == null:
		return

	progress_bar.value = view_model.progress
	status_label.text = view_model.status_text
	attempt_label.text = "启动校验 · 第 %d 次" % view_model.attempt
	version_label.text = "客户端 %s  ·  内容 %s" % [
		view_model.client_version,
		view_model.content_version,
	]

	var has_error := view_model.state == BootstrapViewModel.State.ERROR
	loading_content.visible = not has_error
	error_state.visible = has_error
	input_lock.visible = not has_error
	if has_error:
		error_state.set_state(
			V6StatePanel.ViewState.ERROR,
			view_model.error_message
		)
		call_deferred("_focus_retry")


func retry_button() -> V6Button:
	return error_state.retry_button() if error_state != null else null


func _build_background() -> void:
	var backdrop := AuroraBackdrop.new()
	backdrop.name = "BootstrapBackground"
	backdrop.variant = 2
	add_child(backdrop)
	UIFactory.full_rect(backdrop)


func _build_content() -> void:
	var safe_area := MarginContainer.new()
	safe_area.name = "SafeAreaRoot"
	add_child(safe_area)
	UIFactory.full_rect(safe_area)
	safe_area.add_theme_constant_override(&"margin_left", DesignTokens.SPACE_XL)
	safe_area.add_theme_constant_override(&"margin_top", DesignTokens.SPACE_L)
	safe_area.add_theme_constant_override(&"margin_right", DesignTokens.SPACE_XL)
	safe_area.add_theme_constant_override(&"margin_bottom", DesignTokens.SPACE_L)

	var center := CenterContainer.new()
	center.name = "BootstrapCenter"
	safe_area.add_child(center)

	var panel := V6Panel.new()
	panel.name = "BootstrapPanel"
	panel.surface = V6Panel.Surface.RAISED
	panel.emphasized = true
	panel.custom_minimum_size.x = DesignTokens.TOUCH_MINIMUM.x * 10.0
	center.add_child(panel)

	var stack := VBoxContainer.new()
	stack.name = "BootstrapStack"
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override(&"separation", DesignTokens.SPACE_S)
	panel.add_child(stack)

	var sigil := _label(
		"あ",
		DesignTokens.FONT_DISPLAY,
		DesignTokens.ACCENT_CYAN,
		true
	)
	sigil.name = "BootstrapSigil"
	sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(sigil)

	var title := _label(
		"五十音异世界",
		DesignTokens.FONT_H1,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	title.name = "BootstrapTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)

	var subtitle := _label(
		"失 落 的 声 音",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD
	)
	subtitle.name = "BootstrapSubtitle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)

	loading_content = VBoxContainer.new()
	loading_content.name = "LoadingContent"
	loading_content.add_theme_constant_override(&"separation", DesignTokens.SPACE_XS)
	stack.add_child(loading_content)

	progress_bar = UIFactory.progress(0.0, DesignTokens.ACCENT_CYAN)
	progress_bar.name = "LoadingProgressBar"
	progress_bar.custom_minimum_size.x = DesignTokens.TOUCH_MINIMUM.x * 9.0
	loading_content.add_child(progress_bar)

	status_label = _label(
		"正在校验声音档案…",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	status_label.name = "LoadingStatusLabel"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_content.add_child(status_label)

	attempt_label = _label(
		"启动校验 · 第 1 次",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	attempt_label.name = "BootstrapAttemptLabel"
	attempt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_content.add_child(attempt_label)

	error_state = V6StatePanel.new()
	error_state.name = "BootstrapErrorState"
	error_state.view_state = V6StatePanel.ViewState.ERROR
	error_state.visible = false
	error_state.retry_requested.connect(_on_retry_pressed)
	stack.add_child(error_state)
	var retry := error_state.retry_button()
	if retry != null:
		retry.name = "BootstrapRetryButton"


func _build_version() -> void:
	var safe_area := MarginContainer.new()
	safe_area.name = "VersionSafeArea"
	safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe_area)
	UIFactory.full_rect(safe_area)
	safe_area.add_theme_constant_override(&"margin_left", DesignTokens.SPACE_XL)
	safe_area.add_theme_constant_override(&"margin_top", DesignTokens.SPACE_L)
	safe_area.add_theme_constant_override(&"margin_right", DesignTokens.SPACE_XL)
	safe_area.add_theme_constant_override(&"margin_bottom", DesignTokens.SPACE_L)

	var stack := VBoxContainer.new()
	stack.name = "VersionLayout"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_area.add_child(stack)

	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(spacer)

	version_label = _label(
		AppVersionInfo.version_text(),
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	version_label.name = "BootstrapVersionLabel"
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_label.custom_minimum_size.y = float(DesignTokens.SPACE_L)
	stack.add_child(version_label)


func _build_input_lock() -> void:
	input_lock = Control.new()
	input_lock.name = "BootstrapInputLock"
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(input_lock)
	UIFactory.full_rect(input_lock)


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
	label.add_theme_color_override(
		&"font_outline_color",
		Color(DesignTokens.BACKGROUND_PRIMARY, 0.84)
	)
	label.add_theme_constant_override(&"outline_size", 2)
	return label


func _on_retry_pressed() -> void:
	retry_requested.emit()


func _focus_retry() -> void:
	var retry := retry_button()
	if retry != null and retry.is_visible_in_tree() and not retry.disabled:
		retry.grab_focus()
