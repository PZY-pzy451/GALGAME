extends Node

const TOKENS_SCRIPT := preload("res://ui/design_tokens.gd")
const BUTTON_SCRIPT := preload("res://ui/components/v6_button.gd")
const PANEL_SCRIPT := preload("res://ui/components/v6_panel.gd")
const TOOLTIP_SCRIPT := preload("res://ui/components/v6_tooltip.gd")
const STATE_PANEL_SCRIPT := preload("res://ui/components/v6_state_panel.gd")

var failures: Array[String] = []
var _retry_count: int = 0


func _ready() -> void:
	await get_tree().process_frame
	_check_tokens_against_spec()
	await _check_button_states()
	await _check_components()
	await _check_gallery()

	if failures.is_empty():
		print("C01_DESIGN_SYSTEM_OK")
		get_tree().quit(0)
		return

	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)


func _check_tokens_against_spec() -> void:
	var file := FileAccess.open("res://specs/design_tokens.json", FileAccess.READ)
	_expect(file != null, "无法读取 design_tokens.json")
	if file == null:
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_expect(parsed is Dictionary, "design_tokens.json 必须是对象")
	if not parsed is Dictionary:
		return

	var spec: Dictionary = parsed
	var base_resolution: Dictionary = spec.get("base_resolution", {})
	_expect(
		TOKENS_SCRIPT.BASE_RESOLUTION
		== Vector2i(
			int(base_resolution.get("width", 0)),
			int(base_resolution.get("height", 0))
		),
		"基础分辨率 Token 与规范不一致"
	)

	var safe_area: Dictionary = spec.get("safe_area", {})
	var expected_safe_area := Rect2i(
		int(safe_area.get("left", 0)),
		int(safe_area.get("top", 0)),
		int(safe_area.get("right", 0)) - int(safe_area.get("left", 0)),
		int(safe_area.get("bottom", 0)) - int(safe_area.get("top", 0))
	)
	_expect(TOKENS_SCRIPT.SAFE_AREA == expected_safe_area, "Safe Area Token 与规范不一致")

	var spec_colors: Dictionary = spec.get("colors", {})
	var actual_colors: Dictionary = TOKENS_SCRIPT.color_map()
	for key: String in spec_colors:
		_expect(actual_colors.has(key), "缺少颜色 Token：%s" % key)
		if actual_colors.has(key):
			_expect(
				_color_hex(actual_colors[key]) == str(spec_colors[key]).to_upper(),
				"颜色 Token %s 与规范不一致" % key
			)

	var spacing: Dictionary = spec.get("spacing", {})
	_expect(TOKENS_SCRIPT.SPACE_XS == int(spacing.get("xs", 0)), "SPACE_XS 不一致")
	_expect(TOKENS_SCRIPT.SPACE_S == int(spacing.get("s", 0)), "SPACE_S 不一致")
	_expect(TOKENS_SCRIPT.SPACE_M == int(spacing.get("m", 0)), "SPACE_M 不一致")
	_expect(TOKENS_SCRIPT.SPACE_L == int(spacing.get("l", 0)), "SPACE_L 不一致")
	_expect(TOKENS_SCRIPT.SPACE_XL == int(spacing.get("xl", 0)), "SPACE_XL 不一致")
	_expect(TOKENS_SCRIPT.SPACE_XXL == int(spacing.get("xxl", 0)), "SPACE_XXL 不一致")

	var typography: Dictionary = spec.get("typography", {})
	_expect(TOKENS_SCRIPT.FONT_DISPLAY == int(typography.get("display", 0)), "FONT_DISPLAY 不一致")
	_expect(TOKENS_SCRIPT.FONT_BODY == int(typography.get("body", 0)), "FONT_BODY 不一致")
	_expect(TOKENS_SCRIPT.FONT_CAPTION == int(typography.get("caption", 0)), "FONT_CAPTION 不一致")
	_expect(
		TOKENS_SCRIPT.font_fallbacks() == PackedStringArray(typography.get("fallback", [])),
		"字体回退顺序不一致"
	)

	var touch: Dictionary = spec.get("touch", {})
	var minimum: Array = touch.get("minimum", [])
	_expect(
		TOKENS_SCRIPT.TOUCH_MINIMUM == Vector2(float(minimum[0]), float(minimum[1])),
		"最小触控区 Token 不一致"
	)


