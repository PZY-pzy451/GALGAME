extends Button
class_name V6Button

enum VisualStyle {
	PRIMARY,
	SECONDARY,
	DANGER,
}

@export var visual_style: VisualStyle = VisualStyle.PRIMARY:
	set(value):
		visual_style = value
		if is_node_ready():
			refresh_style()

@export var square: bool = false:
	set(value):
		square = value
		if is_node_ready():
			_apply_minimum_size()


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_minimum_size()
	refresh_style()


func _apply_minimum_size() -> void:
	if square:
		custom_minimum_size = DesignTokens.TOUCH_MINIMUM
	elif visual_style == VisualStyle.PRIMARY:
		custom_minimum_size = DesignTokens.TOUCH_PRIMARY_RECOMMENDED
	else:
		custom_minimum_size = DesignTokens.TOUCH_MINIMUM


func refresh_style() -> void:
	_apply_minimum_size()
	var accent := DesignTokens.ACCENT_PURPLE
	var normal_fill := Color(DesignTokens.ACCENT_PURPLE, 0.92)
	match visual_style:
		VisualStyle.SECONDARY:
			accent = DesignTokens.ACCENT_CYAN
			normal_fill = DesignTokens.PANEL_SECONDARY
		VisualStyle.DANGER:
			accent = DesignTokens.DANGER
			normal_fill = Color(DesignTokens.DANGER, 0.82)

	var hover_fill := normal_fill.lightened(0.10)
	var pressed_fill := normal_fill.darkened(0.12)
	var disabled_fill := Color(DesignTokens.PANEL_SECONDARY, 0.72)

	add_theme_stylebox_override(
		&"normal",
		DesignTokens.make_style_box(
			normal_fill,
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.TEXT_PRIMARY, 0.18),
			1,
			DesignTokens.SPACE_S
		)
	)
	add_theme_stylebox_override(
		&"hover",
		DesignTokens.make_style_box(
			hover_fill,
			DesignTokens.RADIUS_MEDIUM,
			Color(accent.lightened(0.25), 0.95),
			2,
			DesignTokens.SPACE_S
		)
	)
	add_theme_stylebox_override(
		&"pressed",
		DesignTokens.make_style_box(
			pressed_fill,
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.TEXT_PRIMARY, 0.72),
			2,
			DesignTokens.SPACE_S
		)
	)
	add_theme_stylebox_override(
		&"disabled",
		DesignTokens.make_style_box(
			disabled_fill,
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.DISABLED, 0.34),
			1,
			DesignTokens.SPACE_S
		)
	)
	add_theme_stylebox_override(
		&"focus",
		DesignTokens.make_style_box(
			Color.TRANSPARENT,
			DesignTokens.RADIUS_MEDIUM,
			DesignTokens.FOCUS_OUTLINE,
			4,
			DesignTokens.SPACE_S
		)
	)

	add_theme_color_override(&"font_color", DesignTokens.TEXT_PRIMARY)
	add_theme_color_override(&"font_hover_color", Color.WHITE)
	add_theme_color_override(&"font_pressed_color", Color.WHITE)
	add_theme_color_override(&"font_focus_color", Color.WHITE)
	add_theme_color_override(&"font_disabled_color", DesignTokens.DISABLED)
	add_theme_color_override(&"font_outline_color", Color(DesignTokens.BACKGROUND_PRIMARY, 0.85))
	add_theme_constant_override(&"outline_size", 2)
	add_theme_font_size_override(&"font_size", DesignTokens.FONT_SMALL)
