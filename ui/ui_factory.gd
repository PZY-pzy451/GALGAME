extends RefCounted
class_name UIFactory

const INK := DesignTokens.TEXT_PRIMARY
const MUTED := DesignTokens.TEXT_SECONDARY
const NIGHT := DesignTokens.BACKGROUND_PRIMARY
const SURFACE := DesignTokens.PANEL_PRIMARY
const SURFACE_2 := DesignTokens.PANEL_SECONDARY
const VIOLET := DesignTokens.ACCENT_PURPLE
const MINT := DesignTokens.ACCENT_CYAN
const CORAL := DesignTokens.DANGER
const GOLD := DesignTokens.ACCENT_GOLD
const DANGER := DesignTokens.DANGER


static func full_rect(control: Control) -> Control:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control


static func style(fill: Color, radius: int = 22, border_width: int = 0, border_color: Color = Color.TRANSPARENT, shadow: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.border_color = border_color
	box.content_margin_left = 24.0
	box.content_margin_top = 18.0
	box.content_margin_right = 24.0
	box.content_margin_bottom = 18.0
	if shadow:
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
		box.shadow_size = 14
		box.shadow_offset = Vector2(0, 8)
	return box


static func panel(fill: Color = Color("#19213EDD"), radius: int = 24, border_color: Color = Color("#FFFFFF16")) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", style(fill, radius, 1, border_color, true))
	return node


static func label(text_value: String, size: int = 28, color: Color = INK, weight: StringName = &"normal") -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if weight == &"bold":
		node.add_theme_color_override("font_shadow_color", Color("#00000077"))
		node.add_theme_constant_override("shadow_offset_x", 1)
		node.add_theme_constant_override("shadow_offset_y", 2)
	return node


static func rich_text(text_value: String, size: int = 28) -> RichTextLabel:
	var node := RichTextLabel.new()
	node.bbcode_enabled = true
	node.text = text_value
	node.fit_content = false
	node.scroll_active = false
	node.add_theme_font_size_override("normal_font_size", size)
	node.add_theme_font_size_override("bold_font_size", size)
	node.add_theme_color_override("default_color", INK)
	return node


static func button(text_value: String, accent: Color = VIOLET, quiet: bool = false) -> Button:
	var node := Button.new()
	node.text = text_value
	node.custom_minimum_size = Vector2(0, 72)
	node.focus_mode = Control.FOCUS_ALL
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal_fill := Color(SURFACE_2, 0.92) if quiet else Color(accent, 0.88)
	var hover_fill := normal_fill.lightened(0.10)
	var pressed_fill := normal_fill.darkened(0.10)
	node.add_theme_stylebox_override("normal", style(normal_fill, 18, 1, Color("#FFFFFF20")))
	node.add_theme_stylebox_override("hover", style(hover_fill, 18, 2, Color(accent.lightened(0.28), 0.9)))
	node.add_theme_stylebox_override("pressed", style(pressed_fill, 18, 2, Color("#FFFFFF66")))
	node.add_theme_stylebox_override("focus", style(Color(normal_fill, 0.98), 18, 4, MINT))
	node.add_theme_stylebox_override("disabled", style(Color("#242B42AA"), 18, 1, Color("#FFFFFF0D")))
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", Color.WHITE)
	node.add_theme_color_override("font_pressed_color", Color.WHITE)
	node.add_theme_color_override("font_disabled_color", Color("#7E879F"))
	node.add_theme_font_size_override("font_size", 24)
	return node


static func icon_button(glyph: String, tooltip: String = "") -> Button:
	var node := button(glyph, VIOLET, true)
	node.custom_minimum_size = Vector2(72, 64)
	node.tooltip_text = tooltip
	node.add_theme_font_size_override("font_size", 28)
	return node


static func vbox(separation: int = 18) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func hbox(separation: int = 18) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func badge(text_value: String, color: Color = MINT) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", style(Color(color, 0.14), 14, 1, Color(color, 0.45)))
	var text_node := label(text_value, 18, color)
	text_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_child(text_node)
	node.custom_minimum_size = Vector2(0, 42)
	return node


static func progress(value: float, accent: Color = MINT) -> ProgressBar:
	var node := ProgressBar.new()
	node.value = value
	node.show_percentage = false
	node.custom_minimum_size = Vector2(0, 20)
	node.add_theme_stylebox_override("background", style(Color("#0A0F20CC"), 10))
	node.add_theme_stylebox_override("fill", style(accent, 10))
	return node


static func separator(color: Color = Color("#FFFFFF16")) -> HSeparator:
	var node := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = color
	line.thickness = 1
	node.add_theme_stylebox_override("separator", line)
	return node


static func spacer(expand: bool = true) -> Control:
	var node := Control.new()
	if expand:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


static func place(control: Control, position_value: Vector2, size_value: Vector2) -> Control:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = position_value
	control.size = size_value
	return control
