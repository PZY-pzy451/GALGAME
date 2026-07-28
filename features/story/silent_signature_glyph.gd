extends Control
class_name SilentSignatureGlyph

var pattern: StringName = &"UNKNOWN"
var tone: Color = Color("#72E4D1")
var active: bool = false
var success: bool = false
var error: bool = false

var _phase: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func configure(
	pattern_value: StringName,
	p_active: bool = false,
	p_success: bool = false,
	p_error: bool = false
) -> void:
	pattern = pattern_value
	active = p_active
	success = p_success
	error = p_error
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	_phase = fmod(_phase + maxf(delta, 0.0) * 2.2, TAU)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := maxf(minf(size.x, size.y) * 0.3, 12.0)
	var draw_color := (
		Color("#FF6E87")
		if error
		else Color("#7DF2AF") if success else tone
	)
	var pulse := 1.0 + (sin(_phase) * 0.08 if active else 0.0)
	match pattern:
		&"BREATH_RING":
			_draw_breath(center, radius * pulse, draw_color)
		&"ARMOR_PLATES":
			_draw_armor(center, radius * pulse, draw_color)
		&"TAIL_CURVE":
			_draw_tail(center, radius * pulse, draw_color)
		&"STOMACH_RIPPLE":
			_draw_ripple(center, radius * pulse, draw_color)
		&"CLOSE":
			_draw_close(center, radius * 0.7, draw_color)
		&"RETRY":
			_draw_retry(center, radius * 0.8, draw_color)
		&"ERROR":
			_draw_error(center, radius * 0.9, draw_color)
		&"COMPLETE":
			_draw_complete(center, radius * 0.9, draw_color)
		_:
			draw_circle(center, radius * 0.55, draw_color, false, 5.0)
	if success and pattern != &"COMPLETE":
		_draw_complete(
			Vector2(size.x - radius * 0.45, radius * 0.45),
			radius * 0.34,
			Color("#7DF2AF")
		)


func _draw_breath(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	draw_arc(center, radius, 0.0, TAU, 48, color, 5.0, true)
	draw_arc(
		center,
		radius * 0.58,
		-PI * 0.75,
		PI * 0.25,
		28,
		color,
		4.0,
		true
	)
	draw_line(
		center + Vector2(-radius * 0.9, 0.0),
		center + Vector2(radius * 0.9, 0.0),
		Color(color, 0.45),
		3.0,
		true
	)


func _draw_armor(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	var plate_size := Vector2(radius * 0.72, radius * 1.25)
	for index: int in range(3):
		var x_offset := (float(index) - 1.0) * radius * 0.58
		var rect := Rect2(
			center + Vector2(x_offset, 0.0) - plate_size * 0.5,
			plate_size
		)
		draw_rect(rect, Color(color, 0.18), true)
		draw_rect(rect, color, false, 4.0, true)
	draw_line(
		center + Vector2(-radius, radius * 0.75),
		center + Vector2(radius, radius * 0.75),
		color,
		4.0,
		true
	)


func _draw_tail(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	var points := PackedVector2Array()
	for index: int in range(25):
		var t := float(index) / 24.0
		var angle := lerpf(-PI * 0.85, PI * 1.1, t)
		var spiral_radius := lerpf(radius, radius * 0.22, t)
		points.append(
			center
			+ Vector2(cos(angle), sin(angle)) * spiral_radius
		)
	draw_polyline(points, color, 6.0, true)
	var tip := points[points.size() - 1]
	draw_circle(tip, radius * 0.13, color)


func _draw_ripple(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	for factor: float in [0.36, 0.66, 1.0]:
		draw_arc(
			center,
			radius * factor,
			0.0,
			TAU,
			40,
			Color(color, 0.45 + factor * 0.5),
			4.0,
			true
		)
	draw_circle(center, radius * 0.12, color)


func _draw_close(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	var offset := Vector2(radius, radius)
	draw_line(center - offset, center + offset, color, 5.0, true)
	draw_line(
		center + Vector2(-radius, radius),
		center + Vector2(radius, -radius),
		color,
		5.0,
		true
	)


func _draw_retry(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	draw_arc(
		center,
		radius,
		-PI * 0.15,
		PI * 1.55,
		36,
		color,
		5.0,
		true
	)
	var tip := center + Vector2(
		cos(-PI * 0.15),
		sin(-PI * 0.15)
	) * radius
	draw_colored_polygon(
		PackedVector2Array(
			[
				tip,
				tip + Vector2(-radius * 0.5, -radius * 0.12),
				tip + Vector2(-radius * 0.14, radius * 0.46),
			]
		),
		color
	)


func _draw_error(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				center + Vector2(0.0, -radius),
				center + Vector2(radius, radius * 0.8),
				center + Vector2(-radius, radius * 0.8),
			]
		),
		Color(color, 0.2)
	)
	draw_polyline(
		PackedVector2Array(
			[
				center + Vector2(0.0, -radius),
				center + Vector2(radius, radius * 0.8),
				center + Vector2(-radius, radius * 0.8),
				center + Vector2(0.0, -radius),
			]
		),
		color,
		5.0,
		true
	)
	draw_line(
		center + Vector2(0.0, -radius * 0.42),
		center + Vector2(0.0, radius * 0.25),
		color,
		5.0,
		true
	)
	draw_circle(center + Vector2(0.0, radius * 0.52), 3.5, color)


func _draw_complete(
	center: Vector2,
	radius: float,
	color: Color
) -> void:
	var points := PackedVector2Array(
		[
			center + Vector2(-radius, 0.0),
			center + Vector2(-radius * 0.25, radius * 0.72),
			center + Vector2(radius, -radius * 0.72),
		]
	)
	draw_polyline(points, color, 6.0, true)
