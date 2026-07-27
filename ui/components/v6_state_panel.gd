extends PanelContainer
class_name V6StatePanel

signal retry_requested

enum ViewState {
	LOADING,
	EMPTY,
	ERROR,
}

@export var view_state: ViewState = ViewState.LOADING:
	set(value):
		view_state = value
		if is_node_ready():
			_render()

var _detail_override: String = ""
var _status_icon: Label
var _title_label: Label
var _detail_label: Label
var _progress: ProgressBar
var _retry_button: V6Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_PRIMARY, 0.98),
			DesignTokens.RADIUS_LARGE,
			Color(DesignTokens.TEXT_SECONDARY, 0.22),
			1,
			DesignTokens.SPACE_L
		)
	)
	_build_content()
	_render()


func set_state(next_state: ViewState, detail: String = "") -> void:
	_detail_override = detail
	view_state = next_state
	if is_node_ready():
		_render()


func retry_button() -> V6Button:
	return _retry_button


func _build_content() -> void:
	var stack := VBoxContainer.new()
	stack.name = "StateContent"
	stack.add_theme_constant_override(&"separation", DesignTokens.SPACE_S)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(stack)

	_status_icon = Label.new()
	_status_icon.name = "StatusIcon"
	_status_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_icon.add_theme_font_size_override(&"font_size", DesignTokens.FONT_H1)
	stack.add_child(_status_icon)

	_title_label = Label.new()
	_title_label.name = "StateTitle"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override(&"font_size", DesignTokens.FONT_H3)
	_title_label.add_theme_color_override(&"font_color", DesignTokens.TEXT_PRIMARY)
	stack.add_child(_title_label)

	_detail_label = Label.new()
	_detail_label.name = "StateDetail"
	_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.add_theme_font_size_override(&"font_size", DesignTokens.FONT_SMALL)
	_detail_label.add_theme_color_override(&"font_color", DesignTokens.TEXT_SECONDARY)
	stack.add_child(_detail_label)

	_progress = ProgressBar.new()
	_progress.name = "LoadingProgress"
	_progress.show_percentage = false
	_progress.indeterminate = true
	_progress.custom_minimum_size = Vector2(DesignTokens.TOUCH_MINIMUM.x, 18.0)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.add_theme_stylebox_override(
		&"background",
		DesignTokens.make_style_box(
			Color(DesignTokens.BACKGROUND_PRIMARY, 0.72),
			DesignTokens.RADIUS_SMALL,
			Color.TRANSPARENT,
			0,
			0
		)
	)
	_progress.add_theme_stylebox_override(
		&"fill",
		DesignTokens.make_style_box(
			DesignTokens.ACCENT_CYAN,
			DesignTokens.RADIUS_SMALL,
			Color.TRANSPARENT,
			0,
			0
		)
	)
	stack.add_child(_progress)

	_retry_button = V6Button.new()
	_retry_button.name = "RetryButton"
	_retry_button.text = "重新尝试"
	_retry_button.visual_style = V6Button.VisualStyle.SECONDARY
	_retry_button.pressed.connect(_on_retry_pressed)
	stack.add_child(_retry_button)


func _render() -> void:
	if _title_label == null:
		return

	match view_state:
		ViewState.LOADING:
			_status_icon.text = "◌"
			_status_icon.add_theme_color_override(&"font_color", DesignTokens.ACCENT_CYAN)
			_title_label.text = "正在聆听…"
			_detail_label.text = (
				_detail_override
				if not _detail_override.is_empty()
				else "正在准备页面内容，请稍候。"
			)
			_progress.show()
			_retry_button.hide()
		ViewState.EMPTY:
			_status_icon.text = "◇"
			_status_icon.add_theme_color_override(&"font_color", DesignTokens.ACCENT_GOLD)
			_title_label.text = "这里还没有回声"
			_detail_label.text = (
				_detail_override
				if not _detail_override.is_empty()
				else "完成新的旅程后，内容会出现在这里。"
			)
			_progress.hide()
			_retry_button.hide()
		ViewState.ERROR:
			_status_icon.text = "!"
			_status_icon.add_theme_color_override(&"font_color", DesignTokens.DANGER)
			_title_label.text = "声音暂时中断"
			_detail_label.text = (
				_detail_override
				if not _detail_override.is_empty()
				else "连接未完成，请重新尝试。"
			)
			_progress.hide()
			_retry_button.show()


func _on_retry_pressed() -> void:
	retry_requested.emit()
