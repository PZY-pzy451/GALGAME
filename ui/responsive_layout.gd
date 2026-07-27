extends RefCounted
class_name ResponsiveLayout

const REFERENCE_SIZE := Vector2(1920.0, 1080.0)
const REFERENCE_SAFE_RECT := Rect2(48.0, 32.0, 1824.0, 1016.0)


static func expanded_logical_size(window_size: Vector2) -> Vector2:
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return REFERENCE_SIZE
	var window_aspect := window_size.x / window_size.y
	var reference_aspect := REFERENCE_SIZE.x / REFERENCE_SIZE.y
	if window_aspect >= reference_aspect:
		return Vector2(REFERENCE_SIZE.y * window_aspect, REFERENCE_SIZE.y)
	return Vector2(REFERENCE_SIZE.x, REFERENCE_SIZE.x / window_aspect)


static func reference_scale(window_size: Vector2) -> float:
	var logical_size := expanded_logical_size(window_size)
	return minf(
		window_size.x / logical_size.x,
		window_size.y / logical_size.y
	)


static func map_reference_rect(
	reference_rect: Rect2,
	window_size: Vector2
) -> Rect2:
	var scale_factor := reference_scale(window_size)
	return Rect2(
		reference_rect.position * scale_factor,
		reference_rect.size * scale_factor
	)


static func mapped_safe_rect(window_size: Vector2) -> Rect2:
	return map_reference_rect(REFERENCE_SAFE_RECT, window_size)


static func reference_canvas_is_visible(window_size: Vector2) -> bool:
	var mapped_canvas := map_reference_rect(
		Rect2(Vector2.ZERO, REFERENCE_SIZE),
		window_size
	)
	var window_rect := Rect2(Vector2.ZERO, window_size)
	return window_rect.encloses(mapped_canvas)
