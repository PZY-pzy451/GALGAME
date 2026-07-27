extends PanelContainer
class_name V6Panel

enum Surface {
	PRIMARY,
	SECONDARY,
	RAISED,
}

@export var surface: Surface = Surface.PRIMARY:
	set(value):
		surface = value
		if is_node_ready():
			refresh_style()

@export var emphasized: bool = false:
	set(value):
		emphasized = value
		if is_node_ready():
			refresh_style()


func _ready() -> void:
	refresh_style()


func refresh_style() -> void:
	var fill := DesignTokens.PANEL_PRIMARY
	match surface:
		Surface.SECONDARY:
			fill = DesignTokens.PANEL_SECONDARY
		Surface.RAISED:
			fill = Color(DesignTokens.PANEL_SECONDARY, 0.97)

	var border_color := Color(DesignTokens.TEXT_SECONDARY, 0.18)
	var border_width := 1
	if emphasized:
		border_color = Color(DesignTokens.ACCENT_PURPLE, 0.72)
		border_width = 2

	var panel_style := DesignTokens.make_style_box(
		fill,
		DesignTokens.RADIUS_LARGE,
		border_color,
		border_width,
		DesignTokens.SPACE_L
	)
	if surface == Surface.RAISED:
		panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
		panel_style.shadow_size = 12
		panel_style.shadow_offset = Vector2(0.0, 8.0)
	add_theme_stylebox_override(&"panel", panel_style)
