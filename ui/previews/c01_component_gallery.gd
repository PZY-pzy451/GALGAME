extends Control

var _first_focus: V6Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_gallery()
	call_deferred("_focus_first_button")


func _build_background() -> void:
	var background := ColorRect.new()
	background.name = "Background"
	background.color = DesignTokens.BACKGROUND_PRIMARY
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)


func _build_gallery() -> void:
	var safe_area := MarginContainer.new()
	safe_area.name = "SafeArea"
	safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_area.add_theme_constant_override(&"margin_left", DesignTokens.SPACE_XL)
	safe_area.add_theme_constant_override(&"margin_top", DesignTokens.SPACE_L)
	safe_area.add_theme_constant_override(&"margin_right", DesignTokens.SPACE_XL)
	safe_area.add_theme_constant_override(&"margin_bottom", DesignTokens.SPACE_L)
	add_child(safe_area)

	var scroll := ScrollContainer.new()
	scroll.name = "GalleryScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe_area.add_child(scroll)

	var content := VBoxContainer.new()
	content.name = "GalleryContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", DesignTokens.SPACE_M)
	scroll.add_child(content)

	content.add_child(_build_header())
	content.add_child(_build_button_section())
	content.add_child(_build_surface_and_tooltip_section())
	content.add_child(_build_state_section())


func _build_header() -> Control:
	var header := VBoxContainer.new()
	header.name = "GalleryHeader"
	header.add_theme_constant_override(&"separation", DesignTokens.SPACE_XS)

	var title := _label("C01 · 设计 Token 与基础组件", DesignTokens.FONT_H1)
	title.name = "GalleryTitle"
	header.add_child(title)

	var subtitle := _label(
		"1920×1080 基准 · 64×64 最小触控区 · 键盘/手柄焦点可见",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	subtitle.name = "GallerySubtitle"
	header.add_child(subtitle)
	return header


func _build_button_section() -> Control:
	var section := V6Panel.new()
	section.name = "ButtonSection"
	section.surface = V6Panel.Surface.PRIMARY

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", DesignTokens.SPACE_S)
	section.add_child(stack)
	stack.add_child(_label("按钮状态", DesignTokens.FONT_H2))
	stack.add_child(
		_label(
			"移动焦点可查看青色四像素描边；悬停、按下、禁用均有独立状态。",
			DesignTokens.FONT_CAPTION,
			DesignTokens.TEXT_SECONDARY
		)
	)

	var row := HBoxContainer.new()
	row.name = "ButtonStateRow"
	row.add_theme_constant_override(&"separation", DesignTokens.SPACE_S)
	stack.add_child(row)

	var primary := _button("主要行动", V6Button.VisualStyle.PRIMARY)
	primary.name = "PrimaryButton"
	_first_focus = primary
	row.add_child(primary)

	var secondary := _button("次要行动", V6Button.VisualStyle.SECONDARY)
	secondary.name = "SecondaryButton"
	row.add_child(secondary)

	var danger := _button("危险行动", V6Button.VisualStyle.DANGER)
	danger.name = "DangerButton"
	row.add_child(danger)

	var disabled_button := _button("当前不可用", V6Button.VisualStyle.SECONDARY)
	disabled_button.name = "DisabledButton"
	disabled_button.disabled = true
	row.add_child(disabled_button)
	return section


func _build_surface_and_tooltip_section() -> Control:
	var row := HBoxContainer.new()
	row.name = "SurfaceAndTooltipRow"
	row.add_theme_constant_override(&"separation", DesignTokens.SPACE_M)

	var surface_section := V6Panel.new()
	surface_section.name = "PanelSection"
	surface_section.surface = V6Panel.Surface.SECONDARY
	surface_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(surface_section)

	var surface_stack := VBoxContainer.new()
	surface_stack.add_theme_constant_override(&"separation", DesignTokens.SPACE_XS)
	surface_section.add_child(surface_stack)
	surface_stack.add_child(_label("Panel", DesignTokens.FONT_H2))
	surface_stack.add_child(
		_label(
			"Primary、Secondary 与 Raised 三种表面共享圆角、边框和间距 Token。",
			DesignTokens.FONT_SMALL,
			DesignTokens.TEXT_SECONDARY
		)
	)

	var tooltip_section := V6Panel.new()
	tooltip_section.name = "TooltipSection"
	tooltip_section.surface = V6Panel.Surface.RAISED
	tooltip_section.emphasized = true
	tooltip_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tooltip_section)

	var tooltip_stack := VBoxContainer.new()
	tooltip_stack.add_theme_constant_override(&"separation", DesignTokens.SPACE_S)
	tooltip_section.add_child(tooltip_stack)
	tooltip_stack.add_child(_label("Tooltip", DesignTokens.FONT_H2))

	var tooltip_target := _button("悬停或聚焦查看说明", V6Button.VisualStyle.SECONDARY)
	tooltip_target.name = "TooltipTarget"
	tooltip_stack.add_child(tooltip_target)

	var tooltip := V6Tooltip.new()
	tooltip.name = "TooltipPreview"
	tooltip_stack.add_child(tooltip)
	tooltip.bind_to(tooltip_target, "说明会在 350 毫秒后出现，并支持键盘与手柄焦点。")
	tooltip.call_deferred(
		"show_immediately",
		"说明使用真实 Label 渲染；悬停或聚焦目标时会显示上下文说明。"
	)
	return row


func _build_state_section() -> Control:
	var wrapper := VBoxContainer.new()
	wrapper.name = "StateSection"
	wrapper.add_theme_constant_override(&"separation", DesignTokens.SPACE_S)
	wrapper.add_child(_label("页面状态", DesignTokens.FONT_H2))

	var row := HBoxContainer.new()
	row.name = "StatePanelRow"
	row.add_theme_constant_override(&"separation", DesignTokens.SPACE_M)
	wrapper.add_child(row)

	var loading := _state_panel(V6StatePanel.ViewState.LOADING)
	loading.name = "LoadingState"
	row.add_child(loading)

	var empty := _state_panel(V6StatePanel.ViewState.EMPTY)
	empty.name = "EmptyState"
	row.add_child(empty)

	var error := _state_panel(V6StatePanel.ViewState.ERROR)
	error.name = "ErrorState"
	row.add_child(error)
	return wrapper


func _state_panel(state: V6StatePanel.ViewState) -> V6StatePanel:
	var panel := V6StatePanel.new()
	panel.view_state = state
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel


func _button(text_value: String, style: V6Button.VisualStyle) -> V6Button:
	var button := V6Button.new()
	button.text = text_value
	button.visual_style = style
	return button


func _label(
	text_value: String,
	font_size: int,
	color: Color = DesignTokens.TEXT_PRIMARY
) -> Label:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(
		&"font_shadow_color",
		Color(DesignTokens.BACKGROUND_PRIMARY, 0.82)
	)
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 2)
	return label


func _focus_first_button() -> void:
	if _first_focus != null and _first_focus.is_visible_in_tree():
		_first_focus.grab_focus()
