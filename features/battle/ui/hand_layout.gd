extends Container
class_name HandLayout

@export var card_size := Vector2(220, 250)
@export var arc_height := 26.0
@export var max_rotation_degrees := 5.0


func _ready() -> void:
	resized.connect(queue_sort)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange_cards()


func _arrange_cards() -> void:
	var cards: Array[Control] = []
	for child in get_children():
		if child is Control and child.visible:
			cards.append(child)
	if cards.is_empty():
		return
	var available_width: float = maxf(size.x - card_size.x, 0.0)
	var step: float = 0.0 if cards.size() == 1 else minf(238.0, available_width / float(cards.size() - 1))
	var total_width: float = card_size.x + step * float(cards.size() - 1)
	var start_x: float = (size.x - total_width) * 0.5
	var center := float(cards.size() - 1) * 0.5
	for i in range(cards.size()):
		var child := cards[i]
		var normalized := 0.0 if center == 0.0 else (float(i) - center) / center
		var y: float = 18.0 + absf(normalized) * arc_height
		fit_child_in_rect(child, Rect2(Vector2(start_x + i * step, y), card_size))
		child.pivot_offset = card_size * 0.5
		child.rotation_degrees = normalized * max_rotation_degrees
		child.z_index = i
