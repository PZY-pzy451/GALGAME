extends PanelContainer
class_name ActionSlot

signal item_dropped(item_id: StringName, slot_index: int)
signal slot_pressed(slot_index: int)

@export var slot_index := 0
var item_id: StringName = &""
var label_node: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	gui_input.connect(_on_gui_input)
	add_theme_stylebox_override("panel", UIFactory.style(Color("#0D1529D9"), 16, 2, Color("#8276E855")))
	label_node = UIFactory.label("槽位 %s\n拖入行动项" % ["A", "B", "C"][slot_index], 18, UIFactory.MUTED)
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label_node)


func set_item(new_item_id: StringName, display_name: String = "") -> void:
	item_id = new_item_id
	if item_id == &"":
		label_node.text = "槽位 %s\n拖入行动项" % ["A", "B", "C"][slot_index]
		label_node.add_theme_color_override("font_color", UIFactory.MUTED)
		add_theme_stylebox_override("panel", UIFactory.style(Color("#0D1529D9"), 16, 2, Color("#8276E855")))
	else:
		label_node.text = "%s\n%s" % [["A", "B", "C"][slot_index], display_name]
		label_node.add_theme_color_override("font_color", UIFactory.MINT)
		add_theme_stylebox_override("panel", UIFactory.style(Color("#173C43E8"), 16, 3, Color("#56D7C4AA")))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("item_id")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	item_dropped.emit(StringName(data.item_id), slot_index)


func _on_gui_input(event: InputEvent) -> void:
	if (
		InputFocusPolicy.is_primary_pointer_event(event)
		and InputFocusPolicy.is_pointer_pressed(event)
	):
		slot_pressed.emit(slot_index)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		slot_pressed.emit(slot_index)
		accept_event()
