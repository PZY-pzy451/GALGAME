extends PanelContainer
class_name ActionItemView

signal hand_item_selected(item_id: StringName)
signal detail_requested(item_id: StringName)
signal drag_cancelled(item_id: StringName)

var view_model := ActionItemViewModel.new()
var title_label: Label
var cost_label: Label
var description_label: Label
var state_badge: Label
var _press_started_ms := 0
var _built := false
var _drag_origin_position := Vector2.ZERO
var _drag_origin_rotation := 0.0
var _drag_active := false
var _active_pointer_id := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	gui_input.connect(_on_gui_input)
	_build()
	_refresh()


func setup(data: Dictionary) -> void:
	view_model = ActionItemViewModel.from_dictionary(data)
	if _built:
		_refresh()


func setup_view_model(model: ActionItemViewModel) -> void:
	view_model = model
	if _built:
		_refresh()


func set_selected(selected: bool, queue_index: int = -1) -> void:
	view_model.is_selected = selected
	view_model.queue_index = queue_index
	_refresh()


func _build() -> void:
	if _built:
		return
	_built = true
	var stack := UIFactory.vbox(10)
	add_child(stack)
	var top := UIFactory.hbox(8)
	stack.add_child(top)
	cost_label = UIFactory.label("0", 26, UIFactory.GOLD, &"bold")
	cost_label.custom_minimum_size = Vector2(44, 44)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(cost_label)
	title_label = UIFactory.label("行动项", 25, UIFactory.INK, &"bold")
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	var glyph_panel := UIFactory.panel(Color("#8276E82B"), 22, Color("#A99FFF45"))
	glyph_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var glyph := UIFactory.label("響", 48, UIFactory.MINT, &"bold")
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_panel.add_child(glyph)
	stack.add_child(glyph_panel)
	description_label = UIFactory.label("通用行动说明", 18, UIFactory.MUTED)
	description_label.custom_minimum_size.y = 58
	stack.add_child(description_label)
	state_badge = UIFactory.label("选择", 17, UIFactory.MINT)
	state_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(state_badge)
	_set_display_children_mouse_ignore(self)


func _refresh() -> void:
	if not _built:
		return
	title_label.text = view_model.display_name
	cost_label.text = str(view_model.cost)
	description_label.text = view_model.short_description
	state_badge.text = "槽位 %s" % ["A", "B", "C"][view_model.queue_index] if view_model.queue_index >= 0 else "选择 / 长按详情"
	var border_color := UIFactory.MINT if view_model.is_selected else Color("#A99FFF55")
	var fill := Color("#263052F8") if view_model.is_selected else Color("#171F3AF2")
	add_theme_stylebox_override("panel", UIFactory.style(fill, 22, 3 if view_model.is_selected else 1, border_color, true))
	modulate = Color.WHITE if view_model.is_enabled else Color("#7A8194")


func _on_gui_input(event: InputEvent) -> void:
	if not view_model.is_enabled:
		return
	if InputFocusPolicy.is_primary_pointer_event(event):
		var pointer := InputFocusPolicy.pointer_id(event)
		if InputFocusPolicy.is_pointer_pressed(event):
			if _active_pointer_id != -1:
				return
			_active_pointer_id = pointer
			_press_started_ms = Time.get_ticks_msec()
			accept_event()
		else:
			if _active_pointer_id != pointer:
				return
			_active_pointer_id = -1
			var held_ms := Time.get_ticks_msec() - _press_started_ms
			if held_ms >= 450:
				detail_requested.emit(view_model.item_id)
			else:
				hand_item_selected.emit(view_model.item_id)
			accept_event()
	elif event.is_action_pressed("ui_accept"):
		hand_item_selected.emit(view_model.item_id)
		accept_event()


func _set_display_children_mouse_ignore(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_display_children_mouse_ignore(child)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not view_model.is_enabled:
		return null
	_drag_origin_position = position
	_drag_origin_rotation = rotation
	_drag_active = true
	modulate.a = 0.55
	if get_viewport().gui_is_dragging():
		var preview := UIFactory.panel(
			Color("#263052F2"),
			18,
			UIFactory.MINT
		)
		preview.custom_minimum_size = Vector2(180, 90)
		var text_node := UIFactory.label(
			view_model.display_name,
			20,
			UIFactory.INK,
			&"bold"
		)
		text_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		preview.add_child(text_node)
		set_drag_preview(preview)
	return {"item_id": view_model.item_id}


func _notification(what: int) -> void:
	if what != NOTIFICATION_DRAG_END or not _drag_active:
		return
	_drag_active = false
	modulate.a = 1.0
	position = _drag_origin_position
	rotation = _drag_origin_rotation
	if not get_viewport().gui_is_drag_successful():
		drag_cancelled.emit(view_model.item_id)