func _check_button_states() -> void:
	var button: Button = BUTTON_SCRIPT.new()
	button.text = "验收按钮"
	add_child(button)
	await get_tree().process_frame

	_expect(button.focus_mode == Control.FOCUS_ALL, "按钮必须支持键盘/手柄焦点")
	_expect(
		button.custom_minimum_size.x >= TOKENS_SCRIPT.TOUCH_MINIMUM.x
		and button.custom_minimum_size.y >= TOKENS_SCRIPT.TOUCH_MINIMUM.y,
		"按钮触控区必须至少为 64×64"
	)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		_expect(button.has_theme_stylebox_override(state), "按钮缺少 %s 状态" % state)

	var focus_style := button.get_theme_stylebox(&"focus") as StyleBoxFlat
	_expect(focus_style != null, "按钮焦点样式必须可用")
	if focus_style != null:
		_expect(focus_style.border_width_left >= 4, "按钮焦点边框必须清晰可见")

	button.queue_free()
	await get_tree().process_frame


func _check_components() -> void:
	var panel: PanelContainer = PANEL_SCRIPT.new()
	add_child(panel)
	await get_tree().process_frame
	_expect(panel.has_theme_stylebox_override(&"panel"), "Panel 必须提供独立样式")
	panel.queue_free()

	var tooltip: PanelContainer = TOOLTIP_SCRIPT.new()
	add_child(tooltip)
	await get_tree().process_frame
	_expect(tooltip.show_delay_seconds >= 0.3, "Tooltip 显示延迟不得短于 300ms")
	tooltip.show_immediately("可访问说明")
	_expect(tooltip.visible, "Tooltip 必须能够独立显示")
	_expect(tooltip.message_text() == "可访问说明", "Tooltip 必须使用真实文本节点")
	tooltip.queue_free()

	var loading: PanelContainer = STATE_PANEL_SCRIPT.new()
	loading.view_state = STATE_PANEL_SCRIPT.ViewState.LOADING
	add_child(loading)
	var empty: PanelContainer = STATE_PANEL_SCRIPT.new()
	empty.view_state = STATE_PANEL_SCRIPT.ViewState.EMPTY
	add_child(empty)
	var error: PanelContainer = STATE_PANEL_SCRIPT.new()
	error.view_state = STATE_PANEL_SCRIPT.ViewState.ERROR
	add_child(error)
	await get_tree().process_frame

	_expect(loading.find_child("LoadingProgress", true, false).visible, "Loading 状态缺少进度反馈")
	_expect(
		not empty.find_child("RetryButton", true, false).visible,
		"Empty 状态不应显示重试按钮"
	)
	var error_title := error.find_child("StateTitle", true, false) as Label
	_expect(error_title != null and not error_title.text.is_empty(), "Error 状态必须有文字提示")
	var retry := error.retry_button() as Button
	_expect(retry != null and retry.visible, "Error 状态必须提供重试按钮")
	if retry != null:
		error.retry_requested.connect(_on_retry_requested)
		retry.pressed.emit()
		_expect(_retry_count == 1, "Error 重试 Signal 必须只发出一次")

	loading.queue_free()
	empty.queue_free()
	error.queue_free()
	await get_tree().process_frame


func _check_gallery() -> void:
	var packed := load("res://ui/previews/c01_component_gallery.tscn") as PackedScene
	_expect(packed != null, "C01 组件预览场景必须可加载")
	if packed == null:
		return

	var gallery := packed.instantiate()
	add_child(gallery)
	await get_tree().process_frame
	await get_tree().process_frame

	for node_name: String in [
		"ButtonSection",
		"PanelSection",
		"TooltipSection",
		"LoadingState",
		"EmptyState",
		"ErrorState",
	]:
		_expect(gallery.find_child(node_name, true, false) != null, "组件预览缺少 %s" % node_name)

	var preview_tooltip := gallery.find_child("TooltipPreview", true, false) as PanelContainer
	_expect(
		preview_tooltip != null and preview_tooltip.visible,
		"独立预览必须直接展示 Tooltip"
	)

	var buttons := gallery.find_children("*", "Button", true, false)
	for node: Node in buttons:
		var button := node as Button
		_expect(
			button.custom_minimum_size.x >= TOKENS_SCRIPT.TOUCH_MINIMUM.x
			and button.custom_minimum_size.y >= TOKENS_SCRIPT.TOUCH_MINIMUM.y,
			"预览按钮 %s 的触控区小于 64×64" % button.name
		)

	gallery.queue_free()
	await get_tree().process_frame


func _on_retry_requested() -> void:
	_retry_count += 1


func _color_hex(color: Color) -> String:
	return "#%s" % color.to_html(false).to_upper()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
