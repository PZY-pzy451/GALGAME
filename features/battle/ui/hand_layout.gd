extends Container
class_name HandLayout

const MAX_ITEMS := 8

@export var card_size := Vector2(220, 250)
@export var arc_height := 8.0
@export var max_rotation_degrees := 5.0
var empty_hint: Label


func _ready() -> void:
	resized.connect(queue_sort)
	empty_hint = UIFactory.label(
		"◇  当前没有可用行动项",
		24,
		UIFactory.MUTED,
		&"bold"
	)
	empty_hint.name = "HandEmptyHint"
	empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(empty_hint)
	queue_sort()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange_cards()


func _arrange_cards() -> void:
	var cards: Array[Control] = []
	for child in get_children():
		if child is ActionItemView and child.visible:
			cards.append(child as ActionItemView)
	var should_show_empty := cards.is_empty()
	if empty_hint.visible != should_show_empty:
		empty_hint.visible = should_show_empty
	if cards.is_empty():
		fit_child_in_rect(
			empty_hint,
			Rect2(Vector2.ZERO, size)
		)
		return
	var edge_margin := 24.0
	var available_width: float = maxf(
		size.x - card_size.x - edge_margin * 2.0,
		0.0
	)
	var step: float = 0.0 if cards.size() == 1 else minf(238.0, available_width / float(cards.size() - 1))
	var total_width: float = card_size.x + step * float(cards.size() - 1)
	var start_x: float = edge_margin + (
		size.x - edge_margin * 2.0 - total_width
	) * 0.5
	var center := float(cards.size() - 1) * 0.5
	for i in range(cards.size()):
		var child := cards[i]
		var normalized := 0.0 if center == 0.0 else (float(i) - center) / center
		var y: float = absf(normalized) * arc_height
		fit_child_in_rect(child, Rect2(Vector2(start_x + i * step, y), card_size))
		child.pivot_offset = card_size * 0.5
		child.rotation_degrees = normalized * max_rotation_degrees
		child.z_index = i
