extends PanelContainer
class_name V6Tooltip

@export_range(0.3, 1.0, 0.05) var show_delay_seconds: float = 0.35

var _message: String = ""
var _message_label: Label
var _show_timer: Timer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_once()
	hide()


func bind_to(target: Control, message: String) -> void:
	target.set_meta(&"v6_tooltip_message", message)
	target.mouse_entered.connect(request_show.bind(message))
	target.mouse_exited.connect(dismiss)
	target.focus_entered.connect(request_show.bind(message))
	target.focus_exited.connect(dismiss)


func request_show(message: String) -> void:
	_build_once()
	_message = message
	_show_timer.start(show_delay_seconds)


func show_immediately(message: String) -> void:
	_build_once()
	_message = message
	_show_timer.stop()
	_present_message()


func dismiss() -> void:
	if _show_timer != null:
		_show_timer.stop()
	hide()


func message_text() -> String:
	return _message_label.text if _message_label != null else ""


func _build_once() -> void:
	if _message_label != null:
		return

	add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.BACKGROUND_PRIMARY, 0.98),
			DesignTokens.RADIUS_SMALL,
			Color(DesignTokens.FOCUS_OUTLINE, 0.72),
			1,
			DesignTokens.SPACE_S
		)
	)

	_message_label = Label.new()
	_message_label.name = "TooltipText"
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.add_theme_font_size_override(&"font_size", DesignTokens.FONT_CAPTION)
	_message_label.add_theme_color_override(&"font_color", DesignTokens.TEXT_PRIMARY)
	_message_label.add_theme_color_override(
		&"font_shadow_color",
		Color(DesignTokens.BACKGROUND_PRIMARY, 0.9)
	)
	_message_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_message_label.add_theme_constant_override(&"shadow_offset_y", 2)
	add_child(_message_label)

	_show_timer = Timer.new()
	_show_timer.name = "ShowDelay"
	_show_timer.one_shot = true
	_show_timer.timeout.connect(_present_message)
	add_child(_show_timer)


func _present_message() -> void:
	_message_label.text = _message
	show()
